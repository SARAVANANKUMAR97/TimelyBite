import hashlib
import hmac
import os
from datetime import timedelta

try:
    import jwt
except ImportError:  # fallback to python-jose if pyjwt is not installed
    from jose import jwt
from fastapi import Depends, HTTPException
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer
from sqlalchemy.orm import Session

from .database import get_db
from .models import User, now

SECRET = os.getenv("JWT_SECRET", "change-me-in-production-please-use-a-long-random-secret")
bearer = HTTPBearer(auto_error=False)


def hash_password(password: str) -> str:
    salt = os.urandom(16)
    digest = hashlib.pbkdf2_hmac("sha256", password.encode(), salt, 120_000)
    return salt.hex() + "$" + digest.hex()


def verify_password(password: str, stored: str) -> bool:
    try:
        salt_hex, digest_hex = stored.split("$")
    except ValueError:
        return False
    digest = hashlib.pbkdf2_hmac("sha256", password.encode(), bytes.fromhex(salt_hex), 120_000)
    return hmac.compare_digest(digest.hex(), digest_hex)


def make_token(user_id: int) -> str:
    payload = {"sub": str(user_id), "exp": now() + timedelta(days=30)}
    return jwt.encode(payload, SECRET, algorithm="HS256")


def user_from_token(db: Session, token: str) -> User | None:
    try:
        data = jwt.decode(token, SECRET, algorithms=["HS256"])
        return db.get(User, int(data["sub"]))
    except Exception:
        return None


def current_user(
    creds: HTTPAuthorizationCredentials | None = Depends(bearer),
    db: Session = Depends(get_db),
) -> User:
    user = user_from_token(db, creds.credentials) if creds else None
    if user is None:
        raise HTTPException(401, "Please sign in again")
    return user
