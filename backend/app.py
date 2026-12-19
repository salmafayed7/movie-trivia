"""Movie Trivia Battle API (Flask). Run: gunicorn -w 2 -b 0.0.0.0:5000 app:app"""
import logging
import os
import re

from flask import Flask, g, jsonify, request
from flask_cors import CORS
from werkzeug.exceptions import HTTPException
from werkzeug.security import check_password_hash, generate_password_hash

import db
import game
from auth import login_required, make_token
from errors import ApiError
from notify import notify

USERNAME_RE = re.compile(r"[A-Za-z0-9_.-]{3,30}")
EMAIL_RE = re.compile(r"[^@\s]+@[^@\s]+\.[^@\s]+")
# Used so that unknown usernames cost the same time as wrong passwords.
_DUMMY_HASH = generate_password_hash("dummy-password")

log = logging.getLogger(__name__)


def err(status, message):
    return jsonify({"error": message}), status


def json_body():
    data = request.get_json(silent=True)
    return data if isinstance(data, dict) else {}


def is_text(value):
    """A string PostgreSQL can store (no NUL bytes or lone surrogates)."""
    if not isinstance(value, str) or "\x00" in value:
        return False
    try:
        value.encode("utf-8")
    except UnicodeEncodeError:
        return False
    return True


def create_app():
    if not os.environ.get("JWT_SECRET"):
        raise RuntimeError("JWT_SECRET environment variable must be set")

    app = Flask(__name__)
    app.config["MAX_CONTENT_LENGTH"] = 16 * 1024  # every request is a small JSON body
    app.json.sort_keys = False
    logging.basicConfig(level=logging.INFO)

    # Only matters for local development; production is same-origin via CloudFront.
    origins = os.environ.get("CORS_ORIGINS", "http://localhost:8080,http://127.0.0.1:8080")
    CORS(
        app,
        resources={r"/api/*": {"origins": [o.strip() for o in origins.split(",") if o.strip()]}},
        allow_headers=["Authorization", "Content-Type"],
        methods=["GET", "POST", "OPTIONS"],
    )

    register_errors(app)
    register_routes(app)
    return app


# --------------------------------------------------------------------------
# Error handlers: every error is JSON {"error": "..."}
# --------------------------------------------------------------------------
def register_errors(app):
    friendly = {
        400: "Bad request.",
        401: "Please log in first.",
        403: "You are not allowed to do that.",
        404: "Not found.",
        405: "Method not allowed.",
        413: "Request is too large.",
        415: "Unsupported media type.",
        503: "Service unavailable. Please try again.",
    }

    @app.errorhandler(ApiError)
    def handle_api_error(e):
        return err(e.status, e.message)

    @app.errorhandler(HTTPException)
    def handle_http(e):
        code = e.code or 500
        return err(code, friendly.get(code, "Something went wrong."))

    @app.errorhandler(Exception)
    def handle_unexpected(e):
        log.exception("Unhandled error")
        return err(500, "Something went wrong on our side. Please try again.")


# --------------------------------------------------------------------------
# Routes
# --------------------------------------------------------------------------
def register_routes(app):
    # ---- health ----------------------------------------------------------
    @app.get("/api/health")
    def health():
        return jsonify({"status": "ok"})

    @app.get("/api/health/db")
    def health_db():
        try:
            db.check_db()
        except Exception:
            log.exception("DB health check failed")
            return err(503, "Database unavailable.")
        return jsonify({"status": "ok"})

    # ---- auth ------------------------------------------------------------
    @app.post("/api/register")
    def register():
        body = json_body()
        username = body.get("username")
        email = body.get("email")
        password = body.get("password")
        if not all(is_text(x) for x in (username, email, password)):
            return err(400, "Username, email and password are required.")
        username = username.strip()
        email = email.strip().lower()

        if not USERNAME_RE.fullmatch(username):
            return err(400, "Username must be 3-30 characters: letters, numbers, _ . -")
        if len(email) > 254 or not EMAIL_RE.fullmatch(email):
            return err(400, "Please enter a valid email address.")
        if len(password) < 6:
            return err(400, "Password must be at least 6 characters.")

        pw_hash = generate_password_hash(password)
        try:
            with db.transaction() as cur:
                cur.execute(
                    "INSERT INTO users (username, email, password_hash) VALUES (%s, %s, %s) RETURNING id",
                    (username, email, pw_hash),
                )
                uid = cur.fetchone()["id"]
        except db.UniqueViolation as e:
            if "email" in (e.diag.constraint_name or ""):
                return err(409, "That email is already registered.")
            return err(409, "That username is already taken.")

        notify("New player", "New player: %s" % username)
        return jsonify({"token": make_token(uid), "user": {"id": uid, "username": username}}), 201

    @app.post("/api/login")
    def login():
        body = json_body()
        username = body.get("username")
        password = body.get("password")
        if not is_text(username) or not is_text(password):
            return err(401, "Wrong username or password.")

        with db.transaction() as cur:
            cur.execute(
                "SELECT id, username, password_hash FROM users WHERE lower(username) = lower(%s)",
                (username.strip(),),
            )
            user = cur.fetchone()

        # Hash outside the transaction so a slow hash does not hold a connection.
        ok = check_password_hash(user["password_hash"] if user else _DUMMY_HASH, password)
        if not user or not ok:
            return err(401, "Wrong username or password.")
        return jsonify({"token": make_token(user["id"]), "user": {"id": user["id"], "username": user["username"]}})

    # ---- game ------------------------------------------------------------
    @app.post("/api/games")
    @login_required
    def start_game():
        difficulty = json_body().get("difficulty", "mixed")
        if difficulty not in game.DIFFICULTIES:
            return err(400, "Invalid difficulty.")
        with db.transaction() as cur:
            started = game.start_game(cur, g.user_id, difficulty)
        return jsonify(started), 201

    @app.get("/api/games/<game_id>/question")
    @login_required
    def question(game_id):
        with db.transaction() as cur:
            current = game.current_question(cur, g.user_id, game_id)
        return jsonify(current)

    @app.post("/api/games/<game_id>/answer")
    @login_required
    def answer(game_id):
        body = json_body()
        with db.transaction() as cur:
            response, new_leader_score = game.submit_answer(cur, g.user_id, game_id, body)
            if new_leader_score is not None:
                cur.execute("SELECT username FROM users WHERE id = %s", (g.user_id,))
                username = cur.fetchone()["username"]
        # Only after the commit, so we never announce a score that was rolled back.
        if new_leader_score is not None:
            notify("New weekly leader", "New weekly leader: %s with %d" % (username, new_leader_score))
        return jsonify(response)

    @app.get("/api/games/<game_id>/result")
    @login_required
    def result(game_id):
        with db.transaction() as cur:
            summary = game.result(cur, g.user_id, game_id)
        return jsonify(summary)

    # ---- leaderboard and stats -------------------------------------------
    @app.get("/api/leaderboard")
    def leaderboard():
        with db.transaction() as cur:
            board = game.leaderboard(cur)
        return jsonify(board)

    @app.get("/api/me/stats")
    @login_required
    def my_stats():
        with db.transaction() as cur:
            stats = game.user_stats(cur, g.user_id)
        return jsonify(stats)


app = create_app()
