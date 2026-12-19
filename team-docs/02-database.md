# Database Doc: RDS PostgreSQL for Meme Battle

**Audience:** the database owner (or the AI agent working for them).
Your job: create the RDS PostgreSQL instance, the exact schema below, seed data, and the performance and safety rules. The backend developer codes against the names in this doc, so **do not rename tables or columns** without telling them.

---

## 1. Project context (shared by all roles)

**Meme Battle** is a university cloud-computing course project (AAST, Spring 25-26). Users register, log in, upload memes, vote between two memes shown side by side ("battles"), and see a weekly leaderboard with a "weekly winner". The hard problem we present in the demo video is **fair ranking and blocking repeat votes**, and **your unique constraints are the core of the solution**.

**Hard constraints from the course (AWS Learner Lab sandbox):**
- Everything in **us-east-1**; at least 4 AWS services overall.
- IAM is read-only (use pre-created LabRole / LabInstanceProfile). No Cognito, DynamoDB, API Gateway.
- **RDS: on-demand, burstable class (db.t3.*), PostgreSQL, max 100 GB gp2, Enhanced Monitoring is blocked.**

**Architecture:**
```
Browser -> CloudFront -+-> S3                (website files and meme images)
                       +-> ALB -> EC2 Auto Scaling group (Flask API) -> RDS PostgreSQL  <- YOU
```
**Roles:** Frontend (done, `project/frontend/`), Backend (`01-backend.md`), **Database (you)**, Infrastructure (`03-infrastructure.md`).

The single database is the **main scaling limit** of the system (stated in the team brief), so query efficiency and connection management are part of your deliverable.

---

## 2. Deliverables

1. A running **RDS PostgreSQL** instance reachable only from the backend EC2 instances.
2. `schema.sql`: the full schema in section 4 (idempotent where possible).
3. `seed.sql` / seeding run: the `memebot` user plus sample memes (section 6).
4. `queries.md` (or comments in `schema.sql`): the key queries in section 5, tested with `EXPLAIN`.
5. A short note to the backend developer: endpoint, DB name, user, `max_connections`, and the recommended pool size.
6. Optional: `test_data.sql` that generates fake users/memes/votes for load tests.
7. Your slides: ER diagram, the repeat-vote protection explanation, and the scaling limits.

---

## 3. Create the RDS instance

| Setting | Value |
|---|---|
| Region | us-east-1 |
| Engine | PostgreSQL 15 or 16 |
| Template | Free tier / Dev-Test (no Multi-AZ; the lab may not allow it) |
| Instance class | `db.t3.micro` to start, `db.t3.small` if load tests show memory/CPU limits |
| Storage | gp2, 20 GB (limit is 100 GB). Disable storage autoscaling unless needed |
| DB name | `memebattle` |
| Master user | `memeadmin` (password in a secret place, not in git) |
| Public access | **No** |
| VPC | the same VPC the EC2 instances use (default VPC is fine) |
| Security group | new `rds-sg`: inbound **TCP 5432 only from the EC2 backend security group** (reference the SG id, not an IP range) |
| Enhanced Monitoring | **Disabled** (blocked in the lab). Standard CloudWatch metrics are fine |
| Backups | minimum retention (1 day) or as the lab allows |

Notes:
- The lab does not let you create IAM roles, so do not enable features that need new roles (Enhanced Monitoring, some export/logging options).
- If the lab does not give you network access from your laptop to RDS (private), load the schema from an EC2 instance using SSM Session Manager (`psql` installed with `sudo dnf install -y postgresql15`), or from CloudShell only if it is in the same VPC (it normally is not).
- Give the backend developer a local Postgres option for development: `docker run -e POSTGRES_PASSWORD=pass -p 5432:5432 postgres:16` and apply `schema.sql` there.

After creation, find `SHOW max_connections;` and tell the backend developer. The rule: **instances x gunicorn workers x pool max must stay below max_connections** (leave about 10 spare for admin). Example: 4 instances x 2 workers x 5 connections = 40. If the lab can scale to more instances, lower the pool size or move to `db.t3.small`.

---

## 4. Schema (source of truth)

Time zone rule: store timestamps as `TIMESTAMPTZ`; the application computes weeks in **UTC** (Monday to Sunday).

```sql
-- schema.sql  (PostgreSQL 12+; gen_random_uuid() is built in from PG13)

CREATE TABLE IF NOT EXISTS users (
    id            SERIAL PRIMARY KEY,
    username      VARCHAR(30)  NOT NULL,
    email         VARCHAR(255) NOT NULL,
    password_hash TEXT         NOT NULL,
    created_at    TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT username_format CHECK (username ~ '^[A-Za-z0-9_.-]{3,30}$')
);
-- case-insensitive uniqueness ("Alice" and "alice" are the same user)
CREATE UNIQUE INDEX IF NOT EXISTS users_username_lower_uq ON users (lower(username));
CREATE UNIQUE INDEX IF NOT EXISTS users_email_lower_uq    ON users (lower(email));

CREATE TABLE IF NOT EXISTS memes (
    id          SERIAL PRIMARY KEY,
    uploader_id INTEGER      NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    caption     VARCHAR(140) NOT NULL,
    url         TEXT         NOT NULL,          -- RELATIVE path, e.g. '/memes/abc123.jpg'
    vote_count  INTEGER      NOT NULL DEFAULT 0, -- denormalised: total votes won (all time)
    created_at  TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT caption_not_blank CHECK (length(btrim(caption)) > 0),
    CONSTRAINT url_relative      CHECK (url LIKE '/memes/%')
);
CREATE INDEX IF NOT EXISTS memes_uploader_idx ON memes (uploader_id, created_at DESC);

-- A battle = one pair shown to one user. The server creates it; the client only sends its id back.
CREATE TABLE IF NOT EXISTS battles (
    id         UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id    INTEGER     NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    meme_a_id  INTEGER     NOT NULL REFERENCES memes(id) ON DELETE CASCADE,
    meme_b_id  INTEGER     NOT NULL REFERENCES memes(id) ON DELETE CASCADE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT battle_distinct CHECK (meme_a_id <> meme_b_id)
);
CREATE INDEX IF NOT EXISTS battles_user_idx ON battles (user_id, created_at DESC);

CREATE TABLE IF NOT EXISTS votes (
    id         BIGSERIAL PRIMARY KEY,
    battle_id  UUID        NOT NULL UNIQUE REFERENCES battles(id) ON DELETE CASCADE,   -- one vote per battle
    voter_id   INTEGER     NOT NULL REFERENCES users(id)  ON DELETE CASCADE,
    winner_id  INTEGER     NOT NULL REFERENCES memes(id)  ON DELETE CASCADE,
    loser_id   INTEGER     NOT NULL REFERENCES memes(id)  ON DELETE CASCADE,
    -- order-independent pair key: {3,11} and {11,3} are the same pair
    pair_lo    INTEGER GENERATED ALWAYS AS (LEAST(winner_id, loser_id))    STORED,
    pair_hi    INTEGER GENERATED ALWAYS AS (GREATEST(winner_id, loser_id)) STORED,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT vote_distinct CHECK (winner_id <> loser_id),
    CONSTRAINT one_vote_per_pair_per_user UNIQUE (voter_id, pair_lo, pair_hi)           -- the anti-repeat rule
);
CREATE INDEX IF NOT EXISTS votes_winner_time_idx ON votes (winner_id, created_at);
CREATE INDEX IF NOT EXISTS votes_time_idx        ON votes (created_at);
```

### Why this blocks repeat votes (explain this in the video)
- `UNIQUE (battle_id)`: the same battle cannot be voted twice (double-click, replayed request).
- `UNIQUE (voter_id, pair_lo, pair_hi)`: a user cannot vote on the same two memes again even through a *new* battle, in either order.
- Both are enforced by the database, so **two simultaneous requests cannot both succeed** (one gets a unique violation, which the backend turns into HTTP 409). No application-level race condition is possible.
- "No voting for your own meme" is enforced in the backend (403), and `GET /battle` never selects the user's own memes.

### Column notes for the backend developer
- `memes.url` is always relative and starts with `/memes/` (CloudFront serves that path from S3). The CHECK constraint protects this.
- `memes.vote_count` is incremented by the backend in the same transaction as the vote INSERT. It is used for weighted pair selection and for `/api/me/memes`.
- The weekly leaderboard is computed from `votes.created_at`, not from `vote_count`.

---

## 5. Key queries (give these to the backend developer, and test with EXPLAIN)

**Weekly leaderboard** (public endpoint; run on every leaderboard page view):
```sql
WITH w AS (SELECT date_trunc('week', now() AT TIME ZONE 'UTC') AT TIME ZONE 'UTC' AS start_ts)
SELECT m.id, m.url, m.caption, u.username AS uploader, COUNT(*) AS votes,
       ROW_NUMBER() OVER (ORDER BY COUNT(*) DESC, m.created_at ASC, m.id ASC) AS rank
FROM votes v
JOIN memes m ON m.id = v.winner_id
JOIN users u ON u.id = m.uploader_id, w
WHERE v.created_at >= w.start_ts AND v.created_at < w.start_ts + interval '7 days'
GROUP BY m.id, m.url, m.caption, u.username, m.created_at
ORDER BY votes DESC, m.created_at ASC, m.id ASC
LIMIT 50;
```
PostgreSQL's `date_trunc('week', ...)` starts the week on **Monday**, matching the API contract. The API returns `week_start` = that date and `week_end` = start + 6 days.

**A user's memes (`/api/me/memes`):**
```sql
SELECT id, url, caption, vote_count AS votes FROM memes WHERE uploader_id = :uid ORDER BY created_at DESC;
```

**Weighted random meme pick for battles** (weight 1/(1+vote_count)):
```sql
SELECT id FROM memes WHERE uploader_id <> :uid ORDER BY random() ^ (1 + vote_count) DESC LIMIT 1;   -- meme A
SELECT m.id FROM memes m
WHERE m.uploader_id <> :uid AND m.id <> :a
  AND NOT EXISTS (SELECT 1 FROM votes v
                  WHERE v.voter_id = :uid AND v.pair_lo = LEAST(:a, m.id) AND v.pair_hi = GREATEST(:a, m.id))
ORDER BY random() ^ (1 + m.vote_count) DESC LIMIT 1;                                               -- meme B
```
The `UNIQUE (voter_id, pair_lo, pair_hi)` constraint creates the index that makes the `NOT EXISTS` fast.

**Vote recording** (one transaction; the backend handles the unique violation as HTTP 409):
```sql
INSERT INTO votes (battle_id, voter_id, winner_id, loser_id) VALUES (:battle, :uid, :winner, :loser);
UPDATE memes SET vote_count = vote_count + 1 WHERE id = :winner;
```

**Housekeeping** (battles are created on every `GET /battle`, so unvoted ones accumulate):
```sql
DELETE FROM battles b WHERE b.created_at < now() - interval '2 days'
  AND NOT EXISTS (SELECT 1 FROM votes v WHERE v.battle_id = b.id);
```
Run it from a cron job on one instance, or manually before the demo.

Run `EXPLAIN (ANALYZE, BUFFERS)` on each query with a realistic data volume (see test data below) and keep the plans for your slide on scaling.

---

## 6. Seed data

The frontend looks empty without memes, so seed the database before the demo.

1. **Create a bot user that nobody can log in as.** Because `password_hash` can never match a real hash, the account is unusable for login:
   ```sql
   INSERT INTO users (username, email, password_hash)
   VALUES ('memebot', 'memebot@example.com', '!disabled')
   ON CONFLICT DO NOTHING;
   ```
2. **Sample memes:** `project/seed/seed_memes.py` (see `project/seed/README.md`) works in two steps. `fetch` downloads about 40 candidate memes (r/wholesomememes, r/ProgrammerHumor, r/memes, r/AdviceAnimals via the free meme-api.com, no key) and filters bad words in titles and in the text inside the image. A person then reviews them in `candidates/review.html` and saves `approved.json`. `publish` uploads ONLY the approved images to the S3 bucket under `memes/` and writes `seed_memes.sql` with rows `INSERT INTO memes (caption, url, uploader_id) ...`. Run `publish` with `--uploader-id <memebot id>` (check with `SELECT id FROM users WHERE username='memebot';`), then apply the generated SQL with `psql -f seed_memes.sql`. The script is run once; running it again creates duplicates. (The S3 bucket name comes from the Frontend/Infrastructure owner.)
3. **Test accounts for the demo and load test:** ask the backend developer to register two or three through the API (so password hashes are valid): e.g. `demo1`, `demo2`. Do not hand-craft password hashes in SQL.
4. **Optional `test_data.sql`** to test the leaderboard and performance: generate 50 users (`generate_series`), 200 memes owned by random users, and a few thousand random votes. Votes must respect the constraints (distinct pairs per voter), so generate pairs with a `CROSS JOIN` plus `LIMIT`/`ORDER BY random()` and `ON CONFLICT DO NOTHING`. Clearly separate test data from real data so it can be removed before the demo (e.g. usernames starting with `test_`).

---

## 7. Performance and scaling notes (also for the slides)

- **Reads dominate.** Leaderboard and battle selection are read-heavy. The leaderboard aggregates the `votes` table over one week; `votes_time_idx` keeps that a range scan. If it becomes slow, the backend can cache the leaderboard for 5-10 seconds per instance.
- **Writes are tiny** (one INSERT + one UPDATE per vote), done in a short transaction.
- **Connections** are the practical limit on a `db.t3.micro`. Keep pools small, and add a CloudWatch alarm on `DatabaseConnections`.
- **CPU credits:** burstable instances throttle when credits run out. Watch `CPUCreditBalance` during load tests and move to `db.t3.small` if it drains.
- **Hot row:** `UPDATE memes SET vote_count = vote_count + 1` locks that row briefly. For a very popular meme under heavy concurrent voting this serialises updates; it is acceptable for this project, and you can mention "move to counting from `votes` or a cache" as future work.
- **Never** run migrations that rewrite big tables during the demo.

---

## 8. Acceptance tests

Run these in `psql` against the new database.

```sql
-- 1. constraints exist
\d votes                                     -- shows both UNIQUE constraints and generated pair_lo/pair_hi
-- 2. case-insensitive usernames
INSERT INTO users (username,email,password_hash) VALUES ('Alice','a@x.co','h');
INSERT INTO users (username,email,password_hash) VALUES ('alice','b@x.co','h');   -- must FAIL (unique)
-- 3. repeat-vote protection (assume users 1,2; memes 1,2,3 owned by someone else)
INSERT INTO battles (id,user_id,meme_a_id,meme_b_id) VALUES ('11111111-1111-1111-1111-111111111111',1,1,2);
INSERT INTO votes (battle_id,voter_id,winner_id,loser_id) VALUES ('11111111-1111-1111-1111-111111111111',1,1,2);   -- OK
INSERT INTO votes (battle_id,voter_id,winner_id,loser_id) VALUES ('11111111-1111-1111-1111-111111111111',1,2,1);   -- FAIL: same battle
INSERT INTO battles (user_id,meme_a_id,meme_b_id) VALUES (1,2,1);
INSERT INTO votes (battle_id,voter_id,winner_id,loser_id)
  SELECT id,1,2,1 FROM battles WHERE user_id=1 AND meme_a_id=2 AND meme_b_id=1;                                     -- FAIL: same pair reversed
-- 4. relative URL rule
INSERT INTO memes (uploader_id,caption,url) VALUES (1,'x','https://evil.com/a.jpg');                                  -- must FAIL
-- 5. leaderboard query runs and returns Monday-based week
```
Then clean up the test rows.

Also check from the network side: connecting to RDS from your laptop must **fail** (not public), and from an EC2 instance in the backend security group must **succeed**.

---

## 9. Handoffs

| To | You provide |
|---|---|
| Backend | RDS endpoint, DB name `memebattle`, user/password (privately), `schema.sql` applied, `max_connections`, recommended pool size, the queries in section 5 |
| Infrastructure | RDS security group id; the EC2 SG must be added as allowed source; CloudWatch metrics to put on the dashboard (`CPUUtilization`, `DatabaseConnections`, `FreeableMemory`, `CPUCreditBalance`) |
| Frontend/everyone | the seeded content, ready before the demo |

| You need | From |
|---|---|
| EC2 backend security group id | Infrastructure |
| S3 bucket name for the seed script | Frontend / Infrastructure |
| Final list of API queries if the backend adds any | Backend |

## 10. Common mistakes to avoid

- Making RDS publicly accessible, or opening 5432 to `0.0.0.0/0`.
- Using a unique index only on `(voter_id, winner_id, loser_id)`: that does not block the reversed pair. Use the generated `pair_lo/pair_hi`.
- Storing absolute URLs or full CloudFront domains in `memes.url`.
- Forgetting the unique index on `lower(username)`: "Alice" and "alice" would become two users.
- Hand-writing password hashes for demo users instead of registering through the API.
- Running the seed script twice (duplicate memes).
