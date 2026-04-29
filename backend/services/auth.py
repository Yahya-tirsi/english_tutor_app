"""
services/auth.py
=================
Firebase Google authentication service.
Verifies ID tokens issued by Firebase on the Flutter client,
and returns the decoded user payload for downstream use.
"""

import os
import logging
from typing import Dict, Any
from dotenv import load_dotenv
load_dotenv(override=True)  # ensure .env is loaded even when imported directly

import firebase_admin
from firebase_admin import credentials, auth as firebase_auth
from fastapi import HTTPException, Security, status
from fastapi.security import HTTPBearer, HTTPAuthorizationCredentials

logger = logging.getLogger(__name__)

# ─── Firebase Initialization ───────────────────────────────────────────────────
# Expects GOOGLE_APPLICATION_CREDENTIALS env var pointing to serviceAccountKey.json
# OR you can embed the credentials dict directly (not recommended for production).
_firebase_initialized = False

def _init_firebase():
    global _firebase_initialized
    if _firebase_initialized:
        return
    try:
        cred_path = os.getenv("GOOGLE_APPLICATION_CREDENTIALS")
        if cred_path:
            cred = credentials.Certificate(cred_path)
            firebase_admin.initialize_app(cred)
            logger.info("Firebase initialized from service account file.")
        else:
            # Fallback: use Application Default Credentials (Cloud Run / GKE)
            firebase_admin.initialize_app()
            logger.info("Firebase initialized from Application Default Credentials.")
        _firebase_initialized = True
    except Exception as e:
        logger.error(f"Firebase initialization failed: {e}")
        raise RuntimeError("Could not initialize Firebase Admin SDK.") from e

_init_firebase()

# ─── Bearer Token Scheme ───────────────────────────────────────────────────────
_bearer_scheme = HTTPBearer(auto_error=True)


async def verify_firebase_token(
    credentials: HTTPAuthorizationCredentials = Security(_bearer_scheme)
) -> Dict[str, Any]:
    """
    FastAPI dependency that:
    1. Extracts the Bearer token from the Authorization header.
    2. Verifies the token with Firebase.
    3. Returns the decoded token payload (uid, email, name, etc.).

    Usage:
        @app.get("/my-route")
        async def my_route(user = Depends(verify_firebase_token)):
            ...
    """
    token = credentials.credentials
    try:
        decoded = firebase_auth.verify_id_token(token)
        logger.debug(f"Authenticated user: {decoded.get('uid')}")
        return decoded
    except firebase_auth.ExpiredIdTokenError:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Firebase token has expired. Please re-login.",
            headers={"WWW-Authenticate": "Bearer"},
        )
    except firebase_auth.InvalidIdTokenError:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Invalid Firebase token.",
            headers={"WWW-Authenticate": "Bearer"},
        )
    except Exception as e:
        logger.error(f"Token verification error: {e}")
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Could not validate credentials.",
            headers={"WWW-Authenticate": "Bearer"},
        )


def get_user_id(user: Dict[str, Any]) -> str:
    """Helper: extract uid from decoded token."""
    uid = user.get("uid")
    if not uid:
        raise HTTPException(status_code=400, detail="No uid in token payload.")
    return uid