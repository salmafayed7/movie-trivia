-- demo_players.sql — OPTIONAL: 10 demo_ players and 30 finished games in the CURRENT UTC week,
-- so the leaderboard looks alive in the video. Separate from schema.sql. Needs imported questions.
-- demo_alex and demo_sara can log in (password shared privately in the team chat, NOT here);
-- the hash was made with werkzeug.security.generate_password_hash(..., method='pbkdf2:sha256').
-- The other 8 have a disabled hash and cannot log in.
-- Safe to re-run: users are skipped if they exist; games are added only if no demo game exists this week.
-- Run: psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f database/seed/demo_players.sql

BEGIN;

INSERT INTO users (username, email, password_hash) VALUES
  ('demo_alex',  'demo_alex@example.com',  'pbkdf2:sha256:1000000$7YG3tw2oHwhzYCub$536ed697ce3ca6dc1417805a1d573c77273015a5230b1d0afc2a0114437a6c96'),
  ('demo_sara',  'demo_sara@example.com',  'pbkdf2:sha256:1000000$7YG3tw2oHwhzYCub$536ed697ce3ca6dc1417805a1d573c77273015a5230b1d0afc2a0114437a6c96'),
  ('demo_omar',  'demo_omar@example.com',  '!disabled'),
  ('demo_nour',  'demo_nour@example.com',  '!disabled'),
  ('demo_youssef','demo_youssef@example.com','!disabled'),
  ('demo_mariam','demo_mariam@example.com','!disabled'),
  ('demo_karim', 'demo_karim@example.com', '!disabled'),
  ('demo_laila', 'demo_laila@example.com', '!disabled'),
  ('demo_hana',  'demo_hana@example.com',  '!disabled'),
  ('demo_ziad',  'demo_ziad@example.com',  '!disabled')
ON CONFLICT DO NOTHING;

-- 30 games (3 per player), finished between Monday 00:00 UTC and now.
CREATE TEMP TABLE dg ON COMMIT DROP AS
WITH w AS (SELECT date_trunc('week', now() AT TIME ZONE 'UTC') AT TIME ZONE 'UTC' AS ws)
SELECT gen_random_uuid() AS id, u.id AS user_id,
       w.ws + random() * (now() - interval '5 minutes' - w.ws) AS started_at,
       0.35 + random() * 0.55 AS skill
FROM users u, generate_series(1, 3), w
WHERE u.username LIKE 'demo\_%'
  AND NOT EXISTS (SELECT 1 FROM games g JOIN users du ON du.id = g.user_id
                  WHERE du.username LIKE 'demo\_%' AND g.finished_at >= w.ws);

INSERT INTO games (id, user_id, difficulty, status, score, started_at, finished_at)
SELECT id, user_id, 'mixed', 'finished', 0, started_at, started_at + interval '2 minutes' FROM dg;

INSERT INTO game_questions (game_id, position, question_id, shown_at, answered_at,
                            chosen_answer, is_correct, points)
SELECT g.id, q.pos, q.qid,
       g.started_at + (q.pos - 1) * interval '12 seconds',
       g.started_at + (q.pos - 1) * interval '12 seconds' + q.secs * interval '1 second',
       CASE WHEN q.ok THEN qq.correct_answer ELSE qq.incorrect_answers[1] END,
       q.ok,
       CASE WHEN q.ok THEN 100 + round(100 * greatest(0, 1 - q.secs / 15))::int ELSE 0 END
FROM dg g
CROSS JOIN LATERAL (
  SELECT s.id AS qid, row_number() OVER ()::smallint AS pos,
         random() < g.skill AS ok, 1 + random() * 12 AS secs
  FROM (SELECT id FROM questions ORDER BY random() + 0 * length(g.id::text) LIMIT 10) s
) q
JOIN questions qq ON qq.id = q.qid;

UPDATE games ga SET score = s.total
FROM (SELECT game_id, sum(points) AS total FROM game_questions GROUP BY game_id) s
WHERE ga.id = s.game_id AND ga.id IN (SELECT id FROM dg);

COMMIT;

SELECT u.username, count(*) AS games, max(g.score) AS best
FROM games g JOIN users u ON u.id = g.user_id
WHERE u.username LIKE 'demo\_%' AND g.status = 'finished'
GROUP BY 1 ORDER BY best DESC;
