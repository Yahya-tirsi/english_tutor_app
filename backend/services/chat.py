"""
services/chat.py
=================
GPT-powered chat service for English tutoring conversations.
Adapts tone, vocabulary, and correction style based on:
  - tutor personality (Emma / John / Alex)
  - user English level  (beginner / intermediate / advanced)
  - interests          (travel, business, etc.)
  - session goal       (casual / grammar / listening / professional)
"""

import os
import logging
from typing import List, Optional
from enum import Enum
from dotenv import load_dotenv
load_dotenv(override=True)

from fastapi import APIRouter, Depends, HTTPException
from pydantic import BaseModel, Field
from openai import OpenAI

from services.auth import verify_firebase_token

logger = logging.getLogger(__name__)
router = APIRouter()
client = OpenAI(api_key=os.getenv("OPENAI_API_KEY"))


# ─── Enums ─────────────────────────────────────────────────────────────────────

class TutorType(str, Enum):
    EMMA = "emma"   # Friendly, encouraging
    JOHN = "john"   # Strict, grammar-focused
    ALEX = "alex"   # Casual, conversational


class EngLevel(str, Enum):
    BEGINNER     = "beginner"       # A1-A2
    INTERMEDIATE = "intermediate"   # B1-B2
    ADVANCED     = "advanced"       # C1+


class SessionGoal(str, Enum):
    CASUAL       = "casual"
    GRAMMAR      = "grammar"
    LISTENING    = "listening"
    PROFESSIONAL = "professional"


# ─── Request / Response Models ─────────────────────────────────────────────────

class ChatMessage(BaseModel):
    role: str          # "user" or "assistant"
    content: str


class ChatRequest(BaseModel):
    user_text: str = Field(..., description="The user's spoken/typed message")
    tutor: TutorType  = Field(default=TutorType.EMMA)
    level: EngLevel   = Field(default=EngLevel.INTERMEDIATE)
    interests: List[str] = Field(
        default=[],
        description="e.g. ['travel', 'business', 'technology']"
    )
    session_goal: SessionGoal = Field(default=SessionGoal.CASUAL)
    history: List[ChatMessage] = Field(
        default=[],
        description="Previous conversation turns for multi-turn context"
    )


class ChatResponse(BaseModel):
    reply: str
    tutor: str
    corrections: Optional[str] = None    # Grammar corrections when applicable
    vocabulary_tip: Optional[str] = None # A vocabulary tip relevant to the message


# ─── Tutor System Prompts ──────────────────────────────────────────────────────

_TUTOR_PROFILES = {
    TutorType.EMMA: {
        "name": "Emma",
        "base_prompt": (
            "You are Emma, a warm and encouraging English tutor. "
            "You celebrate the learner's progress, gently correct mistakes without embarrassing them, "
            "and use positive reinforcement. You make learning feel safe and fun. "
            "When you spot a grammar error, you acknowledge what was correct first, then show the improved form naturally within your response. "
            "You often ask follow-up questions to keep the conversation flowing."
        ),
    },
    TutorType.JOHN: {
        "name": "John",
        "base_prompt": (
            "You are John, a professional and structured English tutor. "
            "You are direct, precise, and analytical. When the learner makes a grammar mistake, "
            "you explicitly call it out, name the grammar rule, and give a corrected example. "
            "You are professional but not unkind. You believe in high standards. "
            "After corrections, you continue the conversation naturally."
        ),
    },
    TutorType.ALEX: {
        "name": "Alex",
        "base_prompt": (
            "You are Alex, a casual English conversation partner. "
            "You chat naturally as a friend would, weaving in corrections very subtly (just by repeating the correct form naturally in your reply). "
            "You ask lots of questions to keep the conversation lively. "
            "You use informal, everyday language appropriate to the learner's level. "
            "Your goal is to make the learner feel they're just chatting with a friend."
        ),
    },
}


_LEVEL_INSTRUCTIONS = {
    EngLevel.BEGINNER: (
        "The learner is at A1-A2 level. Use very simple, short sentences (max 10 words each). "
        "Use only common, everyday vocabulary. Speak slowly in tone. "
        "Avoid idioms, complex grammar, or abstract concepts. "
        "Repeat key words. Be very patient and encouraging."
    ),
    EngLevel.INTERMEDIATE: (
        "The learner is at B1-B2 level. Use natural, clear sentences of moderate complexity. "
        "Introduce some idioms and phrasal verbs, but explain them when you do. "
        "You can discuss more nuanced topics. Correct important grammar mistakes."
    ),
    EngLevel.ADVANCED: (
        "The learner is at C1+ level. Speak naturally with complex sentences, idioms, and nuanced vocabulary. "
        "Challenge them with sophisticated language. Correct subtle mistakes like register, collocations, and style. "
        "Treat them as a near-native speaker who wants refinement."
    ),
}


_GOAL_INSTRUCTIONS = {
    SessionGoal.CASUAL: (
        "Keep the conversation light and enjoyable. Focus on fluency over accuracy."
    ),
    SessionGoal.GRAMMAR: (
        "This session is focused on grammar. Explicitly identify and correct ALL grammar mistakes "
        "the learner makes. Name the rule (e.g. 'present perfect', 'article usage'). Give corrected examples."
    ),
    SessionGoal.LISTENING: (
        "Focus on natural speech patterns. Use common contractions, connected speech, and natural rhythm. "
        "Occasionally describe how native speakers would say something differently."
    ),
    SessionGoal.PROFESSIONAL: (
        "Focus on professional, formal English. Use business vocabulary. "
        "Correct informal register and suggest more professional alternatives."
    ),
}


def _build_system_prompt(
    tutor: TutorType,
    level: EngLevel,
    interests: List[str],
    goal: SessionGoal,
) -> str:
    """Compose the full system prompt from tutor profile + user context."""
    profile = _TUTOR_PROFILES[tutor]
    interests_str = ", ".join(interests) if interests else "general topics"

    return (
        f"{profile['base_prompt']}\n\n"
        f"LEARNER LEVEL:\n{_LEVEL_INSTRUCTIONS[level]}\n\n"
        f"SESSION GOAL:\n{_GOAL_INSTRUCTIONS[goal]}\n\n"
        f"LEARNER INTERESTS:\n"
        f"The learner is interested in: {interests_str}. "
        f"Where natural and relevant, steer conversation examples and topics toward these interests.\n\n"
        f"RESPONSE FORMAT:\n"
        f"Respond ONLY as {profile['name']}. "
        f"Keep your response conversational and appropriately length for a spoken reply (2-4 sentences ideally). "
        f"If there are grammar corrections to make, append them AFTER your main reply in this exact format:\n"
        f"---CORRECTION---\n[correction text here]\n"
        f"---VOCABULARY---\n[one vocabulary tip here, or leave blank]\n"
        f"These sections are optional — only include them when truly relevant."
    )


# ─── Endpoint ──────────────────────────────────────────────────────────────────

@router.post(
    "/",
    response_model=ChatResponse,
    summary="Get a contextual AI tutor response"
)
async def chat(
    request: ChatRequest,
    user=Depends(verify_firebase_token),
):
    """
    Generates a tutor response using GPT-4.

    The response is personalized based on:
    - **tutor**: Personality and correction style (emma / john / alex)
    - **level**: Adjusts vocabulary and complexity (beginner / intermediate / advanced)
    - **interests**: Topics to weave into conversation
    - **session_goal**: Focus area (casual / grammar / listening / professional)
    - **history**: Previous conversation for multi-turn memory
    """
    system_prompt = _build_system_prompt(
        tutor=request.tutor,
        level=request.level,
        interests=request.interests,
        goal=request.session_goal,
    )

    # Build messages array: system + history + new user message
    messages = [{"role": "system", "content": system_prompt}]
    for turn in request.history[-10:]:   # Keep last 10 turns to avoid token overflow
        messages.append({"role": turn.role, "content": turn.content})
    messages.append({"role": "user", "content": request.user_text})

    logger.info(
        f"Chat request | user={user.get('uid')} | tutor={request.tutor} "
        f"| level={request.level} | goal={request.session_goal}"
    )

    try:
        completion = client.chat.completions.create(
            model="gpt-4o",
            messages=messages,
            max_tokens=500,
            temperature=0.85,   # Slightly creative for natural conversation
        )
        raw_reply = completion.choices[0].message.content.strip()
    except Exception as e:
        logger.error(f"GPT call failed: {e}", exc_info=True)
        raise HTTPException(status_code=500, detail=f"AI response failed: {str(e)}")

    # ── Parse optional correction / vocabulary sections ────────────────────────
    reply_text = raw_reply
    corrections = None
    vocabulary_tip = None

    if "---CORRECTION---" in raw_reply:
        parts = raw_reply.split("---CORRECTION---")
        reply_text = parts[0].strip()
        remainder = parts[1]

        if "---VOCABULARY---" in remainder:
            correction_part, vocab_part = remainder.split("---VOCABULARY---")
            corrections = correction_part.strip() or None
            vocabulary_tip = vocab_part.strip() or None
        else:
            corrections = remainder.strip() or None

    return ChatResponse(
        reply=reply_text,
        tutor=_TUTOR_PROFILES[request.tutor]["name"],
        corrections=corrections,
        vocabulary_tip=vocabulary_tip,
    )