-- explain.sql — EXPLAIN (ANALYZE, BUFFERS) for the queries the backend relies on (02-database.md §5).
-- Needs test_data.sql loaded. Writes nothing permanent (the answer transaction is rolled back).
-- Save the output for queries.md and the "how it scales" slide:
--   psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f database/explain.sql > explain_output.txt 2>&1

-- parameters: the busiest test user, and this week's UTC bounds
SELECT g.user_id AS uid FROM games g JOIN users u ON u.id = g.user_id
WHERE u.username LIKE 'test\_%' GROUP BY 1 ORDER BY count(*) DESC LIMIT 1 \gset
SELECT date_trunc('week', now() AT TIME ZONE 'UTC') AT TIME ZONE 'UTC' AS week_start,
       (date_trunc('week', now() AT TIME ZONE 'UTC') + interval '7 days') AT TIME ZONE 'UTC' AS week_end \gset
\echo uid=:uid week_start=:'week_start' week_end=:'week_end'
SELECT (SELECT count(*) FROM questions) AS questions, (SELECT count(*) FROM games) AS games,
       (SELECT count(*) FROM game_questions) AS game_questions;

\echo '=== Q1 pick 10 questions, unseen first (mixed) ==='
EXPLAIN (ANALYZE, BUFFERS)
SELECT q.id FROM questions q
WHERE ('mixed' = 'mixed' OR q.difficulty = 'mixed')
ORDER BY EXISTS (SELECT 1 FROM game_questions gq JOIN games g ON g.id = gq.game_id
                 WHERE g.user_id = :uid AND gq.question_id = q.id),
         random()
LIMIT 10;

\echo '=== Q2 weekly leaderboard (best game per user) ==='
EXPLAIN (ANALYZE, BUFFERS)
WITH best AS (
  SELECT DISTINCT ON (user_id) user_id, score, finished_at
  FROM games
  WHERE status = 'finished' AND finished_at >= :'week_start' AND finished_at < :'week_end'
  ORDER BY user_id, score DESC, finished_at ASC
)
SELECT ROW_NUMBER() OVER (ORDER BY b.score DESC, b.finished_at ASC, b.user_id) AS rank,
       u.username, b.score,
       (SELECT count(*) FROM games g WHERE g.user_id = b.user_id AND g.status = 'finished'
          AND g.finished_at >= :'week_start' AND g.finished_at < :'week_end') AS games_played
FROM best b JOIN users u ON u.id = b.user_id
ORDER BY rank
LIMIT 50;

\echo '=== Q3a user stats: games ==='
EXPLAIN (ANALYZE, BUFFERS)
SELECT count(*) AS games_played, coalesce(max(score), 0) AS best_score
FROM games WHERE user_id = :uid AND status = 'finished';

\echo '=== Q3b user stats: answers ==='
EXPLAIN (ANALYZE, BUFFERS)
SELECT count(*) FILTER (WHERE gq.is_correct) AS total_correct, count(*) AS total_answered
FROM game_questions gq JOIN games g ON g.id = gq.game_id
WHERE g.user_id = :uid AND g.status = 'finished';

\echo '=== Q4 answer transaction on an active game (rolled back) ==='
BEGIN;
SELECT g.id AS gid FROM games g WHERE g.status = 'active' LIMIT 1 \gset
UPDATE game_questions SET shown_at = now() WHERE game_id = :'gid' AND position = 1;
EXPLAIN (ANALYZE, BUFFERS)
SELECT gq.shown_at, q.correct_answer FROM game_questions gq JOIN questions q ON q.id = gq.question_id
WHERE gq.game_id = :'gid' AND gq.position = 1 FOR UPDATE OF gq;
EXPLAIN (ANALYZE, BUFFERS)
UPDATE game_questions SET answered_at = now(), chosen_answer = 'x', is_correct = false, points = 0
WHERE game_id = :'gid' AND position = 1 AND answered_at IS NULL;
EXPLAIN (ANALYZE, BUFFERS)
UPDATE games SET score = score + 0 WHERE id = :'gid';
ROLLBACK;
