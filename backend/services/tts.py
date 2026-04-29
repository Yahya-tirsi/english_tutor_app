"""
services/tts.py
================
Text-to-Speech service using OpenAI TTS API.
Each tutor is assigned a unique voice for consistent identity:
  - Emma (friendly)  → 'nova'   (warm, approachable female)
  - John (strict)    → 'onyx'   (deep, authoritative male)
  - Alex (casual)    → 'echo'   (neutral, conversational)
"""

import os
import io
import logging
from enum import Enum
from typing import Optional
from dotenv import load_dotenv
load_dotenv(override=True)

from fastapi import APIRouter, Depends, HTTPException, Response
from fastapi.responses import StreamingResponse
from pydantic import BaseModel, Field
from openai import OpenAI

from services.auth import verify_firebase_token

logger = logging.getLogger(__name__)
router = APIRouter()
client = OpenAI(api_key=os.getenv("OPENAI_API_KEY"))


# ─── Voice Mapping ─────────────────────────────────────────────────────────────
# OpenAI TTS voices: alloy | echo | fable | onyx | nova | shimmer
TUTOR_VOICES = {
    "emma": "nova",    # Warm, friendly female voice
    "john": "onyx",    # Deep, authoritative male voice
    "alex": "echo",    # Neutral, conversational voice
}

# Default speed per tutor (1.0 = normal)
TUTOR_SPEEDS = {
    "emma": 0.95,   # Slightly slower — encouraging, patient
    "john": 1.0,    # Normal — clear and professional
    "alex": 1.05,   # Slightly faster — casual, natural
}


# ─── Request Model ─────────────────────────────────────────────────────────────

class TTSRequest(BaseModel):
    text: str = Field(..., description="Text to convert to speech")
    tutor: str = Field(
        default="emma",
        description="Tutor identifier: 'emma', 'john', or 'alex'"
    )
    speed: Optional[float] = Field(
        default=None,
        ge=0.25,
        le=4.0,
        description="Speech speed override (0.25–4.0). Defaults to tutor preset."
    )


# ─── Endpoint ──────────────────────────────────────────────────────────────────

@router.post(
    "/",
    summary="Convert text to speech using a tutor's unique voice",
    response_class=StreamingResponse,
    responses={
        200: {
            "content": {"audio/mpeg": {}},
            "description": "MP3 audio stream of the synthesized speech"
        }
    }
)
async def text_to_speech(
    request: TTSRequest,
    user=Depends(verify_firebase_token),
):
    """
    Converts text to speech using the voice assigned to the specified tutor.

    - Returns an **MP3 audio stream** directly (no base64 encoding).
    - Flutter client should stream/play this directly using `audioplayers` or `just_audio`.

    Voice assignments:
    - `emma` → nova  (warm female)
    - `john` → onyx  (deep male)
    - `alex` → echo  (neutral conversational)
    """
    tutor_key = request.tutor.lower().strip()

    # Validate tutor key
    if tutor_key not in TUTOR_VOICES:
        raise HTTPException(
            status_code=400,
            detail=f"Unknown tutor '{request.tutor}'. Choose from: {list(TUTOR_VOICES.keys())}"
        )

    voice = TUTOR_VOICES[tutor_key]
    speed = request.speed if request.speed is not None else TUTOR_SPEEDS[tutor_key]

    # Truncate extremely long texts to avoid API errors
    text = request.text[:4096]
    if not text.strip():
        raise HTTPException(status_code=400, detail="Text cannot be empty.")

    logger.info(
        f"TTS request | user={user.get('uid')} | tutor={tutor_key} "
        f"| voice={voice} | chars={len(text)}"
    )

    try:
        response = client.audio.speech.create(
            model="tts-1",          # tts-1-hd for higher quality (slower)
            voice=voice,
            input=text,
            speed=speed,
            response_format="mp3",
        )

        # Stream the audio bytes back
        audio_bytes = response.content
        return StreamingResponse(
            io.BytesIO(audio_bytes),
            media_type="audio/mpeg",
            headers={
                "Content-Disposition": f'attachment; filename="{tutor_key}_response.mp3"',
                "Content-Length": str(len(audio_bytes)),
                "X-Tutor-Voice": voice,
            }
        )

    except Exception as e:
        logger.error(f"TTS generation failed: {e}", exc_info=True)
        raise HTTPException(status_code=500, detail=f"TTS failed: {str(e)}")


# ─── Voice Info Endpoint (no auth needed) ─────────────────────────────────────

@router.get("/voices", summary="List available tutor voices")
async def list_voices():
    """Returns the voice configuration for each tutor."""
    return {
        "tutors": [
            {
                "id": "emma",
                "name": "Emma",
                "voice": TUTOR_VOICES["emma"],
                "speed": TUTOR_SPEEDS["emma"],
                "description": "Friendly, encouraging female tutor"
            },
            {
                "id": "john",
                "name": "John",
                "voice": TUTOR_VOICES["john"],
                "speed": TUTOR_SPEEDS["john"],
                "description": "Strict, grammar-focused male tutor"
            },
            {
                "id": "alex",
                "name": "Alex",
                "voice": TUTOR_VOICES["alex"],
                "speed": TUTOR_SPEEDS["alex"],
                "description": "Casual conversational partner"
            },
        ]
    }