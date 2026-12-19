-- explain.sql — EXPLAIN (ANALYZE, BUFFERS) for the 5 key queries (02-database.md §5).
-- Needs test_data.sql loaded. Writes nothing permanent (the write queries run inside ROLLBACK).
-- Run and save the output for queries.md / the scaling slide:
--   psql "<conn>" -v ON_ERROR_STOP=1 -f explain.sql > explain_output.txt 2>&1

-- pick realistic parameters from the test data
SELECT id AS uid FROM users WHERE username = 'test_u1' \gset
SELECT m.id AS a FROM memes m WHERE m.uploader_id <> :uid AND m.url LIKE '/memes/test\_%' ORDER BY m.id LIMIT 1 \gset
SELECT m.id AS winner FROM memes m WHERE m.uploader_id <> :uid AND m.id <> :a
  AND NOT EXISTS (SELECT 1 FROM votes v WHERE v.voter_id = :uid AND v.pair_lo = LEAST(:a, m.id) AND v.pair_hi = GREATEST(:a, m.id))
  ORDER BY m.id LIMIT 1 \gset
\echo uid=:uid a=:a winner=:winner
SELECT count(*) AS votes_total FROM votes;

\echo '=== Q1 weekly leaderboard ==='
EXPLAIN (ANALYZE, BUFFERS)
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

\echo '=== Q2 my memes ==='
EXPLAIN (ANALYZE, BUFFERS)
SELECT id, url, caption, vote_count AS votes FROM memes WHERE uploader_id = :uid ORDER BY created_at DESC;

\echo '=== Q3a weighted pick, meme A ==='
EXPLAIN (ANALYZE, BUFFERS)
SELECT id FROM memes WHERE uploader_id <> :uid ORDER BY random() ^ (1 + vote_count) DESC LIMIT 1;

\echo '=== Q3b weighted pick, meme B (NOT EXISTS uses the one_vote_per_pair_per_user index) ==='
EXPLAIN (ANALYZE, BUFFERS)
SELECT m.id FROM memes m
WHERE m.uploader_id <> :uid AND m.id <> :a
  AND NOT EXISTS (SELECT 1 FROM votes v
                  WHERE v.voter_id = :uid AND v.pair_lo = LEAST(:a, m.id) AND v.pair_hi = GREATEST(:a, m.id))
ORDER BY random() ^ (1 + m.vote_count) DESC LIMIT 1;

\echo '=== Q4 vote transaction (rolled back) ==='
BEGIN;
INSERT INTO battles (user_id, meme_a_id, meme_b_id) VALUES (:uid, :a, :winner) RETURNING id AS bid \gset
EXPLAIN (ANALYZE, BUFFERS)
INSERT INTO votes (battle_id, voter_id, winner_id, loser_id) VALUES (:'bid', :uid, :winner, :a);
EXPLAIN (ANALYZE, BUFFERS)
UPDATE memes SET vote_count = vote_count + 1 WHERE id = :winner;
ROLLBACK;

\echo '=== Q5 housekeeping (rolled back) ==='
BEGIN;
EXPLAIN (ANALYZE, BUFFERS)
DELETE FROM battles b WHERE b.created_at < now() - interval '2 days'
  AND NOT EXISTS (SELECT 1 FROM votes v WHERE v.battle_id = b.id);
ROLLBACK;
