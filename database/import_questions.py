#!/usr/bin/env python3
"""Import movie questions from the Open Trivia Database into PostgreSQL (02-database.md §4).

Run once (safe to re-run: duplicates are skipped by external_hash):
    export DATABASE_URL='postgresql://trivia:<password>@<rds-endpoint>:5432/trivia'
    python3 import_questions.py

Questions: Open Trivia DB (https://opentdb.com), category "Entertainment: Film", CC BY-SA 4.0.
The running app never calls this API; only this script does.
"""
import hashlib
import os
import sys
import time
from urllib.parse import unquote

import psycopg2
import requests

BASE = os.environ.get("OPENTDB_BASE", "https://opentdb.com")   # override only for local tests
SLEEP = float(os.environ.get("OPENTDB_SLEEP", "6"))             # API allows 1 request / 5 s per IP
CATEGORY_NAME = "Entertainment: Film"
DIFFICULTIES = ("easy", "medium", "hard")
BATCH = 50                                                      # API maximum per request

INSERT_SQL = """
INSERT INTO questions (external_hash, category, difficulty, question, correct_answer, incorrect_answers)
VALUES (%s, %s, %s, %s, %s, %s)
ON CONFLICT (external_hash) DO NOTHING
"""


def die(msg):
    sys.exit(f"ERROR: {msg}")


def get_json(path, params=None):
    """GET from OpenTDB and return the JSON body (the API sends JSON even with HTTP 429)."""
    r = requests.get(f"{BASE}{path}", params=params, timeout=30)
    try:
        return r.json()
    except ValueError:
        r.raise_for_status()
        die(f"non-JSON response from {path}: HTTP {r.status_code}")


def find_category_id():
    cats = get_json("/api_category.php")["trivia_categories"]
    for c in cats:
        if c["name"] == CATEGORY_NAME:
            return c["id"]
    die(f'category "{CATEGORY_NAME}" not found in /api_category.php')


def get_token():
    data = get_json("/api_token.php", {"command": "request"})
    if data.get("response_code") != 0:
        die(f"could not get a session token: {data}")
    return data["token"]


def decode(item):
    """url3986-decode every text field. Returns None for anything that is not 1 correct + 3 wrong."""
    q = {
        "category": unquote(item["category"]),
        "difficulty": unquote(item["difficulty"]),
        "question": unquote(item["question"]).strip(),
        "correct": unquote(item["correct_answer"]).strip(),
        "incorrect": [unquote(a).strip() for a in item["incorrect_answers"]],
    }
    if len(q["incorrect"]) != 3 or q["correct"] in q["incorrect"] or not q["question"]:
        return None
    return q


def fetch_difficulty(cat_id, token, difficulty):
    """Yield batches of decoded questions until the API has nothing more for this difficulty."""
    amount = BATCH
    while True:
        time.sleep(SLEEP)
        data = get_json("/api.php", {
            "amount": amount, "category": cat_id, "difficulty": difficulty,
            "type": "multiple", "encode": "url3986", "token": token,
        })
        code = data.get("response_code")
        if code == 0:
            yield [q for q in map(decode, data["results"]) if q]
        elif code == 5:                         # rate limited: wait and retry the same request
            print("  rate limited, waiting 10 s")
            time.sleep(10)
        elif code in (1, 4) and amount > 1:      # fewer than `amount` left (with a token this is code 4)
            amount = max(1, amount // 2)
        elif code in (1, 4):                     # nothing left for this difficulty
            return
        else:                                    # 2 invalid parameter, 3 token not found, other
            die(f"OpenTDB response_code {code} for difficulty={difficulty}")


def main():
    dsn = os.environ.get("DATABASE_URL") or die("set DATABASE_URL")
    cat_id = find_category_id()
    print(f'Category "{CATEGORY_NAME}" = id {cat_id}')
    token = get_token()

    conn = psycopg2.connect(dsn)
    totals = {}
    try:
        for d in DIFFICULTIES:
            new = seen = 0
            for batch in fetch_difficulty(cat_id, token, d):
                with conn, conn.cursor() as cur:          # one transaction per batch
                    for q in batch:
                        h = hashlib.sha1(q["question"].encode("utf-8")).hexdigest()
                        cur.execute(INSERT_SQL, (h, q["category"], q["difficulty"], q["question"],
                                                 q["correct"], q["incorrect"]))
                        new += cur.rowcount
                seen += len(batch)
                print(f"  {d}: fetched {seen}, new {new}")
            totals[d] = (seen, new)

        with conn.cursor() as cur:
            cur.execute("SELECT difficulty, count(*) FROM questions GROUP BY 1 ORDER BY 1")
            in_db = dict(cur.fetchall())
    finally:
        conn.close()

    print("\ndifficulty  fetched  new  in_db")
    for d in DIFFICULTIES:
        seen, new = totals.get(d, (0, 0))
        print(f"{d:<10} {seen:>8} {new:>4} {in_db.get(d, 0):>6}")
    low = [d for d in DIFFICULTIES if in_db.get(d, 0) < 30]
    if low:
        print(f"WARNING: fewer than 30 questions for {', '.join(low)}")


if __name__ == "__main__":
    main()
