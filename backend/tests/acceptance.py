"""Acceptance checks from section 9 of 01-backend.md, against a running server.

    python tests/acceptance.py                 # BASE_URL defaults to http://localhost:5000

The server needs at least 10 questions loaded. It creates test users in the
database, so do not point it at the demo database just before the demo.

With DATABASE_URL set, the timeout check moves shown_at back in the database
(and checks scoring of correct answers); without it, the script waits 20 s.
"""
import json
import os
import sys
import time
import urllib.error
import urllib.request
import uuid
from concurrent.futures import ThreadPoolExecutor
from datetime import date

BASE = os.environ.get("BASE_URL", "http://localhost:5000").rstrip("/") + "/api"
DSN = os.environ.get("DATABASE_URL")
failures = []


def call(method, path, body=None, token=None):
    headers = {"Content-Type": "application/json"}
    if token:
        headers["Authorization"] = "Bearer " + token
    data = None if body is None else json.dumps(body).encode()
    req = urllib.request.Request(BASE + path, data=data, headers=headers, method=method)
    try:
        with urllib.request.urlopen(req, timeout=30) as resp:
            return resp.status, json.loads(resp.read())
    except urllib.error.HTTPError as e:
        return e.code, json.loads(e.read())  # a non-JSON error page fails loudly here


def check(name, ok, detail=""):
    print(("PASS " if ok else "FAIL ") + name + ("" if ok else "  -> %s" % (detail,)))
    if not ok:
        failures.append(name)


def expect(name, response, status):
    code, body = response
    ok = code == status and (status < 400 or isinstance(body.get("error"), str))
    check(name, ok, (code, body))
    return body


def db_row(sql, args):
    import psycopg2

    conn = psycopg2.connect(DSN)
    try:
        with conn, conn.cursor() as cur:
            cur.execute(sql, args)
            return cur.fetchone() if cur.description else None
    finally:
        conn.close()


def new_user(prefix):
    name = "%s_%s" % (prefix, uuid.uuid4().hex[:8])
    body = expect("register " + prefix, call("POST", "/register", {
        "username": name, "email": name + "@b.co", "password": "secret1"}), 201)
    return name, body["token"]


def main():
    name, token = new_user("alice")
    _, other = new_user("bob")

    expect("duplicate username, other case", call("POST", "/register", {
        "username": name.upper(), "email": "x" + name + "@b.co", "password": "secret1"}), 409)
    expect("duplicate email", call("POST", "/register", {
        "username": "z" + name[:20], "email": name.upper() + "@B.CO", "password": "secret1"}), 409)
    expect("invalid username", call("POST", "/register", {
        "username": "a b", "email": "q@b.co", "password": "secret1"}), 400)
    expect("short password", call("POST", "/register", {
        "username": "okname", "email": "q@b.co", "password": "123"}), 400)
    expect("NUL byte in username", call("POST", "/login", {"username": "a\x00b", "password": "secret1"}), 401)
    expect("login, other case", call("POST", "/login", {"username": name.upper(), "password": "secret1"}), 200)
    wrong = expect("wrong password", call("POST", "/login", {"username": name, "password": "bad"}), 401)
    unknown = expect("unknown user", call("POST", "/login", {"username": "nobody_x", "password": "bad"}), 401)
    check("same message for both", wrong == unknown, (wrong, unknown))

    expect("no token", call("GET", "/me/stats"), 401)
    expect("bad token", call("GET", "/me/stats", token="junk"), 401)
    expect("unknown route", call("GET", "/nope"), 404)
    expect("wrong method", call("GET", "/login"), 405)
    expect("body too large", call("POST", "/login", {"username": "a" * 20000, "password": "x"}), 413)
    stats = expect("new user stats", call("GET", "/me/stats", token=token), 200)
    check("new user stats are empty", stats == {
        "games_played": 0, "best_score": 0, "total_correct": 0, "total_answered": 0, "recent": []}, stats)

    expect("invalid difficulty", call("POST", "/games", {"difficulty": "extreme"}, token), 400)
    first = expect("start game", call("POST", "/games", {}, token), 201)["game_id"]
    started = expect("start second game", call("POST", "/games", {}, token), 201)
    gid = started["game_id"]
    check("game shape", started["total"] == 10 and started["time_limit"] == 15, started)
    expect("first game is now closed", call("GET", "/games/%s/question" % first, token=token), 409)

    q_url, a_url, r_url = ("/games/%s/%s" % (gid, x) for x in ("question", "answer", "result"))
    expect("result before finishing", call("GET", r_url, token=token), 409)
    q = expect("question 1", call("GET", q_url, token=token), 200)
    check("question fields", set(q) == {
        "position", "total", "difficulty", "category", "question", "options", "seconds_left"}, list(q))
    check("4 options, position 1", len(q["options"]) == 4 and q["position"] == 1, q)
    time.sleep(1.2)
    again = expect("question 1 again", call("GET", q_url, token=token), 200)
    check("refresh keeps question and order",
          (again["question"], again["options"]) == (q["question"], q["options"]), again)
    check("refresh does not reset timer", again["seconds_left"] < q["seconds_left"], again["seconds_left"])

    ans = {"position": 1, "answer": q["options"][0]}
    expect("other user cannot read", call("GET", q_url, token=other), 404)
    expect("other user cannot answer", call("POST", a_url, ans, other), 404)
    expect("unknown game", call("GET", "/games/%s/question" % uuid.uuid4(), token=token), 404)
    expect("malformed game id", call("GET", "/games/abc/question", token=token), 404)
    expect("not served yet", call("POST", a_url, {"position": 5, "answer": None}, token), 400)
    expect("not an option", call("POST", a_url, {"position": 1, "answer": "nope-not-an-option"}, token), 400)
    expect("position out of range", call("POST", a_url, {"position": 11, "answer": None}, token), 400)
    expect("position wrong type", call("POST", a_url, {"position": "1", "answer": None}, token), 400)
    expect("answer missing", call("POST", a_url, {"position": 1}, token), 400)

    with ThreadPoolExecutor(2) as pool:
        both = list(pool.map(lambda _: call("POST", a_url, ans, token), range(2)))
    check("parallel answers: one 200, one 409", sorted(c for c, _ in both) == [200, 409], both)
    total = next(b for c, b in both if c == 200)["score"]
    expect("repeat answer", call("POST", a_url, ans, token), 409)

    for position in range(2, 11):
        q = expect("question %d" % position, call("GET", q_url, token=token), 200)
        choice = q["options"][0]
        timeout = position == 2
        if DSN:
            correct_answer = db_row(
                "SELECT q.correct_answer FROM game_questions gq JOIN questions q ON q.id = gq.question_id "
                "WHERE gq.game_id = %s AND gq.position = %s", (gid, position))[0]
            choice = correct_answer
        if timeout:
            if DSN:
                db_row("UPDATE game_questions SET shown_at = shown_at - interval '20 seconds' "
                       "WHERE game_id = %s AND position = %s", (gid, position))
            else:
                time.sleep(20)
        res = expect("answer %d" % position,
                     call("POST", a_url, {"position": position, "answer": choice}, token), 200)
        total += res["points"]
        check("running score %d" % position, res["score"] == total, res)
        check("finished flag %d" % position, res["finished"] is (position == 10), res)
        if timeout:
            check("late answer times out", res["timed_out"] and res["points"] == 0, res)
        elif DSN:
            check("fast correct answer %d" % position, res["correct"] and 180 <= res["points"] <= 200, res)

    expect("question after finish", call("GET", q_url, token=token), 409)
    expect("answer after finish", call("POST", a_url, {"position": 10, "answer": None}, token), 409)
    res = expect("result", call("GET", r_url, token=token), 200)
    check("result totals", res["score"] == total and res["max_score"] == 2000 and res["total"] == 10
          and res["is_personal_best"] is True and len(res["answers"]) == 10, res)
    check("result difficulty", res.get("difficulty") == "mixed", res.get("difficulty"))
    check("timeout has no answer", res["answers"][1]["your_answer"] is None, res["answers"][1])
    check("correct_count", res["correct_count"] == sum(a["correct"] for a in res["answers"]), res)

    board = expect("leaderboard is public", call("GET", "/leaderboard?week=current"), 200)
    check("week is Monday to Sunday",
          date.fromisoformat(board["week_start"]).weekday() == 0
          and date.fromisoformat(board["week_end"]).weekday() == 6, board)
    mine = [p for p in board["players"] if p["username"] == name]
    if res["week_rank"] is None:
        check("outside top 50", not mine, mine)
    else:
        check("leaderboard matches result",
              mine == [{"rank": res["week_rank"], "username": name, "score": int(total * 1.5 + 0.5), "games_played": 1}], mine)  # mixed game: x1.5

    stats = expect("stats", call("GET", "/me/stats", token=token), 200)
    check("stats totals", stats["games_played"] == 1 and stats["best_score"] == total
          and stats["total_answered"] == 10 and stats["recent"][0]["game_id"] == gid
          and stats["recent"][0]["finished_at"].endswith("Z"), stats)

    check("recent difficulty", stats["recent"][0].get("difficulty") == "mixed", stats["recent"][0])

    print("\n%d failure(s)" % len(failures))
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
