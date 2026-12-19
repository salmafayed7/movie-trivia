"""Meme Battle API (Flask). Run: gunicorn -w 2 -b 0.0.0.0:5000 app:app"""
import logging
import os
import random
import re
import uuid
from datetime import datetime, timedelta, timezone

from flask import Flask, g, jsonify, request, send_from_directory
from flask_cors import CORS
from werkzeug.exceptions import HTTPException, RequestEntityTooLarge
from werkzeug.security import check_password_hash, generate_password_hash

import db
import storage
from auth import login_required, make_token
from notify import notify

MAX_FILE_BYTES = 5 * 1024 * 1024
USERNAME_RE = re.compile(r"^[A-Za-z0-9_.-]{3,30}$")
EMAIL_RE = re.compile(r"^[^@\s]+@[^@\s]+\.[^@\s]+$")
VOTE_MILESTONE = 10
# Used so that unknown usernames cost the same time as wrong passwords.
_DUMMY_HASH = generate_password_hash("dummy-password")

log = logging.getLogger(__name__)


class ApiError(Exception):
    def __init__(self, status, message):
        super().__init__(message)
        self.status = status
        self.message = message


def err(status, message):
    return jsonify({"error": message}), status


def json_body():
    data = request.get_json(silent=True)
    return data if isinstance(data, dict) else {}


def create_app():
    if not os.environ.get("JWT_SECRET"):
        raise RuntimeError("JWT_SECRET environment variable must be set")

    app = Flask(__name__)
    app.config["MAX_CONTENT_LENGTH"] = 6 * 1024 * 1024
    app.json.sort_keys = False
    logging.basicConfig(level=logging.INFO)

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
        413: "File is too large (max 5 MB).",
        415: "Unsupported media type.",
    }

    @app.errorhandler(ApiError)
    def handle_api_error(e):
        return err(e.status, e.message)

    @app.errorhandler(RequestEntityTooLarge)
    def handle_too_large(e):
        return err(413, "File is too large (max 5 MB).")

    @app.errorhandler(HTTPException)
    def handle_http(e):
        code = e.code or 500
        return err(code, friendly.get(code, "Something went wrong."))

    @app.errorhandler(Exception)
    def handle_unexpected(e):
        log.exception("Unhandled error")
        return err(500, "Something went wrong on our side. Please try again.")


# --------------------------------------------------------------------------
# Helpers
# --------------------------------------------------------------------------
def week_bounds(now=None):
    """Monday 00:00 UTC of the current week and the following Monday."""
    now = now or datetime.now(timezone.utc)
    start = (now - timedelta(days=now.weekday())).replace(
        hour=0, minute=0, second=0, microsecond=0
    )
    return start, start + timedelta(days=7)


def pick_meme_a(cur, uid, excluded):
    cur.execute(
        """SELECT id FROM memes
           WHERE uploader_id <> %s AND id <> ALL(%s::int[])
           ORDER BY random() ^ (1 + vote_count) DESC LIMIT 1""",
        (uid, excluded),
    )
    row = cur.fetchone()
    return row["id"] if row else None


def pick_meme_b(cur, uid, a):
    cur.execute(
        """SELECT m.id FROM memes m
           WHERE m.uploader_id <> %(uid)s AND m.id <> %(a)s
             AND NOT EXISTS (SELECT 1 FROM votes v
                             WHERE v.voter_id = %(uid)s
                               AND v.pair_lo = LEAST(%(a)s, m.id)
                               AND v.pair_hi = GREATEST(%(a)s, m.id))
           ORDER BY random() ^ (1 + m.vote_count) DESC LIMIT 1""",
        {"uid": uid, "a": a},
    )
    row = cur.fetchone()
    return row["id"] if row else None


def meme_json(row):
    return {"id": row["id"], "url": storage.media_url(row["url"]), "caption": row["caption"]}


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
            return jsonify({"status": "ok"})
        except Exception:
            log.exception("DB health check failed")
            return err(503, "Database unavailable.")

    # ---- auth ------------------------------------------------------------
    @app.post("/api/register")
    def register():
        body = json_body()
        username = body.get("username")
        email = body.get("email")
        password = body.get("password")
        if not all(isinstance(x, str) for x in (username, email, password)):
            return err(400, "Username, email and password are required.")
        username = username.strip()
        email = email.strip().lower()

        if not USERNAME_RE.match(username):
            return err(400, "Username must be 3-30 characters: letters, numbers, _ . -")
        if len(email) > 255 or not EMAIL_RE.match(email):
            return err(400, "Please enter a valid email address.")
        if len(password) < 6:
            return err(400, "Password must be at least 6 characters.")

        pw_hash = generate_password_hash(password)
        try:
            with db.get_conn() as conn:
                with conn.cursor() as cur:
                    cur.execute(
                        "INSERT INTO users (username, email, password_hash) "
                        "VALUES (%s, %s, %s) RETURNING id",
                        (username, email, pw_hash),
                    )
                    uid = cur.fetchone()["id"]
        except db.UniqueViolation as e:
            if "email" in (e.diag.constraint_name or ""):
                return err(409, "That email is already registered.")
            return err(409, "That username is already taken.")

        return jsonify({"token": make_token(uid), "user": {"id": uid, "username": username}}), 201

    @app.post("/api/login")
    def login():
        body = json_body()
        username = body.get("username")
        password = body.get("password")
        if not isinstance(username, str) or not isinstance(password, str):
            return err(401, "Wrong username or password.")

        with db.get_conn() as conn:
            with conn.cursor() as cur:
                cur.execute(
                    "SELECT id, username, password_hash FROM users "
                    "WHERE lower(username) = lower(%s)",
                    (username.strip(),),
                )
                user = cur.fetchone()

        try:
            stored = user["password_hash"] if user else _DUMMY_HASH
            ok = check_password_hash(stored, password)
        except Exception:
            ok = False
        if not user or not ok:
            return err(401, "Wrong username or password.")
        return jsonify({"token": make_token(user["id"]), "user": {"id": user["id"], "username": user["username"]}})

    # ---- battle ----------------------------------------------------------
    @app.get("/api/battle")
    @login_required
    def battle():
        uid = g.user_id
        with db.get_conn() as conn:
            with conn.cursor() as cur:
                excluded = []
                a = b = None
                for _ in range(10):
                    a = pick_meme_a(cur, uid, excluded)
                    if a is None:
                        break
                    b = pick_meme_b(cur, uid, a)
                    if b is not None:
                        break
                    excluded.append(a)
                if a is None or b is None:
                    raise ApiError(404, "No more battles for you right now.")

                if random.random() < 0.5:
                    a, b = b, a
                battle_id = str(uuid.uuid4())
                cur.execute(
                    "INSERT INTO battles (id, user_id, meme_a_id, meme_b_id) VALUES (%s, %s, %s, %s)",
                    (battle_id, uid, a, b),
                )
                cur.execute("SELECT id, url, caption FROM memes WHERE id IN (%s, %s)", (a, b))
                memes = {r["id"]: r for r in cur.fetchall()}

        return jsonify({"battle_id": battle_id, "a": meme_json(memes[a]), "b": meme_json(memes[b])})

    # ---- vote ------------------------------------------------------------
    @app.post("/api/vote")
    @login_required
    def vote():
        uid = g.user_id
        body = json_body()
        battle_id = body.get("battle_id")
        winner = body.get("winner_id")
        try:
            battle_id = str(uuid.UUID(str(battle_id)))
            if isinstance(winner, bool):
                raise ValueError
            winner = int(winner)
        except (ValueError, TypeError):
            return err(400, "Invalid battle.")

        milestone = None
        try:
            with db.get_conn() as conn:
                with conn.cursor() as cur:
                    # 1. the battle must exist and belong to this user
                    cur.execute(
                        "SELECT meme_a_id, meme_b_id FROM battles WHERE id = %s AND user_id = %s",
                        (battle_id, uid),
                    )
                    bt = cur.fetchone()
                    if not bt:
                        raise ApiError(400, "Invalid battle.")
                    # 2. winner must be one of the two memes
                    if winner not in (bt["meme_a_id"], bt["meme_b_id"]):
                        raise ApiError(400, "Invalid battle.")
                    loser = bt["meme_b_id"] if winner == bt["meme_a_id"] else bt["meme_a_id"]
                    # 3. own-meme check
                    cur.execute("SELECT uploader_id FROM memes WHERE id = %s", (winner,))
                    m = cur.fetchone()
                    if not m:
                        raise ApiError(400, "Invalid battle.")
                    if m["uploader_id"] == uid:
                        raise ApiError(403, "You cannot vote for your own meme.")
                    # 4. record the vote; the DB unique constraints block repeats
                    cur.execute(
                        "INSERT INTO votes (battle_id, voter_id, winner_id, loser_id) "
                        "VALUES (%s, %s, %s, %s)",
                        (battle_id, uid, winner, loser),
                    )
                    # 5. bump the counter
                    cur.execute(
                        "UPDATE memes SET vote_count = vote_count + 1 WHERE id = %s "
                        "RETURNING vote_count, caption",
                        (winner,),
                    )
                    row = cur.fetchone()
                    if row["vote_count"] % VOTE_MILESTONE == 0:
                        milestone = row
        except db.UniqueViolation:
            return err(409, "You already voted on this pair.")

        if milestone:
            notify(
                "Meme reached %d votes" % milestone["vote_count"],
                'The meme "%s" (id %d) just reached %d votes.'
                % (milestone["caption"], winner, milestone["vote_count"]),
            )
        return jsonify({"ok": True})

    # ---- leaderboard -----------------------------------------------------
    @app.get("/api/leaderboard")
    def leaderboard():
        if request.args.get("week", "current") != "current":
            return err(400, "Only week=current is supported.")
        start, end = week_bounds()
        with db.get_conn() as conn:
            with conn.cursor() as cur:
                cur.execute(
                    """SELECT m.id, m.url, m.caption, u.username AS uploader, COUNT(*) AS votes
                       FROM votes v
                       JOIN memes m ON m.id = v.winner_id
                       JOIN users u ON u.id = m.uploader_id
                       WHERE v.created_at >= %s AND v.created_at < %s
                       GROUP BY m.id, m.url, m.caption, u.username, m.created_at
                       ORDER BY votes DESC, m.created_at ASC, m.id ASC
                       LIMIT 50""",
                    (start, end),
                )
                rows = cur.fetchall()
        memes = [
            {
                "id": r["id"],
                "url": storage.media_url(r["url"]),
                "caption": r["caption"],
                "votes": r["votes"],
                "rank": i,
                "uploader": r["uploader"],
            }
            for i, r in enumerate(rows, start=1)
        ]
        return jsonify(
            {
                "week_start": start.date().isoformat(),
                "week_end": (end - timedelta(days=1)).date().isoformat(),
                "memes": memes,
            }
        )

    # ---- memes -----------------------------------------------------------
    @app.post("/api/memes")
    @login_required
    def upload_meme():
        # Accessing request.files/form raises RequestEntityTooLarge (-> JSON 413)
        # when the body exceeds MAX_CONTENT_LENGTH.
        f = request.files.get("file")
        if f is None or not f.filename:
            return err(400, "Please choose an image to upload.")
        caption = (request.form.get("caption") or "").strip()
        if not caption:
            return err(400, "Please add a caption.")
        if len(caption) > 140:
            return err(400, "Caption must be 140 characters or fewer.")

        data = f.read(MAX_FILE_BYTES + 1)
        if len(data) > MAX_FILE_BYTES:
            return err(413, "File is too large (max 5 MB).")
        kind = storage.detect_image(data)
        if not kind:
            return err(415, "Only JPG, PNG, GIF or WebP images are allowed.")

        url = storage.save_image(data, *kind)
        with db.get_conn() as conn:
            with conn.cursor() as cur:
                cur.execute(
                    "INSERT INTO memes (uploader_id, caption, url) VALUES (%s, %s, %s) RETURNING id",
                    (g.user_id, caption, url),
                )
                meme_id = cur.fetchone()["id"]

        notify("New meme uploaded", 'A new meme was uploaded: "%s" (id %d).' % (caption, meme_id))
        return jsonify({"id": meme_id, "url": storage.media_url(url), "caption": caption}), 201

    @app.get("/api/me/memes")
    @login_required
    def my_memes():
        with db.get_conn() as conn:
            with conn.cursor() as cur:
                cur.execute(
                    "SELECT id, url, caption, vote_count AS votes FROM memes "
                    "WHERE uploader_id = %s ORDER BY created_at DESC, id DESC",
                    (g.user_id,),
                )
                rows = cur.fetchall()
        return jsonify(
            [
                {"id": r["id"], "url": storage.media_url(r["url"]), "caption": r["caption"], "votes": r["votes"]}
                for r in rows
            ]
        )

    # ---- local-dev image serving (production: CloudFront serves /memes/*) --
    if not os.environ.get("S3_BUCKET"):

        @app.get("/memes/<path:name>")
        def local_media(name):
            return send_from_directory(storage.UPLOAD_DIR, name)


app = create_app()
