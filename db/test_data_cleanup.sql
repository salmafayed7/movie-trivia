-- test_data_cleanup.sql — ⚠️ DESTRUCTIVE: deletes every 'test_' user and, via ON DELETE CASCADE,
-- their memes, battles and votes. Real data (memebot, demo1, demo2, real uploads) is untouched.
-- Run before the demo:  psql "<conn>" -v ON_ERROR_STOP=1 -f test_data_cleanup.sql

BEGIN;
SELECT count(*) AS test_users_to_delete FROM users WHERE username LIKE 'test\_%';
DELETE FROM users WHERE username LIKE 'test\_%';
-- safety net: any non-test meme that test users voted for gets its counter recomputed
UPDATE memes m SET vote_count = (SELECT count(*) FROM votes v WHERE v.winner_id = m.id)
WHERE m.vote_count <> (SELECT count(*) FROM votes v WHERE v.winner_id = m.id);
COMMIT;
VACUUM ANALYZE;

SELECT (SELECT count(*) FROM users) AS users_left, (SELECT count(*) FROM memes) AS memes_left,
       (SELECT count(*) FROM votes) AS votes_left;
