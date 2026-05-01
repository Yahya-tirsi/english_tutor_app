"""
services/progress.py
=====================
FastAPI router for:
  - POST /progress/conversation    → save a completed conversation
  - GET  /progress/conversations   → get user's conversation history
  - POST /progress/goal            → update daily goal
  - GET  /progress/summary         → analytics summary
  - POST /progress/notifications   → save notification preferences
  - GET  /progress/notifications   → get notification preferences

All data is stored per-user in a local JSON file (dev mode).
In production, replace with Firestore / PostgreSQL.
"""

import os
import json
import logging
from typing import List, Optional
from datetime import datetime, date
from pathlib import Path

from fastapi import APIRouter, Depends, HTTPException
from pydantic import BaseModel

from services.auth import verify_firebase_token, get_user_id

logger = logging.getLogger(__name__)
router = APIRouter()

# ── Simple file-based storage (replace with DB in production) ─────────────────
DATA_DIR = Path(os.getenv("DATA_DIR", "./data"))
DATA_DIR.mkdir(exist_ok=True)


def _user_file(uid: str, key: str) -> Path:
    user_dir = DATA_DIR / uid
    user_dir.mkdir(exist_ok=True)
    return user_dir / f"{key}.json"


def _read(uid: str, key: str, default=None):
    f = _user_file(uid, key)
    if not f.exists():
        return default
    try:
        return json.loads(f.read_text())
    except Exception:
        return default


def _write(uid: str, key: str, data):
    _user_file(uid, key).write_text(json.dumps(data, default=str))


# ─── Models ────────────────────────────────────────────────────────────────────

class ConversationIn(BaseModel):
    id: str
    date: str                   # ISO datetime string
    topic: str
    tutor_id: str
    duration_seconds: int
    corrections: List[str] = []
    suggestions: List[str] = []
    summary: Optional[str] = None
    wpm: Optional[float] = None
    filler_words: Optional[int] = None
    level: str = "intermediate"


class DailyGoalIn(BaseModel):
    minutes: int                 # 4 | 6 | 8 | 10
    label: str


class NotificationPrefsIn(BaseModel):
    enabled: bool
    hour: int
    minute: int
    days: List[int]              # ISO weekdays 1=Mon..7=Sun


class SpeakingTimeIn(BaseModel):
    seconds: int
    date: Optional[str] = None   # YYYY-MM-DD, defaults to today


# ─── Endpoints ─────────────────────────────────────────────────────────────────

@router.post("/conversation", summary="Save a completed conversation")
async def save_conversation(
    body: ConversationIn,
    user=Depends(verify_firebase_token),
):
    uid = get_user_id(user)
    conversations = _read(uid, "conversations", [])
    conversations.insert(0, body.dict())
    # Keep max 200 conversations
    conversations = conversations[:200]
    _write(uid, "conversations", conversations)
    logger.info(f"Saved conversation for {uid}: {body.topic}")
    return {"status": "saved", "total": len(conversations)}


@router.get("/conversations", summary="Get conversation history")
async def get_conversations(
    limit: int = 50,
    user=Depends(verify_firebase_token),
):
    uid = get_user_id(user)
    convs = _read(uid, "conversations", [])
    return {"conversations": convs[:limit], "total": len(convs)}


@router.post("/goal", summary="Update daily speaking goal")
async def set_goal(
    body: DailyGoalIn,
    user=Depends(verify_firebase_token),
):
    uid = get_user_id(user)
    _write(uid, "daily_goal", body.dict())
    return {"status": "saved", "goal": body.dict()}


@router.get("/goal", summary="Get daily speaking goal")
async def get_goal(user=Depends(verify_firebase_token)):
    uid = get_user_id(user)
    goal = _read(uid, "daily_goal", {"minutes": 6, "label": "Strong Start"})
    return goal


@router.post("/speaking-time", summary="Log speaking time for today")
async def log_speaking_time(
    body: SpeakingTimeIn,
    user=Depends(verify_firebase_token),
):
    uid = get_user_id(user)
    day = body.date or date.today().isoformat()
    key = f"speaking_{day.replace('-', '_')}"
    existing = _read(uid, key, 0)
    total = existing + body.seconds
    _write(uid, key, total)
    return {"status": "logged", "date": day, "total_seconds": total}


@router.get("/speaking-time", summary="Get today's speaking time")
async def get_speaking_time(user=Depends(verify_firebase_token)):
    uid = get_user_id(user)
    day = date.today().isoformat()
    key = f"speaking_{day.replace('-', '_')}"
    total = _read(uid, key, 0)
    return {"date": day, "total_seconds": total, "total_minutes": total // 60}


@router.post("/notifications", summary="Save notification preferences")
async def save_notifications(
    body: NotificationPrefsIn,
    user=Depends(verify_firebase_token),
):
    uid = get_user_id(user)
    _write(uid, "notif_prefs", body.dict())
    return {"status": "saved"}


@router.get("/notifications", summary="Get notification preferences")
async def get_notifications(user=Depends(verify_firebase_token)):
    uid = get_user_id(user)
    prefs = _read(uid, "notif_prefs", {
        "enabled": False, "hour": 9, "minute": 0, "days": [1,2,3,4,5]
    })
    return prefs


@router.get("/summary", summary="Get user analytics summary")
async def get_summary(user=Depends(verify_firebase_token)):
    uid = get_user_id(user)
    convs = _read(uid, "conversations", [])

    total_sessions = len(convs)
    total_corrections = sum(len(c.get("corrections", [])) for c in convs)
    total_filler = sum(c.get("filler_words", 0) or 0 for c in convs)
    wpm_list = [c["wpm"] for c in convs if c.get("wpm")]
    avg_wpm = sum(wpm_list) / len(wpm_list) if wpm_list else 0

    # Weekly stats (last 7 days)
    weekly = []
    today = date.today()
    for i in range(6, -1, -1):
        from datetime import timedelta
        d = today - timedelta(days=i)
        day_convs = [
            c for c in convs
            if c.get("date", "").startswith(d.isoformat())
        ]
        day_mins  = sum(c.get("duration_seconds", 0) for c in day_convs) // 60
        day_wpms  = [c["wpm"] for c in day_convs if c.get("wpm")]
        day_wpm   = sum(day_wpms) / len(day_wpms) if day_wpms else 0
        weekly.append({
            "date": d.isoformat(),
            "minutes": day_mins,
            "avg_wpm": round(day_wpm, 1),
            "sessions": len(day_convs),
        })

    return {
        "total_sessions":    total_sessions,
        "total_corrections": total_corrections,
        "total_filler_words": total_filler,
        "avg_wpm":           round(avg_wpm, 1),
        "weekly":            weekly,
    }