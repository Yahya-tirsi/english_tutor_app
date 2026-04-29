"""
services/whisper.py
====================
Speech-to-Text service using OpenAI Whisper API.
Accepts an uploaded audio file and returns the transcribed text.
"""

import os
import logging
import tempfile
from typing import Optional
from dotenv import load_dotenv
load_dotenv(override=True)

from fastapi import APIRouter, Depends, File, Form, HTTPException, UploadFile, status
from pydantic import BaseModel
from openai import OpenAI

from services.auth import verify_firebase_token

logger = logging.getLogger(__name__)
router = APIRouter()

# ─── OpenAI Client ────────────────────────────────────────────────────────────
# Set OPENAI_API_KEY in your .env file
client = OpenAI(api_key=os.getenv("OPENAI_API_KEY"))

# ─── Supported audio MIME types ───────────────────────────────────────────────
ALLOWED_AUDIO_TYPES = {
    "audio/mpeg", "audio/mp4", "audio/wav", "audio/webm",
    "audio/ogg", "audio/flac", "audio/m4a", "audio/x-m4a",
    "video/webm",   # webm recorded on browser
}

# ─── Response Model ────────────────────────────────────────────────────────────
class TranscriptionResponse(BaseModel):
    text: str
    language: Optional[str] = None
    duration: Optional[float] = None


# ─── Endpoint ──────────────────────────────────────────────────────────────────
@router.post(
    "/",
    response_model=TranscriptionResponse,
    summary="Convert speech audio to text using Whisper",
)
async def speech_to_text(
    audio: UploadFile = File(..., description="Audio file recorded by the user"),
    language: Optional[str] = Form(
        default=None,
        description="Hint the source language (e.g. 'en'). Leave blank for auto-detect."
    ),
    user=Depends(verify_firebase_token),
):
    """
    Transcribes an uploaded audio file using OpenAI Whisper.

    - **audio**: Binary audio file (wav, mp3, m4a, webm, ogg, flac)
    - **language**: Optional ISO-639-1 language code hint
    - Returns plain text transcription
    """
    # ── Validate content type ─────────────────────────────────────────────────
    content_type = audio.content_type or ""
    if content_type not in ALLOWED_AUDIO_TYPES and not content_type.startswith("audio/"):
        raise HTTPException(
            status_code=status.HTTP_415_UNSUPPORTED_MEDIA_TYPE,
            detail=f"Unsupported audio type: {content_type}. Use wav, mp3, m4a, webm, etc."
        )

    # ── Read audio bytes ──────────────────────────────────────────────────────
    audio_bytes = await audio.read()
    if len(audio_bytes) == 0:
        raise HTTPException(status_code=400, detail="Audio file is empty.")

    # ── Write to temp file (Whisper SDK needs a file-like object with a name) ─
    suffix = _extension_from_content_type(content_type)
    try:
        with tempfile.NamedTemporaryFile(suffix=suffix, delete=False) as tmp:
            tmp.write(audio_bytes)
            tmp_path = tmp.name

        logger.info(f"Transcribing audio ({len(audio_bytes)} bytes) for user {user.get('uid')}")

        with open(tmp_path, "rb") as audio_file:
            kwargs = {
                "model": "whisper-1",
                "file": audio_file,
                "response_format": "verbose_json",   # includes language & duration
            }
            if language:
                kwargs["language"] = language

            response = client.audio.transcriptions.create(**kwargs)

        return TranscriptionResponse(
            text=response.text.strip(),
            language=getattr(response, "language", None),
            duration=getattr(response, "duration", None),
        )

    except Exception as e:
        logger.error(f"Whisper transcription failed: {e}", exc_info=True)
        raise HTTPException(
            status_code=500,
            detail=f"Transcription failed: {str(e)}"
        )
    finally:
        # Clean up temp file
        try:
            os.unlink(tmp_path)
        except Exception:
            pass


def _extension_from_content_type(content_type: str) -> str:
    """Map MIME type → file extension for temp file naming."""
    mapping = {
        "audio/mpeg": ".mp3",
        "audio/mp4": ".mp4",
        "audio/wav": ".wav",
        "audio/webm": ".webm",
        "audio/ogg": ".ogg",
        "audio/flac": ".flac",
        "audio/m4a": ".m4a",
        "audio/x-m4a": ".m4a",
        "video/webm": ".webm",
    }
    return mapping.get(content_type, ".audio")