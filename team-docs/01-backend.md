# Backend Doc: Flask API for Movie Trivia Battle

**Audience:** the backend developer (or the AI agent working for them).
**Read this fully before writing code.** Build a Flask API that behaves *exactly* as described here, so the frontend works with no changes other than flipping one config flag.

---

## 1. Project context (shared by all roles)

**Movie Trivia Battle** is a university cloud-computing course project (AAST, Spring 25-26). Users register, log in, and play a **game** of 10 movie trivia questions against a timer. Faster correct answers score more. A weekly leaderboard ranks players by their best game that week. The hard problem we present in the demo video is **fair scoring and cheat prevention** (server-side timing, no answers sent early, no double answers, race-safe).

**Questions are NOT written by us.** They come from the free **Open Trivia Database** (https://opentdb.com), category *Entertainment: Film*. The Database role imports them once into RDS (see `02-database.md`). The running app never calls the external API, so a demo can't fail because of it.
Licence: CC BY-SA 4.0, so the frontend shows an attribution line.

**Hard constraints from the course (sandbox "AWS Learner Lab"):**
- Everything in **us-east-1**. Use at least 4 AWS services (we use 7).
- IAM is read-only. You **cannot create roles**; use the pre-created **LabRole** and **LabInstanceProfile**. Instances get AWS permissions from the instance profile, so never put AWS keys in code.
- EC2: max 9 concurrent t2/t3 instances. RDS: PostgreSQL, burstable, max 100 GB gp2, no Enhanced Monitoring.
- Not available / do not use: Cognito, DynamoDB, API Gateway, WebSockets. Auth is done in our own Flask app.

**Architecture (agreed by the whole team):**

```
Browser -> CloudFront -+-> S3                 (static website files, path /)
                       +-> ALB -> EC2 (Flask + gunicorn, Auto Scaling group) -> RDS PostgreSQL   (paths /api/*)
                                        |-> SNS (email notifications)
```

**Roles:** Backend (you, `01-backend.md`), Database (`02-database.md`), Infrastructure (`03-infrastructure.md`), Frontend (`04-frontend.md`).

**Game rules (so you understand the data):**
- A game = 10 questions, 15 seconds each, one at a time.
- Correct answer = 100 points + speed bonus up to 100 (faster = more). Wrong or timed out = 0. Max score per game = 2000.
- Weekly leaderboard (Monday to Sunday, UTC) = each player's **best single game** that week, **weighted by difficulty**: easy x1, medium x1.5, hard x2, mixed x1.5 (rounded). A game's own score stays out of 2000; leaderboard scores go up to 4000.

---

## 2. How the frontend talks to you (the contract)

- Base path: **`/api`**. In production CloudFront routes `/api/*` to the load balancer on the **same domain** as the website, so the frontend uses relative paths and CORS is not needed in production.
- Bodies are **JSON**.
- **Auth:** JWT in the header `Authorization: Bearer <token>`.
- **Errors:** every error is JSON `{"error": "Human readable message"}`. The frontend shows this string to the user, so keep messages short and friendly.
- **Protected** endpoints return **401** when the token is missing/invalid/expired (the frontend then clears the token and redirects to login). Do not return 401 for anything else, except wrong credentials on `/login`.
- `/register`, `/login`, `/leaderboard` and `/health*` are **public**. Everything else is protected.

### `POST /api/register`
Request: `{"username": "alice", "email": "a@b.com", "password": "secret1"}`

| Result | Status | Body |
|---|---|---|
| Created | **201** | `{"token": "<jwt>", "user": {"id": 5, "username": "alice"}}` |
| Invalid input | **400** | `{"error": "..."}` |
| Username (case-insensitive) or email already used | **409** | `{"error": "That username is already taken."}` |

Validation: username 3-30 chars, only `A-Za-z0-9_.-`; email looks like `x@y.z`; password at least 6 chars. Trim the username. Store the email lowercased. Treat a unique-constraint violation as 409 (handles two simultaneous registrations).

### `POST /api/login`
Request: `{"username": "alice", "password": "secret1"}` (username match is case-insensitive).
- **200** `{"token": "<jwt>", "user": {"id": 5, "username": "alice"}}`
- **401** `{"error": "Wrong username or password."}`. Same message for unknown user and wrong password.

### `POST /api/games`  (protected): start a game
Request: `{"difficulty": "mixed"}`. Optional; allowed values `mixed` (default), `easy`, `medium`, `hard`.

- **201** `{"game_id": "6f1c0e0e-...-uuid", "total": 10, "time_limit": 15}`
- **400** `{"error": "Invalid difficulty."}`
- **503** `{"error": "Not enough questions yet."}` if fewer than 10 questions match.

Rules:
1. Any earlier game of this user still `active` is set to `abandoned` first.
2. Pick 10 distinct questions, **preferring ones this user has never seen** (see SQL in section 3), randomly ordered.
3. Insert the `games` row and 10 `game_questions` rows (positions 1-10) in one transaction.

### `GET /api/games/<game_id>/question`  (protected): current question
```json
{
  "position": 1,
  "total": 10,
  "difficulty": "easy",
  "category": "Entertainment: Film",
  "question": "Which film won the Academy Award for Best Picture in 1998?",
  "options": ["Titanic", "Good Will Hunting", "L.A. Confidential", "The Full Monty"],
  "seconds_left": 15
}
```
- Returns the **lowest-position unanswered** question.
- The **first time** a question is served, set `shown_at = now()` (server clock). Later calls (page refresh) must **not** reset it. `seconds_left = max(0, 15 - elapsed)`, rounded down to an integer. If it is 0 the frontend will send a `null` answer.
- `options` = the correct answer plus the 3 wrong ones, in a **stable shuffled order**: sort by `md5(game_id || position || option_text)` so a refresh shows the same order. **Never** include the correct answer separately or any hint about it.
- **404** `{"error": "Game not found."}`: unknown id, or not this user's game.
- **409** `{"error": "This game is already finished."}`

### `POST /api/games/<game_id>/answer`  (protected)
Request: `{"position": 1, "answer": "Titanic"}`. `answer` may be `null` (time ran out or player skipped).

**200:**
```json
{"correct": true, "timed_out": false, "correct_answer": "Titanic", "points": 187, "score": 187, "finished": false}
```
- `score` is the running total. `finished` is true after position 10 is answered.

| Situation | Status | Body |
|---|---|---|
| Game unknown or not the user's | **404** | `{"error": "Game not found."}` |
| `position` not 1-10, or that question was never served yet, or `answer` is not one of its options | **400** | `{"error": "Invalid answer."}` |
| Question already answered, or game already finished | **409** | `{"error": "You already answered this question."}` |

Check order: 404 -> 400 -> 409. (For the "not one of its options" check you need the options; compute them as in `/question`.)

**Scoring (server only, never trust the client):**
```
elapsed = now() - shown_at                      # seconds, measured by the database clock
if answer is null or elapsed > 16.5:            # 15 s + 1.5 s grace for network delay
    correct = false, timed_out = true, points = 0
else:
    correct = (answer == correct_answer)
    points  = 100 + round(100 * max(0, 1 - elapsed/15)) if correct else 0
```
Always reveal `correct_answer` in the response (the question is over at that point).

### `GET /api/games/<game_id>/result`  (protected)
```json
{
  "game_id": "6f1c...",
  "difficulty": "mixed",
  "score": 1450,
  "max_score": 2000,
  "correct_count": 8,
  "total": 10,
  "week_rank": 3,
  "is_personal_best": true,
  "answers": [
    {"position": 1, "question": "...", "your_answer": "Titanic", "correct_answer": "Titanic", "correct": true, "points": 187}
  ]
}
```
- `week_rank`: this game's player position in the current-week leaderboard (int), or `null` if not in the top 50.
- `is_personal_best`: true if this score is the highest of all this user's finished games.
- `your_answer` is `null` for timeouts.
- **404** unknown/not yours; **409** `{"error": "This game is not finished yet."}`.

### `GET /api/leaderboard?week=current`  (public)
```json
{
  "week_start": "2026-12-14",
  "week_end":   "2026-12-20",
  "players": [
    {"rank": 1, "username": "farida", "score": 1740, "games_played": 4}
  ]
}
```
- `week_start`/`week_end` are `YYYY-MM-DD`, **Monday to Sunday**, computed in **UTC**.
- One row per user: their **best finished game** finished inside the week. `games_played` = their finished games that week.
- Sort by `score` desc, then earlier `finished_at`, then `user_id`. `rank` = 1-based position. Limit 50. Empty week: `"players": []`.
- `score` here is the **weighted** score (see the game rules), and "best game" means best weighted score. `week_rank` and the new-leader and weekly-winner messages use it too. `is_personal_best` and `/me/stats` use raw scores.
- The frontend treats `players[0]` as the **weekly winner**. Only `week=current` is used; ignore other values.

### `GET /api/me/stats`  (protected)
```json
{
  "games_played": 12, "best_score": 1740, "total_correct": 71, "total_answered": 120,
  "recent": [{"game_id": "6f1c...", "difficulty": "mixed", "score": 1450, "correct_count": 8, "finished_at": "2026-12-19T10:21:05Z"}]
}
```
Finished games only; `recent` = last 10, newest first, ISO 8601 UTC. New user: zeros and `[]`.

### Extra endpoints (not used by the frontend)
- `GET /api/health` -> `200 {"status": "ok"}` without touching the database. The load balancer health check uses it.
- `GET /api/health/db` -> runs `SELECT 1`; `200` if fine, `503` otherwise.

---

## 3. Database (owned by the Database role)

The schema is in `02-database.md`. Names are **fixed**. Summary:

- `users(id, username, email, password_hash, created_at)`
- `questions(id, external_hash, category, difficulty, question, correct_answer, incorrect_answers text[], created_at)`
- `games(id uuid, user_id, difficulty, status 'active'|'finished'|'abandoned', score, total_questions, started_at, finished_at)`
- `game_questions(game_id, position, question_id, shown_at, answered_at, chosen_answer, is_correct, points)`, primary key `(game_id, position)`

Use **psycopg2** with a small pool. Connection settings come from the environment (section 7).

### Pick questions (start of a game)
```sql
SELECT q.id
FROM questions q
WHERE (%(diff)s = 'mixed' OR q.difficulty = %(diff)s)
ORDER BY EXISTS (SELECT 1 FROM game_questions gq JOIN games g ON g.id = gq.game_id
                 WHERE g.user_id = %(uid)s AND gq.question_id = q.id),   -- unseen (false) first
         random()
LIMIT 10;
```

### Answer transaction (do all in ONE transaction, this is the core of fairness)
```sql
BEGIN;
-- lock the row so two simultaneous answers cannot both succeed
SELECT gq.question_id, gq.shown_at, gq.answered_at,
       EXTRACT(EPOCH FROM (now() - gq.shown_at)) AS elapsed,
       q.correct_answer, q.incorrect_answers, g.status
FROM game_questions gq
JOIN games g     ON g.id = gq.game_id
JOIN questions q ON q.id = gq.question_id
WHERE gq.game_id = %(gid)s AND g.user_id = %(uid)s AND gq.position = %(pos)s
FOR UPDATE OF gq;                                   -- no row -> 404/400

-- checks in Python (shown_at NULL -> 400, answered_at not NULL or status finished -> 409, option check -> 400)

UPDATE game_questions
SET answered_at = now(), chosen_answer = %(answer)s, is_correct = %(correct)s, points = %(points)s
WHERE game_id = %(gid)s AND position = %(pos)s AND answered_at IS NULL;   -- rowcount 0 -> rollback, 409

UPDATE games SET score = score + %(points)s WHERE id = %(gid)s RETURNING score;

-- only after position = total_questions:
UPDATE games SET status = 'finished', finished_at = now() WHERE id = %(gid)s;
COMMIT;
```
Use the conditional `UPDATE ... WHERE answered_at IS NULL` **and** `FOR UPDATE`; do not rely on a SELECT-then-UPDATE check alone.

---

## 4. Authentication details

- **PyJWT** (HS256). Claims: `sub` = user id (string), `iat`, `exp` (24 hours). Secret from env `JWT_SECRET`.
- **All EC2 instances use the same `JWT_SECRET`.** Tokens are stateless: any server behind the load balancer can verify any token, so no shared session store or sticky sessions. This is part of our "how it scales" story.
- A `@login_required` decorator reads `Authorization: Bearer <token>`, verifies it, sets the current user id. On failure return 401 JSON.
- Hash passwords with `werkzeug.security.generate_password_hash` / `check_password_hash`. Never log or return hashes.
- Hashing is deliberately CPU-heavy, so `POST /api/login` is a good endpoint for the Infrastructure role's load test to trigger Auto Scaling.

---

## 5. Suggested structure and runtime

```
backend/
  app.py            # Flask app factory, error handlers, routes
  auth.py           # jwt helpers + login_required
  db.py             # psycopg2 pool, helper functions
  game.py           # question picking, scoring, answer transaction
  notify.py         # SNS publisher (best effort)
  requirements.txt  # flask, flask-cors, psycopg2-binary, PyJWT, boto3, gunicorn, werkzeug
  README.md         # how to run locally and deploy
  tests/            # acceptance script (section 9)
```

- **Global JSON error handlers** for 400, 401, 403, 404, 405, 409, 413, 415, 500, 503 returning `{"error": ...}`. A stray HTML error page breaks the frontend's error display.
- `flask-cors`: enable for local development only (origin `http://localhost:8080`, headers `Authorization, Content-Type`, methods `GET, POST, OPTIONS`).
- Production: **gunicorn** `gunicorn -w 2 -b 0.0.0.0:5000 app:app` under a systemd unit (the Infrastructure role writes the unit; you provide the app).
- **Connection pool:** `psycopg2.pool.ThreadedConnectionPool(minconn=1, maxconn=5)` per worker. Total connections = instances x workers x maxconn and must stay below the RDS `max_connections` (the Database role will tell you the limit).
- The app must be **stateless**: no data in memory or on local disk between requests, because several EC2 instances run at once and can be replaced at any time. Use the database clock (`now()`) for all timing, never Python's clock, so every instance agrees.

---

## 6. Configuration (environment variables)

| Variable | Example | Meaning |
|---|---|---|
| `DATABASE_URL` | `postgresql://trivia:PASS@<rds-endpoint>:5432/trivia` | RDS connection |
| `JWT_SECRET` | long random string | identical on every instance |
| `SNS_TOPIC_ARN` | `arn:aws:sns:us-east-1:...:trivia-events` | optional; unset = skip notifications |
| `AWS_REGION` | `us-east-1` | |

Never commit secrets. The Infrastructure role injects these on EC2. No AWS keys: boto3 uses the instance profile.

---

## 7. SNS notifications (best effort)

Implement `notify(subject, message)` that publishes to `SNS_TOPIC_ARN` with boto3 and **never raises** (try/except + log): a notification failure must not fail a request.

Important: an SNS topic emails **everyone subscribed to it** (our team and instructor), not individual players. So events are "broadcast" style:
- A new player registered (`"New player: alice"`).
- A player takes **rank 1** of the week (`"New weekly leader: alice with 1740"`), published when a finished game's score beats the current week's best.
- Script `weekly_winner.py` (run manually in the demo) publishes the weekly winner.

Each email recipient must confirm the subscription once (Infrastructure sets up the topic).

---

## 8. Run it locally with the frontend

1. Start PostgreSQL locally (Docker: `docker run -e POSTGRES_PASSWORD=pw -p 5432:5432 postgres:16`) and apply `schema.sql` from the Database role.
2. Load questions (Database role's `import_questions.py` or `seed/questions.sql`).
3. Run Flask on port **5000** with the env vars above (`SNS_TOPIC_ARN` unset).
4. In `frontend/js/config.js` set `USE_MOCK: false` and `API_BASE: 'http://localhost:5000/api'`.
5. Serve the frontend: `cd frontend && python -m http.server 8080`, open `http://localhost:8080`.
6. Play through: register -> start game -> 10 questions -> result -> leaderboard -> profile.

---

## 9. Acceptance tests (all must pass)

```bash
# register + login
curl -s -XPOST localhost:5000/api/register -H 'Content-Type: application/json' -d '{"username":"alice","email":"a@b.co","password":"secret1"}'   # 201 token
curl -s -XPOST localhost:5000/api/register -H 'Content-Type: application/json' -d '{"username":"ALICE","email":"x@b.co","password":"secret1"}'   # 409
curl -s -XPOST localhost:5000/api/login -H 'Content-Type: application/json' -d '{"username":"alice","password":"bad"}'                           # 401

# protected without token
curl -si localhost:5000/api/me/stats | head -1                                                                                                   # 401 JSON

# game flow (T = token)
curl -s -XPOST localhost:5000/api/games -H "Authorization: Bearer $T" -H 'Content-Type: application/json' -d '{}'                                # 201 game_id
curl -s localhost:5000/api/games/$G/question -H "Authorization: Bearer $T"                                                                       # position 1, 4 options, no answer
curl -s -XPOST localhost:5000/api/games/$G/answer -H "Authorization: Bearer $T" -H 'Content-Type: application/json' -d '{"position":1,"answer":"<an option>"}'   # 200
# repeat the SAME answer command                                                                                                                  # 409
# answer position 5 before serving it                                                                                                             # 400
# answer text that is not an option                                                                                                               # 400
# unknown game id                                                                                                                                  # 404
curl -s localhost:5000/api/leaderboard?week=current                                                                                              # public, week_start is a Monday
```

Also verify:
- Calling `/question` twice returns the **same** question, same option order, and `seconds_left` keeps decreasing (refresh does not reset the timer).
- Waiting 20 s and then answering gives `timed_out: true`, `points: 0`.
- Two simultaneous identical answers (two curls in parallel) give one 200 and one 409.
- A response from `/question` never contains the correct answer outside `options`.
- Another user cannot read or answer your game (404).
- A finished game: `/question` gives 409, `/result` gives 200.
- Every error response is JSON with an `error` field (including unknown routes 404 and wrong methods 405).
- Restarting Flask does not log users out.

---

## 10. Handoffs and dependencies

| You need | From | When |
|---|---|---|
| `schema.sql`, RDS endpoint, DB name, user, password, `max_connections` | Database role | before step 8 |
| SNS topic ARN | Infrastructure | for notifications |
| You give: the `backend/` folder, `requirements.txt`, env var list (section 6), gunicorn start command, `/api/health` | **you give to** Infrastructure | when the app runs locally |

The Flask app must run on port **5000**. If you must change the contract (field names, status codes), tell the Frontend owner first.

## 11. Common mistakes to avoid

- Returning HTML error pages or non-JSON errors.
- Sending the correct answer to the browser before the player answers.
- Using the client's clock or a client-sent time for scoring.
- Resetting `shown_at` when the page is refreshed.
- Using sessions/cookies or in-memory state (breaks with multiple EC2 instances).
- Checking "already answered" with SELECT only (race condition).
- Putting AWS access keys in code.
- Calling the OpenTDB API from the running app (import only).
