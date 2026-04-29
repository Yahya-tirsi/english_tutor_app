"""
English Tutor App - FastAPI Backend
=====================================
Main application entry point.
Handles routing, middleware, CORS, and startup configuration.
"""

from dotenv import load_dotenv
load_dotenv()  # Load .env file automatically on startup

from fastapi import FastAPI, Depends, HTTPException, status
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse
import uvicorn
import logging

from services.auth import verify_firebase_token
from services.whisper import router as whisper_router
from services.chat import router as chat_router
from services.tts import router as tts_router

# ─── Logging Setup ─────────────────────────────────────────────────────────────
logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s [%(levelname)s] %(name)s - %(message)s"
)
logger = logging.getLogger(__name__)

# ─── App Initialization ────────────────────────────────────────────────────────
app = FastAPI(
    title="English Tutor API",
    description="Backend for English learning via voice conversations with AI tutors.",
    version="1.0.0",
    docs_url="/docs",
    redoc_url="/redoc"
)

# ─── CORS Configuration ────────────────────────────────────────────────────────
# Allow Flutter app (mobile) and local dev to call the API
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],        # Restrict to your domain in production
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# ─── Route Registration ────────────────────────────────────────────────────────
app.include_router(whisper_router, prefix="/speech-to-text", tags=["Speech to Text"])
app.include_router(chat_router,    prefix="/chat",           tags=["Chat"])
app.include_router(tts_router,     prefix="/text-to-speech", tags=["Text to Speech"])


# ─── Health Check ──────────────────────────────────────────────────────────────
@app.get("/", tags=["Health"])
async def root():
    return {"status": "ok", "message": "English Tutor API is running 🎓"}


@app.get("/health", tags=["Health"])
async def health_check():
    return {
        "status": "healthy",
        "version": "1.0.0",
        "services": ["whisper", "chat", "tts", "auth"]
    }


# ─── Protected Test Endpoint ───────────────────────────────────────────────────
@app.get("/protected", tags=["Auth"])
async def protected_route(user=Depends(verify_firebase_token)):
    """Example of a protected endpoint requiring Firebase auth."""
    return {
        "message": f"Hello {user.get('name', 'User')}! You are authenticated.",
        "uid": user.get("uid"),
        "email": user.get("email")
    }


# ─── Global Exception Handler ──────────────────────────────────────────────────
@app.exception_handler(Exception)
async def global_exception_handler(request, exc):
    logger.error(f"Unhandled exception: {exc}", exc_info=True)
    return JSONResponse(
        status_code=500,
        content={"error": "Internal server error", "detail": str(exc)}
    )


# ─── Entry Point ───────────────────────────────────────────────────────────────
if __name__ == "__main__":
    uvicorn.run(
        "main:app",
        host="0.0.0.0",
        port=8000,
        reload=True,          # Hot-reload in dev
        log_level="info"
    )