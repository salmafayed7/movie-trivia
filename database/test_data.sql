-- test_data.sql — fake load for EXPLAIN tests: 200 test_ users, ~3000 finished games over 4 weeks
-- (10 answered questions each), plus some active/abandoned games.
-- Needs schema.sql + imported questions (>= 10). Not for the demo: run test_data_cleanup.sql afterwards.
-- Every row hangs off a 'test_' user, so the cleanup removes it all via ON DELETE CASCADE.
-- Run once: psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f database/test_data.sql

BEGIN;

INSERT INTO users (username, email, password_hash, created_at)
SELECT 'test_u' || g, 'test_u' || g || '@example.com', '!disabled', now() - interval '30 days'
FROM generate_series(1, 200) g
ON CONFLICT DO NOTHING;

-- Games: random test user, finished over the last 28 days. 90% finished, 7% abandoned, 3% active.
CREATE TEMP TABLE tg ON COMMIT DROP AS
WITH tu AS (SELECT array_agg(id) a FROM users WHERE username LIKE 'test\_%')
SELECT gen_random_uuid() AS id,
       tu.a[1 + floor(random() * array_length(tu.a, 1))::int] AS user_id,
       now() - random() * interval '28 days' AS started_at,
       random() AS r,
       0.3 + random() * 0.6 AS skill                 -- chance of a correct answer
FROM generate_series(1, 3300), tu;

INSERT INTO games (id, user_id, difficulty, status, score, started_at, finished_at)
SELECT id, user_id, 'mixed',
       CASE WHEN r < 0.90 THEN 'finished' WHEN r < 0.97 THEN 'abandoned' ELSE 'active' END,
       0, started_at,
       CASE WHEN r < 0.90 THEN started_at + interval '2 minutes' END
FROM tg;

-- 10 distinct random questions per game; finished games have all 10 answered.
INSERT INTO game_questions (game_id, position, question_id, shown_at, answered_at,
                            chosen_answer, is_correct, points)
SELECT g.id, q.pos, q.qid,
       g.started_at + (q.pos - 1) * interval '12 seconds',
       CASE WHEN g.r < 0.90 THEN g.started_at + (q.pos - 1) * interval '12 seconds' + q.secs * interval '1 second' END,
       CASE WHEN g.r < 0.90 THEN CASE WHEN q.ok THEN qq.correct_answer ELSE qq.incorrect_answers[1] END END,
       CASE WHEN g.r < 0.90 THEN q.ok END,
       CASE WHEN g.r < 0.90 THEN CASE WHEN q.ok THEN 100 + round(100 * greatest(0, 1 - q.secs / 15))::int ELSE 0 END END
FROM tg g
CROSS JOIN LATERAL (
  SELECT s.id AS qid, row_number() OVER ()::smallint AS pos,
         random() < g.skill AS ok, 1 + random() * 13 AS secs
  FROM (SELECT id FROM questions ORDER BY random() + 0 * length(g.id::text) LIMIT 10) s
) q
JOIN questions qq ON qq.id = q.qid;

-- game score = sum of its points (same as the backend would have built it)
UPDATE games ga SET score = s.total
FROM (SELECT game_id, coalesce(sum(points), 0) AS total FROM game_questions GROUP BY game_id) s
WHERE ga.id = s.game_id AND ga.id IN (SELECT id FROM tg);

COMMIT;
ANALYZE;

SELECT (SELECT count(*) FROM users WHERE username LIKE 'test\_%') AS test_users,
       count(*) FILTER (WHERE status = 'finished') AS finished_games,
       count(*) AS all_games,
       (SELECT count(*) FROM game_questions) AS game_questions
FROM games;
