"""Game logic: picking questions, serving them, scoring, leaderboard, stats.

All timing uses the database clock (now()), so every instance agrees.
Every function takes a cursor; the caller owns the transaction.
"""
import hashlib
import uuid
from datetime import timedelta, timezone

from errors import ApiError

TOTAL_QUESTIONS = 10
TIME_LIMIT = 15
GRACE_SECONDS = 1.5
MAX_POINTS_PER_QUESTION = 200
DIFFICULTIES = ("mixed", "easy", "medium", "hard")
LEADERBOARD_SIZE = 50
# Leaderboard points = game score x weight. A game's own score (max 2000) is not changed.
LEADERBOARD_WEIGHTS = {"easy": 1.0, "medium": 1.5, "hard": 2.0, "mixed": 1.5}


def shuffled_options(game_id, position, correct_answer, incorrect_answers):
    """Stable order: sort by md5(game_id || position || option_text)."""

    def key(option):
        return hashlib.md5(("%s%d%s" % (game_id, position, option)).encode("utf-8")).hexdigest()

    return sorted([correct_answer] + list(incorrect_answers), key=key)


def score_answer(answer, correct_answer, elapsed):
    """Return (correct, timed_out, points)."""
    if answer is None or elapsed > TIME_LIMIT + GRACE_SECONDS:
        return False, True, 0
    if answer != correct_answer:
        return False, False, 0
    bonus = min(1.0, max(0.0, 1 - elapsed / TIME_LIMIT))
    return True, False, 100 + int(100 * bonus + 0.5)


def leaderboard_score(score, difficulty):
    return int(score * LEADERBOARD_WEIGHTS[difficulty] + 0.5)


def _find_game(cur, uid, game_id):
    """Return the user's game row, or raise 404."""
    try:
        game_id = str(uuid.UUID(game_id))
    except ValueError:
        raise ApiError(404, "Game not found.")
    cur.execute(
        "SELECT id::text AS id, status, score, total_questions, difficulty FROM games "
        "WHERE id = %s AND user_id = %s",
        (game_id, uid),
    )
    game = cur.fetchone()
    if not game:
        raise ApiError(404, "Game not found.")
    return game


def start_game(cur, uid, difficulty):
    # Locking the user row makes two simultaneous "start" requests take turns,
    # so a user never ends up with two active games.
    cur.execute("SELECT id FROM users WHERE id = %s FOR NO KEY UPDATE", (uid,))
    if not cur.fetchone():
        raise ApiError(401, "Please log in first.")

    cur.execute("UPDATE games SET status = 'abandoned' WHERE user_id = %s AND status = 'active'", (uid,))
    cur.execute(
        """SELECT q.id
           FROM questions q
           WHERE (%(diff)s = 'mixed' OR q.difficulty = %(diff)s)
           ORDER BY EXISTS (SELECT 1 FROM game_questions gq JOIN games g ON g.id = gq.game_id
                            WHERE g.user_id = %(uid)s AND gq.question_id = q.id),
                    random()
           LIMIT %(n)s""",
        {"diff": difficulty, "uid": uid, "n": TOTAL_QUESTIONS},
    )
    question_ids = [r["id"] for r in cur.fetchall()]
    if len(question_ids) < TOTAL_QUESTIONS:
        raise ApiError(503, "Not enough questions yet.")

    cur.execute(
        "INSERT INTO games (user_id, difficulty, total_questions) VALUES (%s, %s, %s) "
        "RETURNING id::text AS id",
        (uid, difficulty, TOTAL_QUESTIONS),
    )
    game_id = cur.fetchone()["id"]
    cur.execute(
        "INSERT INTO game_questions (game_id, position, question_id) "
        "SELECT %s, t.position, t.question_id "
        "FROM unnest(%s::int[]) WITH ORDINALITY AS t(question_id, position)",
        (game_id, question_ids),
    )
    return {"game_id": game_id, "total": TOTAL_QUESTIONS, "time_limit": TIME_LIMIT}


def current_question(cur, uid, game_id):
    game = _find_game(cur, uid, game_id)
    if game["status"] != "active":
        raise ApiError(409, "This game is already finished.")

    cur.execute(
        """SELECT gq.position, q.difficulty, q.category, q.question,
                  q.correct_answer, q.incorrect_answers
           FROM game_questions gq JOIN questions q ON q.id = gq.question_id
           WHERE gq.game_id = %s AND gq.answered_at IS NULL
           ORDER BY gq.position LIMIT 1""",
        (game["id"],),
    )
    q = cur.fetchone()
    if not q:
        raise ApiError(409, "This game is already finished.")

    # COALESCE sets shown_at only the first time: a refresh never resets the timer.
    cur.execute(
        "UPDATE game_questions SET shown_at = COALESCE(shown_at, now()) "
        "WHERE game_id = %s AND position = %s "
        "RETURNING EXTRACT(EPOCH FROM (now() - shown_at)) AS elapsed",
        (game["id"], q["position"]),
    )
    elapsed = max(0.0, float(cur.fetchone()["elapsed"]))

    return {
        "position": q["position"],
        "total": game["total_questions"],
        "difficulty": q["difficulty"],
        "category": q["category"],
        "question": q["question"],
        "options": shuffled_options(game["id"], q["position"], q["correct_answer"], q["incorrect_answers"]),
        "seconds_left": max(0, int(TIME_LIMIT - elapsed)),
    }


def submit_answer(cur, uid, game_id, body):
    """Record one answer. Returns (response, new_leader_score_or_None)."""
    game = _find_game(cur, uid, game_id)  # 404 first

    position = body.get("position")
    answer = body.get("answer")
    if (
        type(position) is not int  # rejects bools, floats and strings
        or not 1 <= position <= TOTAL_QUESTIONS
        or "answer" not in body
        or not (answer is None or isinstance(answer, str))
    ):
        raise ApiError(400, "Invalid answer.")

    # Row locks: two simultaneous answers take turns, and starting a new game
    # cannot abandon this one halfway through.
    cur.execute(
        """SELECT gq.shown_at, gq.answered_at,
                  EXTRACT(EPOCH FROM (now() - gq.shown_at)) AS elapsed,
                  q.correct_answer, q.incorrect_answers, g.status, g.total_questions, g.difficulty
           FROM game_questions gq
           JOIN games g     ON g.id = gq.game_id
           JOIN questions q ON q.id = gq.question_id
           WHERE gq.game_id = %s AND g.user_id = %s AND gq.position = %s
           FOR UPDATE OF gq, g""",
        (game["id"], uid, position),
    )
    row = cur.fetchone()
    if not row or row["shown_at"] is None:
        raise ApiError(400, "Invalid answer.")
    options = shuffled_options(game["id"], position, row["correct_answer"], row["incorrect_answers"])
    if answer is not None and answer not in options:
        raise ApiError(400, "Invalid answer.")
    already = ApiError(409, "You already answered this question.")
    if row["answered_at"] is not None or row["status"] != "active":
        raise already

    correct, timed_out, points = score_answer(answer, row["correct_answer"], float(row["elapsed"]))
    cur.execute(
        "UPDATE game_questions SET answered_at = now(), chosen_answer = %s, is_correct = %s, points = %s "
        "WHERE game_id = %s AND position = %s AND answered_at IS NULL",
        (None if timed_out else answer, correct, points, game["id"], position),
    )
    if cur.rowcount != 1:
        raise already
    cur.execute("UPDATE games SET score = score + %s WHERE id = %s RETURNING score", (points, game["id"]))
    score = cur.fetchone()["score"]

    finished = position == row["total_questions"]
    new_leader_score = None
    if finished:
        top = leaderboard_rows(cur, *week_bounds(cur), limit=1)  # before this game counts
        weighted = leaderboard_score(score, row["difficulty"])
        if weighted > 0 and (not top or weighted > top[0]["score"]):
            new_leader_score = weighted
        cur.execute("UPDATE games SET status = 'finished', finished_at = now() WHERE id = %s", (game["id"],))

    response = {
        "correct": correct,
        "timed_out": timed_out,
        "correct_answer": row["correct_answer"],
        "points": points,
        "score": score,
        "finished": finished,
    }
    return response, new_leader_score


def week_bounds(cur):
    """Monday 00:00 UTC of the current week and the following Monday."""
    cur.execute("SELECT date_trunc('week', now() AT TIME ZONE 'UTC') AS start")
    start = cur.fetchone()["start"].replace(tzinfo=timezone.utc)
    return start, start + timedelta(days=7)


def leaderboard_rows(cur, start, end, limit=LEADERBOARD_SIZE):
    """Best finished game per user in [start, end), ranked by weighted score."""
    cur.execute(
        """WITH week AS (
             SELECT user_id, finished_at,
                    round(score * CASE difficulty WHEN 'easy' THEN %(easy)s WHEN 'medium' THEN %(medium)s
                                                  WHEN 'hard' THEN %(hard)s ELSE %(mixed)s END::numeric)::int AS score
             FROM games
             WHERE status = 'finished' AND finished_at >= %(start)s AND finished_at < %(end)s
           ),
           best AS (
             SELECT DISTINCT ON (user_id) user_id, score, finished_at,
                    count(*) OVER (PARTITION BY user_id) AS games_played
             FROM week
             ORDER BY user_id, score DESC, finished_at ASC
           )
           SELECT b.user_id, u.username, b.score, b.games_played
           FROM best b JOIN users u ON u.id = b.user_id
           ORDER BY b.score DESC, b.finished_at ASC, b.user_id
           LIMIT %(limit)s""",
        {"start": start, "end": end, "limit": limit, **LEADERBOARD_WEIGHTS},
    )
    return cur.fetchall()


def leaderboard(cur):
    start, end = week_bounds(cur)
    return {
        "week_start": start.date().isoformat(),
        "week_end": (end - timedelta(days=1)).date().isoformat(),
        "players": [
            {"rank": rank, "username": r["username"], "score": r["score"], "games_played": r["games_played"]}
            for rank, r in enumerate(leaderboard_rows(cur, start, end), start=1)
        ],
    }


def result(cur, uid, game_id):
    game = _find_game(cur, uid, game_id)
    if game["status"] != "finished":
        raise ApiError(409, "This game is not finished yet.")

    cur.execute(
        """SELECT gq.position, q.question, gq.chosen_answer AS your_answer, q.correct_answer,
                  gq.is_correct AS correct, gq.points
           FROM game_questions gq JOIN questions q ON q.id = gq.question_id
           WHERE gq.game_id = %s ORDER BY gq.position""",
        (game["id"],),
    )
    answers = [dict(r) for r in cur.fetchall()]

    week_rank = next(
        (rank for rank, r in enumerate(leaderboard_rows(cur, *week_bounds(cur)), start=1) if r["user_id"] == uid),
        None,
    )
    cur.execute("SELECT max(score) AS best FROM games WHERE user_id = %s AND status = 'finished'", (uid,))
    return {
        "game_id": game["id"],
        "difficulty": game["difficulty"],
        "score": game["score"],
        "max_score": game["total_questions"] * MAX_POINTS_PER_QUESTION,
        "correct_count": sum(1 for a in answers if a["correct"]),
        "total": game["total_questions"],
        "week_rank": week_rank,
        "is_personal_best": game["score"] >= cur.fetchone()["best"],
        "answers": answers,
    }


def user_stats(cur, uid):
    cur.execute(
        "SELECT count(*) AS games_played, coalesce(max(score), 0) AS best_score "
        "FROM games WHERE user_id = %s AND status = 'finished'",
        (uid,),
    )
    stats = dict(cur.fetchone())
    cur.execute(
        """SELECT count(*) FILTER (WHERE gq.is_correct) AS total_correct, count(*) AS total_answered
           FROM game_questions gq JOIN games g ON g.id = gq.game_id
           WHERE g.user_id = %s AND g.status = 'finished'""",
        (uid,),
    )
    stats.update(cur.fetchone())
    cur.execute(
        """SELECT g.id::text AS game_id, g.score, g.difficulty, g.finished_at,
                  (SELECT count(*) FROM game_questions gq
                   WHERE gq.game_id = g.id AND gq.is_correct) AS correct_count
           FROM games g WHERE g.user_id = %s AND g.status = 'finished'
           ORDER BY g.finished_at DESC LIMIT 10""",
        (uid,),
    )
    stats["recent"] = [
        {
            "game_id": r["game_id"],
            "difficulty": r["difficulty"],
            "score": r["score"],
            "correct_count": r["correct_count"],
            "finished_at": r["finished_at"].astimezone(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"),
        }
        for r in cur.fetchall()
    ]
    return stats
