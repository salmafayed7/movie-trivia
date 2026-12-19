# Backend Doc: Flask API for Meme Battle

**Audience:** the backend developer (or the AI agent working for them).
**Read this fully before writing code.** The frontend is finished and fixed. Your job is to build a Flask API that behaves *exactly* as described here, so the frontend works with no changes other than flipping one config flag.

---

## 1. Project context (shared by all roles)

**Meme Battle** is a university cloud-computing course project (AAST, Spring 25-26). Users register, log in, upload memes, vote between two memes shown side by side ("battles"), and see a weekly leaderboard with a "weekly winner". The hard problem we present in the demo video is **fair ranking and blocking repeat votes**.

**Hard constraints from the course (sandbox "AWS Learner Lab"):**
- Everything in **us-east-1**. Use at least 4 AWS services.
- IAM is read-only. You **cannot create roles**; use the pre-created **LabRole** and **LabInstanceProfile** (instances get AWS permissions from the instance profile, so never put AWS keys in code).
- EC2: max 9 concurrent t2/t3 instances. RDS: PostgreSQL, burstable, max 100 GB gp2, no Enhanced Monitoring.
- Not available / do not use: Cognito, DynamoDB, API Gateway, WebSockets. Auth is done in our own Flask app.

**Architecture (the whole team agreed on this):**

```
Browser -> CloudFront -+-> S3                (static website files and meme images, paths /, /memes/*)
                       +-> ALB -> EC2 (Flask, Auto Scaling group) -> RDS PostgreSQL   (paths /api/*)
                                       |-> S3 (uploaded images)
                                       |-> SNS (email notifications)
```

**Roles:** Frontend (done, in `project/frontend/`), **Backend (you)**, Database (RDS schema, see `02-database.md`), Infrastructure (ALB, Auto Scaling, CloudWatch, deployment scripts, see `03-infrastructure.md`).

**What the frontend is:** plain HTML/CSS/JS in `project/frontend/` (no build step, no framework). Pages: login/register, battle, upload, leaderboard, my memes. It currently runs on a built-in **fake backend** (`js/mock.js`) that implements this same contract, so **`js/mock.js` is the best executable reference for expected behaviour**. Read `js/mock.js` and `js/api.js` before you start.

---

## 2. How the frontend talks to you (the contract)

- Base path: **`/api`**. In production CloudFront routes `/api/*` to the load balancer on the **same domain as the website**, so the frontend uses relative paths and CORS is not needed in production.
- Request and response bodies are **JSON**, except the upload (multipart).
- **Auth:** JWT sent in the header `Authorization: Bearer <token>`.
- **Errors:** every error response must be JSON of the form `{"error": "Human readable message"}`. The frontend shows this `error` string directly to the user, so make messages short and friendly.
- **Protected** endpoints return **401** when the token is missing/invalid/expired. The frontend reacts by clearing the token and redirecting to the login page. Do not return 401 for anything else (for wrong login credentials on `/login`, 401 is correct and the frontend handles it separately).
- `/register`, `/login` and `/leaderboard` are **public** (no token needed). Everything else is protected.

### Endpoints

#### `POST /api/register`
Request: `{"username": "alice", "email": "a@b.com", "password": "secret1"}`

| Result | Status | Body |
|---|---|---|
| Created | **201** | `{"token": "<jwt>", "user": {"id": 5, "username": "alice"}}` |
| Invalid input | **400** | `{"error": "..."}` |
| Username (case-insensitive) or email already used | **409** | `{"error": "That username is already taken."}` |

Validation: username 3-30 chars, only `A-Za-z0-9_.-`; email must look like `x@y.z`; password at least 6 chars. Trim the username. Store the email lowercased. Hash the password (see section 4). Treat a unique-constraint violation as 409 (this handles two simultaneous registrations).

#### `POST /api/login`
Request: `{"username": "alice", "password": "secret1"}` (username match is case-insensitive).

- **200** `{"token": "<jwt>", "user": {"id": 5, "username": "alice"}}`
- **401** `{"error": "Wrong username or password."}`. Use the same message for unknown user and wrong password.

#### `GET /api/battle`  (protected)
Returns a pair of memes for the current user to vote on:

```json
{
  "battle_id": "6f1c0e0e-...-uuid",
  "a": {"id": 3,  "url": "/memes/abc.jpg", "caption": "Friday deploy"},
  "b": {"id": 11, "url": "/memes/def.jpg", "caption": "Two Buttons"}
}
```

Rules (this is the core "fair ranking" logic):
1. **Never include the user's own memes** in a pair.
2. **Never return a pair the user already voted on** (order-independent: pair {3,11} equals {11,3}).
3. The two memes are different.
4. **Favour memes with few votes** so new uploads get seen: pick each meme with weight `1 / (1 + vote_count)`.
5. Randomise which meme is `a` and which is `b`.
6. Create a row in the `battles` table (id = `battle_id`, user, meme_a, meme_b). The frontend sends `battle_id` back when voting, so the server, not the client, decides which pair was shown.
7. If no valid pair exists: **404** `{"error": "No more battles for you right now."}` (the frontend shows a friendly "you've voted on everything" screen).

`url` is what the browser loads in an `<img>`. See section 5 on URL format.

#### `POST /api/vote`  (protected)
Request: `{"battle_id": "<id from /battle>", "winner_id": 3}`

| Situation | Status | Body |
|---|---|---|
| Recorded | **200** | `{"ok": true}` |
| `battle_id` unknown, belongs to another user, or `winner_id` is not one of the battle's two memes | **400** | `{"error": "Invalid battle."}` |
| Winner meme was uploaded by the voter | **403** | `{"error": "You cannot vote for your own meme."}` |
| User already voted on this battle **or** on this pair of memes in any earlier battle | **409** | `{"error": "You already voted on this pair."}` |

Check order: 400 (validity) -> 403 (own meme) -> 409 (duplicate). The frontend reacts to 409 and 403 by showing the message and loading the next battle, so keep those status codes exact.

#### `GET /api/leaderboard?week=current`  (public)
```json
{
  "week_start": "2026-12-14",
  "week_end":   "2026-12-20",
  "memes": [
    {"id": 3, "url": "/memes/abc.jpg", "caption": "Friday deploy", "votes": 31, "rank": 1, "uploader": "memelord"}
  ]
}
```
- `week_start` / `week_end` are `YYYY-MM-DD` strings, **Monday to Sunday**, computed in **UTC**.
- `votes` = number of votes the meme **won during that week** (count rows in `votes` with `created_at` inside the week).
- Sort by votes descending, tie-break by meme `created_at` ascending, then `id`. `rank` = 1-based position in this list (the frontend prints `rank` as is). Limit to 50.
- Include only memes with at least 1 vote that week. If none, return `"memes": []` (the frontend shows "No votes yet this week"). The frontend treats `memes[0]` as the **weekly winner**.
- Only `week=current` is used by the frontend; ignore other values or return 400.

#### `POST /api/memes`  (protected, upload)
`multipart/form-data` with fields **`file`** (the image) and **`caption`** (text).

| Situation | Status | Body |
|---|---|---|
| Stored | **201** | `{"id": 12, "url": "/memes/9f2c....jpg", "caption": "My meme"}` |
| Missing file, or caption empty / longer than 140 chars (after trimming) | **400** | `{"error": "..."}` |
| File larger than **5 MB** | **413** | `{"error": "File is too large (max 5 MB)."}` |
| Not a JPG/PNG/GIF/WebP | **415** | `{"error": "Only JPG, PNG, GIF or WebP images are allowed."}` |

Important details:
- The frontend validates type and size first, but **you must validate again** on the server. Detect the type from the file's **magic bytes**, not the filename or the client's Content-Type header.
- Set `app.config["MAX_CONTENT_LENGTH"]` slightly above 5 MB (e.g. 6 MB) and add an error handler so that the resulting `RequestEntityTooLarge` returns the JSON 413 above (not Flask's default HTML page).
- Save under a **random filename** (`uuid4().hex + extension`), never the user's filename. Store it in S3 under the key `memes/<filename>` (see section 5), set the correct `ContentType` and `CacheControl: public, max-age=31536000, immutable` (names are unique so they can be cached forever).
- Insert a row in `memes` with `url = '/memes/<filename>'` (relative path), `uploader_id` = current user.

#### `GET /api/me/memes`  (protected)
Returns a **plain JSON array** (not wrapped in an object) of the current user's memes, newest first:
```json
[{"id": 12, "url": "/memes/9f2c....jpg", "caption": "My meme", "votes": 4}]
```
`votes` = total votes the meme has won, all time (use the denormalised `memes.vote_count` column).

#### Extra endpoints you must add (not used by the frontend)
- `GET /api/health` -> `200 {"status": "ok"}` without touching the database. The load balancer health check uses it.
- `GET /api/health/db` -> runs `SELECT 1`; `200` if fine, `503` otherwise (for manual checks only).

---

## 3. Database (owned by the Database role)

The schema is defined in `02-database.md` and its names are **fixed**. Summary so you can code against it:

- `users(id, username, email, password_hash, created_at)`: unique on `lower(username)` and on `email`.
- `memes(id, uploader_id -> users, caption, url, vote_count, created_at)`: `vote_count` is a denormalised counter you increment when a vote is recorded.
- `battles(id UUID, user_id -> users, meme_a_id -> memes, meme_b_id -> memes, created_at)`.
- `votes(id, battle_id UUID UNIQUE -> battles, voter_id -> users, winner_id -> memes, loser_id -> memes, pair_lo, pair_hi, created_at)` with `UNIQUE (voter_id, pair_lo, pair_hi)` where `pair_lo`/`pair_hi` are generated columns `LEAST/GREATEST(winner_id, loser_id)`.

**The two unique constraints on `votes` are how repeat votes are blocked**, and they are race-safe. Your code should attempt the INSERT and translate a unique violation (`psycopg2.errors.UniqueViolation`) into HTTP 409; do not rely on a "SELECT then INSERT" check alone.

Connection settings come from the environment (section 7). Use **psycopg2** with a small connection pool (see section 6).

### Vote transaction (do all in one transaction)
```sql
-- 1. load the battle
SELECT meme_a_id, meme_b_id FROM battles WHERE id = %(battle_id)s AND user_id = %(uid)s;   -- none -> 400
-- 2. winner must be meme_a_id or meme_b_id                                                  -- else 400
-- 3. own-meme check
SELECT uploader_id FROM memes WHERE id = %(winner)s;                                        -- = uid -> 403
-- 4. record the vote (unique violation -> rollback, 409)
INSERT INTO votes (battle_id, voter_id, winner_id, loser_id)
VALUES (%(battle_id)s, %(uid)s, %(winner)s, %(loser)s);
-- 5. bump the counter
UPDATE memes SET vote_count = vote_count + 1 WHERE id = %(winner)s;
```

### Pair selection for `/battle`
Weighted random pick with weight `1/(1+vote_count)` can be done in SQL with `ORDER BY random() ^ (1 + vote_count) DESC LIMIT 1` (higher vote_count -> smaller key -> picked less often).

Suggested algorithm (retry loop, robust and simple):
1. Pick meme **A**: among `memes WHERE uploader_id <> :uid`, weighted as above.
2. Pick meme **B**: among `memes WHERE uploader_id <> :uid AND id <> A`, **excluding** any meme M for which the user already has a vote on the pair {A, M}:
   ```sql
   AND NOT EXISTS (SELECT 1 FROM votes v
                   WHERE v.voter_id = :uid
                     AND v.pair_lo = LEAST(:a, m.id) AND v.pair_hi = GREATEST(:a, m.id))
   ```
3. If B is empty, retry with a different A (exclude failed A's), up to ~10 tries, then return 404.
4. Randomly swap A and B, insert the battle row, return it.

---

## 4. Authentication details

- Use **PyJWT** (HS256). Claims: `sub` = user id (as string), `iat`, `exp` (24 hours). The secret comes from the env var `JWT_SECRET`.
- **All EC2 instances must use the same `JWT_SECRET`.** Tokens are stateless on purpose: any server behind the load balancer can verify any token, so no shared session store or sticky sessions are needed. This is part of our "how it scales" story.
- A `@login_required` decorator reads `Authorization: Bearer <token>`, verifies it, and sets the current user id. On failure return 401 JSON.
- Hash passwords with `werkzeug.security.generate_password_hash` / `check_password_hash` (default scrypt/pbkdf2) or `bcrypt`. Never log or return password hashes.
- Note for the infrastructure role: hashing is deliberately CPU-heavy, so `POST /api/login` is a good endpoint to load test to trigger Auto Scaling.

---

## 5. Images, S3 and URL format

- Bucket name comes from env `S3_BUCKET`. Use `boto3.client("s3", region_name="us-east-1")` with **no credentials in code**: on EC2 the instance profile (LabInstanceProfile) supplies them.
- Key: `memes/<random-name>.<ext>`.
- The database stores **relative** URLs like `/memes/abc.jpg`. In production CloudFront serves `/memes/*` from the same bucket, so the browser loads `https://<cloudfront-domain>/memes/abc.jpg`.
- Seeded memes (from `project/seed/seed_memes.py`) use the same format and prefix, so seeded and uploaded memes behave identically.
- **Local development problem:** when you run Flask on `localhost:5000` and the frontend on `localhost:8080`, a relative `/memes/abc.jpg` would point at port 8080 and break. Solve it with an env var `PUBLIC_MEDIA_BASE`:
  - Production: empty string, so the API returns `/memes/abc.jpg` untouched.
  - Local: `http://localhost:5000`, so the API returns `http://localhost:5000/memes/abc.jpg`.
  - Always **apply the prefix when building API responses**; never store it in the database.
- For local development without AWS: if `S3_BUCKET` is unset, save uploads to a local folder `./uploads/` and add a route `GET /memes/<path:name>` that serves files from it (this route is only for local use; in production CloudFront never sends `/memes/*` to Flask).

---

## 6. Suggested structure and runtime

```
backend/
  app.py            # Flask app factory, error handlers, routes
  auth.py           # jwt helpers + login_required
  db.py             # psycopg2 pool, helper functions
  storage.py        # S3 / local file saving, magic-byte image check
  notify.py         # SNS publisher (best effort)
  requirements.txt  # flask, flask-cors, psycopg2-binary, PyJWT, boto3, gunicorn, werkzeug
  README.md         # how to run locally and deploy
```

- **Global JSON error handlers** for 400, 401, 403, 404, 405, 413, 415, 500 returning `{"error": ...}`. A stray HTML error page breaks the frontend's error display.
- `flask-cors`: enable for local development only (origin `http://localhost:8080`, allow headers `Authorization, Content-Type`, methods `GET, POST, OPTIONS`). In production same-origin makes CORS unnecessary, but leaving it enabled is harmless.
- Run in production with **gunicorn**: `gunicorn -w 2 -b 0.0.0.0:5000 app:app` under a systemd unit (the infrastructure role writes the unit; you provide the app).
- **Connection pool:** `psycopg2.pool.ThreadedConnectionPool(minconn=1, maxconn=5)` per worker process. Total connections = instances x workers x maxconn and must stay below the RDS `max_connections` (the database role will tell you the limit).
- The app must be **stateless**: no data kept in memory or on local disk between requests, because several EC2 instances run at once and instances can be replaced at any time.

---

## 7. Configuration (environment variables)

| Variable | Example | Meaning |
|---|---|---|
| `DATABASE_URL` | `postgresql://memeadmin:PASS@<rds-endpoint>:5432/memebattle` | RDS connection |
| `JWT_SECRET` | long random string | identical on every instance |
| `S3_BUCKET` | `meme-battle-site-123` | image storage; unset = local disk |
| `SNS_TOPIC_ARN` | `arn:aws:sns:us-east-1:...:meme-battle-events` | optional; unset = skip notifications |
| `PUBLIC_MEDIA_BASE` | `` (prod) / `http://localhost:5000` (dev) | prefix for image URLs in API responses |
| `AWS_REGION` | `us-east-1` | |

Never commit secrets. The infrastructure role injects these on EC2.

---

## 8. SNS notifications (best effort)

The course brief lists SNS for email notifications. Implement `notify(subject, message)` that publishes to `SNS_TOPIC_ARN` using boto3 and **never raises**: wrap in try/except and log, because a notification failure must not fail a request. Suggested events: a new meme was uploaded; a meme reached a vote milestone (e.g. 10 votes). Email recipients must confirm the subscription once (infrastructure role sets up the topic). If time allows, add a protected admin-only endpoint or a cron script that publishes the weekly winner.

---

## 9. Run it with the frontend (local integration test)

1. Start PostgreSQL (local or the RDS instance) and apply the schema from `02-database.md`.
2. Run Flask on port 5000 with the env vars above.
3. In `project/frontend/js/config.js` set `USE_MOCK: false` and `API_BASE: 'http://localhost:5000/api'`.
4. Serve the frontend: `cd project/frontend && python -m http.server 8080`, open `http://localhost:8080`.
5. Walk through: register -> battle -> vote -> leaderboard -> upload -> my memes.

---

## 10. Acceptance tests (all must pass)

Replace `$T` with a token from login.

```bash
# register + login
curl -s -XPOST localhost:5000/api/register -H 'Content-Type: application/json' -d '{"username":"alice","email":"a@b.co","password":"secret1"}'        # 201 token
curl -s -XPOST localhost:5000/api/register -H 'Content-Type: application/json' -d '{"username":"ALICE","email":"x@b.co","password":"secret1"}'        # 409
curl -s -XPOST localhost:5000/api/login -H 'Content-Type: application/json' -d '{"username":"alice","password":"bad"}'                              # 401

# protected without token
curl -si localhost:5000/api/battle | head -1                                                                                                        # 401 JSON

# battle + vote
curl -s localhost:5000/api/battle -H "Authorization: Bearer $T"                                                                                      # pair with battle_id
curl -s -XPOST localhost:5000/api/vote -H "Authorization: Bearer $T" -H 'Content-Type: application/json' -d '{"battle_id":"<id>","winner_id":<a.id>}' # 200
# repeat the SAME vote command                                                                                                                       # 409
# vote with a made-up battle_id                                                                                                                      # 400

# leaderboard is public
curl -s 'localhost:5000/api/leaderboard?week=current'                                                                                                # week_start (Monday), memes sorted

# upload
curl -s -XPOST localhost:5000/api/memes -H "Authorization: Bearer $T" -F file=@test.png -F caption='Hello'                                          # 201
curl -s -XPOST localhost:5000/api/memes -H "Authorization: Bearer $T" -F file=@notes.txt -F caption='x'                                             # 415
curl -s -XPOST localhost:5000/api/memes -H "Authorization: Bearer $T" -F file=@big.png -F caption='x'                                               # 413 (file > 5 MB)
curl -s localhost:5000/api/me/memes -H "Authorization: Bearer $T"                                                                                    # JSON array
```

Also verify:
- The battle endpoint **never** returns the user's own memes and never the same pair twice for a user.
- Two simultaneous identical votes (run two curls in parallel) result in one 200 and one 409.
- Every error response is JSON with an `error` field (including 404 for unknown routes and 405 for wrong methods).
- Restarting Flask does not log users out (JWT is stateless).

---

## 11. Handoffs and dependencies

| You need | From | When |
|---|---|---|
| Final SQL schema + RDS endpoint, DB name, user, password | Database role | before step 9 |
| S3 bucket name | Frontend/Infrastructure | for uploads |
| SNS topic ARN | Infrastructure | for notifications |
| Whoever deploys needs: the `backend/` folder, `requirements.txt`, env var list (section 7), gunicorn start command, `/api/health` | **you give to** Infrastructure | when the app runs locally |
| The Flask app must run on port **5000** | you | |

If you must change the contract (field names, status codes), tell the frontend owner first: the frontend only knows what is written in section 2.

## 12. Common mistakes to avoid

- Returning HTML error pages or non-JSON errors.
- Using sessions/cookies or in-memory state (breaks with multiple EC2 instances).
- Storing absolute image URLs in the database.
- Trusting the client-sent filename or MIME type for uploads.
- Checking for duplicate votes with SELECT only (race condition); rely on the unique constraints.
- Returning `{"memes": ...}` from `/me/memes` (it must be a bare array).
- Putting AWS access keys in code (use the instance profile).
