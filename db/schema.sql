-- schema.sql — Meme Battle database (source of truth: 02-database.md §4)
-- PostgreSQL 13+ (gen_random_uuid() is built in). Idempotent: safe to run more than once.
-- Run:  psql "host=<rds-endpoint> port=5432 dbname=memebattle user=memeadmin sslmode=require" -v ON_ERROR_STOP=1 -f schema.sql
-- DO NOT rename tables/columns: the backend codes against these names.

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
