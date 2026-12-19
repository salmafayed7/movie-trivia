"""JWT helpers and the @login_required decorator (stateless auth)."""
import os
import time
from functools import wraps

import jwt
from flask import g, jsonify, request

TOKEN_TTL_SECONDS = 24 * 60 * 60


def _secret():
    secret = os.environ.get("JWT_SECRET")
    if not secret:
        raise RuntimeError("JWT_SECRET is not set")
    return secret


def make_token(user_id):
    now = int(time.time())
    payload = {"sub": str(user_id), "iat": now, "exp": now + TOKEN_TTL_SECONDS}
    return jwt.encode(payload, _secret(), algorithm="HS256")


def decode_token(token):
    """Return the user id (int) or None if the token is invalid/expired."""
    try:
        data = jwt.decode(token, _secret(), algorithms=["HS256"])
        return int(data["sub"])
    except (jwt.PyJWTError, KeyError, ValueError, TypeError):
        return None


def login_required(fn):
    @wraps(fn)
    def wrapper(*args, **kwargs):
        header = request.headers.get("Authorization", "")
        parts = header.split(None, 1)
        user_id = None
        if len(parts) == 2 and parts[0].lower() == "bearer":
            user_id = decode_token(parts[1].strip())
        if user_id is None:
            return jsonify({"error": "Please log in first."}), 401
        g.user_id = user_id
        return fn(*args, **kwargs)

    return wrapper
