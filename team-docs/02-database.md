# Database Doc: RDS PostgreSQL for Movie Trivia Battle

**Audience:** the database developer (or the AI agent working for them).
**Read this fully before starting.** Your job: design and create the schema on RDS, **import the movie questions from the Open Trivia Database API**, and give the Backend role everything it needs to connect.

---

## 1. Project context (shared by all roles)

**Movie Trivia Battle** is a university cloud-computing course project (AAST, Spring 25-26). Users register, log in, and play a **game** of 10 movie trivia questions against a timer. Faster correct answers score more. A weekly leaderboard ranks players by their best game that week. The hard problem in our demo video is **fair scoring and cheat prevention**.

**Questions are NOT written by us.** They come from the free **Open Trivia Database** (https://opentdb.com), category *Entertainment: Film*. You import them once into RDS. The running app never calls the external API, so a demo can't fail because of it. Licence CC BY-SA 4.0 (the frontend shows the attribution).

**Course constraints (AWS Learner Lab):** everything in **us-east-1**; at least 4 AWS services (we use 7); IAM is read-only (use pre-created **LabRole** / **LabInstanceProfile**); RDS must be PostgreSQL, burstable, max 100 GB gp2, **no Enhanced Monitoring**; EC2 max 9 t2/t3 instances.

**Architecture:**
```
Browser -> CloudFront -+-> S3                 (static website, /)
                       +-> ALB -> EC2 (Flask, Auto Scaling) -> RDS PostgreSQL   (/api/*)
                                        |-> SNS (email notifications)
```
**Roles:** Backend (`01-backend.md`), Database (you, `02-database.md`), Infrastructure (`03-infrastructure.md`), Frontend (`04-frontend.md`).

**Game rules:** 10 questions per game, 15 s each. Correct = 100 + speed bonus up to 100, wrong/timeout = 0 (max 2000). Weekly leaderboard (Monday-Sunday, UTC) = each player's **best single game**.

---

> **Changed:** the game now uses our own questions about the team's movie picks, not the Open Trivia DB import.
> Load them with `database/use_movie_picks.sql` (see `database/RUNBOOK.md`). Section 4 below is no longer used. The schema is unchanged.

---

## 2. RDS instance

| Setting | Value |
|---|---|
| Engine | PostgreSQL 16 (any 14+; needs `gen_random_uuid()` built in) |
| Template | Dev/Test (not production, not Multi-AZ) |
| Class | `db.t3.micro` (or `db.t4g.micro` if allowed) |
| Storage | 20 GB gp2, autoscaling off |
| DB name / user | `trivia` / `trivia` (choose a strong password) |
| Public access | **No** |
| Monitoring | **Enhanced Monitoring off** (blocked in the lab). Standard CloudWatch metrics only |
| VPC | default VPC. Security group `rds-sg`: inbound **5432 only from the EC2 security group** |
| Backups | 1 day retention is enough |

**Agree with Infrastructure** on the security group names before creating the instance (see `03-infrastructure.md`).
After it is available, run `SHOW max_connections;` and **tell the Backend role the number** (they size their connection pools from it; rule: instances x workers x 5 must stay below it).

---

## 3. Schema (names are FIXED, the Backend codes against them)

Save as `database/schema.sql`:

```sql
CREATE TABLE users (
  id            SERIAL PRIMARY KEY,
  username      VARCHAR(30)  NOT NULL,
  email         VARCHAR(254) NOT NULL,
  password_hash TEXT         NOT NULL,
  created_at    TIMESTAMPTZ  NOT NULL DEFAULT now()
);
CREATE UNIQUE INDEX users_username_lower_key ON users (lower(username));
CREATE UNIQUE INDEX users_email_key          ON users (email);

CREATE TABLE questions (
  id                SERIAL PRIMARY KEY,
  external_hash     CHAR(40)  NOT NULL UNIQUE,        -- sha1 of the question text, prevents duplicates on re-import
  category          TEXT      NOT NULL,                -- e.g. 'Entertainment: Film'
  difficulty        TEXT      NOT NULL CHECK (difficulty IN ('easy','medium','hard')),
  question          TEXT      NOT NULL,
  correct_answer    TEXT      NOT NULL,
  incorrect_answers TEXT[]    NOT NULL CHECK (array_length(incorrect_answers, 1) = 3),   -- multiple choice only
  created_at        TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX questions_difficulty_idx ON questions (difficulty);

CREATE TABLE games (
  id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id         INT  NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  difficulty      TEXT NOT NULL DEFAULT 'mixed' CHECK (difficulty IN ('mixed','easy','medium','hard')),
  status          TEXT NOT NULL DEFAULT 'active' CHECK (status IN ('active','finished','abandoned')),
  score           INT  NOT NULL DEFAULT 0,
  total_questions INT  NOT NULL DEFAULT 10,
  started_at      TIMESTAMPTZ NOT NULL DEFAULT now(),
  finished_at     TIMESTAMPTZ
);
CREATE INDEX games_user_status_idx ON games (user_id, status);
CREATE INDEX games_finished_idx    ON games (finished_at) WHERE status = 'finished';

CREATE TABLE game_questions (
  game_id       UUID     NOT NULL REFERENCES games(id) ON DELETE CASCADE,
  position      SMALLINT NOT NULL CHECK (position BETWEEN 1 AND 10),
  question_id   INT      NOT NULL REFERENCES questions(id),
  shown_at      TIMESTAMPTZ,          -- set once, by the server, when the question is first served
  answered_at   TIMESTAMPTZ,          -- NULL until answered (the race-safe guard)
  chosen_answer TEXT,                 -- NULL for timeouts
  is_correct    BOOLEAN,
  points        INT,
  PRIMARY KEY (game_id, position),
  UNIQUE (game_id, question_id)       -- the same question cannot appear twice in one game
);
CREATE INDEX game_questions_question_idx ON game_questions (question_id);
```

**Why this design is fair (put this in the demo):**
- `shown_at` and `answered_at` are both written by the database clock (`now()`), so the player's own device clock never matters.
- The correct answer lives only in `questions` and is never sent before the answer is recorded.
- The Backend updates `game_questions` with `WHERE answered_at IS NULL` inside a row lock (`FOR UPDATE`), so two simultaneous answers cannot both count.
- `UNIQUE (game_id, question_id)` and `PRIMARY KEY (game_id, position)` stop duplicated questions in a game.
- The leaderboard counts only the **best** game per player per week, so playing 100 games gives no advantage.

---

## 4. Import the questions from the Open Trivia Database

**API facts** (verified from https://opentdb.com/api_config.php):
- No API key. Max **50 questions per request**. **One request per 5 seconds per IP.**
- Parameters: `amount`, `category`, `difficulty` (`easy|medium|hard`), `type` (`multiple`), `encode` (`url3986` recommended), `token`.
- Category ids: get the list from `https://opentdb.com/api_category.php` and take the id whose name is **`Entertainment: Film`** (do not hard-code it).
- Session token (avoids duplicates between requests; expires after 6 h idle): `https://opentdb.com/api_token.php?command=request`; reset with `...?command=reset&token=<token>`.
- `response_code`: `0` ok, `1` no results, `2` invalid parameter, `3` token not found, `4` token empty (all questions already returned), `5` rate limit.
- Licence: CC BY-SA 4.0.

**Write `database/import_questions.py`** (Python 3, `requests`, `psycopg2`):
1. Read `DATABASE_URL` from the environment.
2. Fetch the category list, find `Entertainment: Film`.
3. Request a session token.
4. For each difficulty in `easy, medium, hard`: loop `GET api.php?amount=50&category=<id>&difficulty=<d>&type=multiple&encode=url3986&token=<t>`.
   - Sleep **6 seconds** between every request.
   - `response_code` 5: wait 10 s and retry the same request.
   - `response_code` 4 or 1: that difficulty is finished, move on.
   - Any other non-zero code: stop with a clear error.
5. Decode every text field with `urllib.parse.unquote` (url3986 encoding).
6. Insert with `ON CONFLICT (external_hash) DO NOTHING`, where `external_hash = sha1(question text)`. The script is safe to re-run.
7. Print how many questions were imported per difficulty.

Expect **a few hundred** film questions in total (the API's own count shows the exact number).

**Where to run it:** RDS is private, so run the script from somewhere that can reach it:
- **Locally first** against a local Postgres (Docker) to test.
- For RDS: from an EC2 instance of the project via **SSM Session Manager** (the lab has it pre-configured), with `DATABASE_URL` pointing to RDS. Ask Infrastructure for a temporary instance (or use one from the Auto Scaling group).
- Outbound internet from EC2 is normally allowed; if `opentdb.com` is blocked in the lab, import locally and use the dump below.

**Safety net (do this too):** after a successful import, create `database/seed/questions.sql`:
```bash
pg_dump --data-only --table=questions --column-inserts "$DATABASE_URL" > database/seed/questions.sql
```
That file lets anyone reload all questions in seconds without calling the API (useful if the lab is rebuilt or the API is down during the demo).

**Data checks** after importing:
```sql
SELECT difficulty, count(*) FROM questions GROUP BY 1 ORDER BY 1;   -- every difficulty has >= 30 rows
SELECT count(*) FROM questions WHERE question ~ '%[0-9A-F]{2}';      -- 0 (nothing left URL-encoded)
SELECT count(*) FROM questions WHERE correct_answer = ANY(incorrect_answers);   -- 0
```

---

## 5. Queries the Backend relies on (test these)

Replace the `%(...)s` parameters with real values.

**Pick 10 questions, unseen first:**
```sql
SELECT q.id FROM questions q
WHERE (%(diff)s = 'mixed' OR q.difficulty = %(diff)s)
ORDER BY EXISTS (SELECT 1 FROM game_questions gq JOIN games g ON g.id = gq.game_id
                 WHERE g.user_id = %(uid)s AND gq.question_id = q.id),
         random()
LIMIT 10;
```

**Weekly leaderboard (best game per user):**
```sql
WITH best AS (
  SELECT DISTINCT ON (user_id) user_id, score, finished_at
  FROM games
  WHERE status = 'finished' AND finished_at >= %(week_start)s AND finished_at < %(week_end_exclusive)s
  ORDER BY user_id, score DESC, finished_at ASC
)
SELECT ROW_NUMBER() OVER (ORDER BY b.score DESC, b.finished_at ASC, b.user_id) AS rank,
       u.username, b.score,
       (SELECT count(*) FROM games g WHERE g.user_id = b.user_id AND g.status = 'finished'
          AND g.finished_at >= %(week_start)s AND g.finished_at < %(week_end_exclusive)s) AS games_played
FROM best b JOIN users u ON u.id = b.user_id
ORDER BY rank
LIMIT 50;
```

**User stats:**
```sql
SELECT count(*) AS games_played, coalesce(max(score), 0) AS best_score
FROM games WHERE user_id = %(uid)s AND status = 'finished';

SELECT count(*) FILTER (WHERE gq.is_correct) AS total_correct, count(*) AS total_answered
FROM game_questions gq JOIN games g ON g.id = gq.game_id
WHERE g.user_id = %(uid)s AND g.status = 'finished';
```

Run `EXPLAIN ANALYZE` on the leaderboard query with a few thousand fake games (a short generator script is fine) to prove it stays fast. This is good material for the "how it scales" slide.

---

## 6. Optional: fake players for the demo

Write `database/seed/demo_players.sql` (or a script) that inserts ~10 users and ~30 finished games with realistic scores in the **current week**, so the leaderboard looks alive in the video. Use the password hash of a known password for 1-2 of them. Mark them clearly (usernames like `demo_alex`) and keep this file separate from the real schema.

---

## 7. Handoffs

| You give | To | When |
|---|---|---|
| `schema.sql` | Backend | day 1 (they need it to start) |
| RDS endpoint, DB name, user, password, `max_connections` | Backend + Infrastructure | when RDS is available (send the password privately, never commit it) |
| `import_questions.py`, `questions.sql` | Infrastructure (to run it on EC2) | after local test |
| Table/column changes | Backend (tell them **before** changing anything) | always |

| You need | From | When |
|---|---|---|
| Security group names / IDs (EC2 SG, RDS SG) | Infrastructure | before creating RDS |
| An EC2 instance reachable via SSM to run the import | Infrastructure | for the RDS import |

## 8. Common mistakes to avoid

- Making the RDS instance publicly accessible.
- Turning on Enhanced Monitoring (blocked, creation fails).
- Hard-coding the category id instead of reading it from the API.
- Calling the API faster than once per 5 seconds (you get response code 5 and temporary blocks).
- Importing HTML-escaped or URL-encoded text (always decode, then check).
- Changing column names after the Backend has started coding.
- Committing the DB password to Git.
