-- test_data.sql — OPTIONAL load/perf data: 50 test_ users, 200 memes, a few thousand VALID votes.
-- Every row is tied to a username starting with 'test_', so test_data_cleanup.sql removes it all.
-- Run ONCE (after schema.sql):  psql "<conn>" -v ON_ERROR_STOP=1 -f test_data.sql
-- To regenerate: run test_data_cleanup.sql first.

BEGIN;

-- 50 users nobody can log in as
INSERT INTO users (username, email, password_hash)
SELECT 'test_u' || g, 'test_u' || g || '@example.com', '!disabled'
FROM generate_series(1, 50) g
ON CONFLICT DO NOTHING;

-- 200 memes, random test owners, created over the last 3 weeks (skipped if test memes already exist)
INSERT INTO memes (uploader_id, caption, url, created_at)
SELECT tu.a[1 + floor(random() * array_length(tu.a, 1))::int],
       'test meme ' || g, '/memes/test_' || g || '.jpg',
       now() - random() * interval '21 days'
FROM generate_series(1, 200) g,
     (SELECT array_agg(id) AS a FROM users WHERE username LIKE 'test\_%') tu
WHERE NOT EXISTS (SELECT 1 FROM memes WHERE url LIKE '/memes/test\_%');

-- Candidate votes: random voter + random pair, never the voter's own memes,
-- one per (voter, unordered pair) so the anti-repeat constraint is respected.
CREATE TEMP TABLE cand ON COMMIT DROP AS
WITH tu AS (SELECT array_agg(id) a FROM users WHERE username LIKE 'test\_%'),
     tm AS (SELECT array_agg(id) a FROM memes WHERE url LIKE '/memes/test\_%'),
     raw AS (
       SELECT tu.a[1 + floor(random() * array_length(tu.a, 1))::int] AS voter,
              tm.a[1 + floor(random() * array_length(tm.a, 1))::int] AS ma,
              tm.a[1 + floor(random() * array_length(tm.a, 1))::int] AS mb,
              now() - random() * interval '20 days' AS ts
       FROM generate_series(1, 6000), tu, tm)
SELECT DISTINCT ON (r.voter, LEAST(r.ma, r.mb), GREATEST(r.ma, r.mb))
       gen_random_uuid() AS bid, r.voter, r.ma, r.mb, r.ts,
       -- skew: memes whose id is divisible by 5 win more often, so the leaderboard has clear leaders
       CASE WHEN r.ma % 5 = 0 AND r.mb % 5 <> 0 THEN random() < 0.85
            WHEN r.mb % 5 = 0 AND r.ma % 5 <> 0 THEN random() < 0.15
            ELSE random() < 0.5 END AS a_wins
FROM raw r
JOIN memes ma ON ma.id = r.ma
JOIN memes mb ON mb.id = r.mb
WHERE r.ma <> r.mb AND ma.uploader_id <> r.voter AND mb.uploader_id <> r.voter;

-- One battle per vote, then the vote itself (same as the app does)
INSERT INTO battles (id, user_id, meme_a_id, meme_b_id, created_at)
SELECT bid, voter, ma, mb, ts - interval '5 seconds' FROM cand;

INSERT INTO votes (battle_id, voter_id, winner_id, loser_id, created_at)
SELECT bid, voter,
       CASE WHEN a_wins THEN ma ELSE mb END,
       CASE WHEN a_wins THEN mb ELSE ma END,
       ts
FROM cand
ON CONFLICT DO NOTHING;

-- Keep the denormalised counter consistent with votes (test memes only)
UPDATE memes m SET vote_count = (SELECT count(*) FROM votes v WHERE v.winner_id = m.id)
WHERE m.url LIKE '/memes/test\_%';

COMMIT;
ANALYZE;

SELECT (SELECT count(*) FROM users WHERE username LIKE 'test\_%') AS test_users,
       (SELECT count(*) FROM memes WHERE url LIKE '/memes/test\_%') AS test_memes,
       (SELECT count(*) FROM votes v JOIN users u ON u.id = v.voter_id WHERE u.username LIKE 'test\_%') AS test_votes;
