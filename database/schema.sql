-- Movie Trivia Battle — database schema (PostgreSQL 16, Amazon RDS)
-- Source: 02-database.md §3. Table/column/index names are FIXED (Backend codes against them).
-- Safe to re-run: every object uses IF NOT EXISTS. Needs PG 13+ for built-in gen_random_uuid().
-- Apply: psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f database/schema.sql

BEGIN;

CREATE TABLE IF NOT EXISTS users (
  id            SERIAL PRIMARY KEY,
  username      VARCHAR(30)  NOT NULL,
  email         VARCHAR(254) NOT NULL,
  password_hash TEXT         NOT NULL,
  created_at    TIMESTAMPTZ  NOT NULL DEFAULT now()
);
CREATE UNIQUE INDEX IF NOT EXISTS users_username_lower_key ON users (lower(username));
CREATE UNIQUE INDEX IF NOT EXISTS users_email_key          ON users (email);

CREATE TABLE IF NOT EXISTS questions (
  id                SERIAL PRIMARY KEY,
  external_hash     CHAR(40)  NOT NULL UNIQUE,        -- sha1 of the question text, prevents duplicates on re-import
  category          TEXT      NOT NULL,                -- e.g. 'Entertainment: Film'
  difficulty        TEXT      NOT NULL CHECK (difficulty IN ('easy','medium','hard')),
  question          TEXT      NOT NULL,
  correct_answer    TEXT      NOT NULL,
  incorrect_answers TEXT[]    NOT NULL CHECK (array_length(incorrect_answers, 1) = 3),   -- multiple choice only
  created_at        TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS questions_difficulty_idx ON questions (difficulty);

CREATE TABLE IF NOT EXISTS games (
  id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id         INT  NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  difficulty      TEXT NOT NULL DEFAULT 'mixed' CHECK (difficulty IN ('mixed','easy','medium','hard')),
  status          TEXT NOT NULL DEFAULT 'active' CHECK (status IN ('active','finished','abandoned')),
  score           INT  NOT NULL DEFAULT 0,
  total_questions INT  NOT NULL DEFAULT 10,
  started_at      TIMESTAMPTZ NOT NULL DEFAULT now(),
  finished_at     TIMESTAMPTZ
);
CREATE INDEX IF NOT EXISTS games_user_status_idx ON games (user_id, status);
CREATE INDEX IF NOT EXISTS games_finished_idx    ON games (finished_at) WHERE status = 'finished';

CREATE TABLE IF NOT EXISTS game_questions (
  game_id       UUID     NOT NULL REFERENCES games(id) ON DELETE CASCADE,
  position      SMALLINT NOT NULL CHECK (position BETWEEN 1 AND 10),
  question_id   INT      NOT NULL REFERENCES questions(id),
  shown_at      TIMESTAMPTZ,          -- set once, by the server (DB clock), when the question is first served
  answered_at   TIMESTAMPTZ,          -- NULL until answered (the race-safe guard)
  chosen_answer TEXT,                 -- NULL for timeouts
  is_correct    BOOLEAN,
  points        INT,
  PRIMARY KEY (game_id, position),
  UNIQUE (game_id, question_id)       -- the same question cannot appear twice in one game
);
CREATE INDEX IF NOT EXISTS game_questions_question_idx ON game_questions (question_id);

COMMIT;
