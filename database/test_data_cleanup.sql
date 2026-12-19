-- test_data_cleanup.sql — ⚠️ DESTRUCTIVE: deletes every 'test_' user and, via ON DELETE CASCADE,
-- their games and game_questions. Questions and real/demo_ users are untouched.
-- Run before the demo: psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f database/test_data_cleanup.sql

BEGIN;
SELECT count(*) AS test_users_to_delete FROM users WHERE username LIKE 'test\_%';
DELETE FROM users WHERE username LIKE 'test\_%';
COMMIT;
VACUUM ANALYZE;

SELECT (SELECT count(*) FROM users) AS users_left,
       (SELECT count(*) FROM games) AS games_left,
       (SELECT count(*) FROM questions) AS questions_left;
