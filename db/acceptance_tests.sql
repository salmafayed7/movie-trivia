-- acceptance_tests.sql — 02-database.md §8, automated.
-- Everything runs inside BEGIN ... ROLLBACK, so NO rows are left behind.
-- Each check prints "PASS n: ..." as a NOTICE; any failure aborts with "FAIL n: ...".
-- Run:  psql "<conn>" -v ON_ERROR_STOP=1 -f acceptance_tests.sql

\echo '--- 1. votes table: generated pair columns + both UNIQUE constraints ---'
\d votes

BEGIN;
DO $$
DECLARE
  voter int; owner int; m1 int; m2 int; m3 int;
  b1 uuid; b2 uuid; b3 uuid;
  c text;
BEGIN
  -- setup: one voter, one uploader, three memes owned by the uploader
  INSERT INTO users (username, email, password_hash) VALUES ('test_Alice', 'test_alice@example.com', 'h') RETURNING id INTO voter;
  INSERT INTO users (username, email, password_hash) VALUES ('test_owner', 'test_owner@example.com', 'h') RETURNING id INTO owner;
  INSERT INTO memes (uploader_id, caption, url) VALUES (owner, 'm1', '/memes/t1.jpg') RETURNING id INTO m1;
  INSERT INTO memes (uploader_id, caption, url) VALUES (owner, 'm2', '/memes/t2.jpg') RETURNING id INTO m2;
  INSERT INTO memes (uploader_id, caption, url) VALUES (owner, 'm3', '/memes/t3.jpg') RETURNING id INTO m3;

  -- 2a. case-insensitive username
  BEGIN
    INSERT INTO users (username, email, password_hash) VALUES ('test_alice', 'other1@example.com', 'h');
    RAISE EXCEPTION 'FAIL 2a: "test_alice" accepted although "test_Alice" exists';
  EXCEPTION WHEN unique_violation THEN RAISE NOTICE 'PASS 2a: username unique case-insensitively';
  END;
  -- 2b. case-insensitive email
  BEGIN
    INSERT INTO users (username, email, password_hash) VALUES ('test_alice2', 'TEST_ALICE@example.com', 'h');
    RAISE EXCEPTION 'FAIL 2b: duplicate email with different case accepted';
  EXCEPTION WHEN unique_violation THEN RAISE NOTICE 'PASS 2b: email unique case-insensitively';
  END;

  -- 3a. first vote on battle 1 (m1 vs m2) succeeds
  INSERT INTO battles (user_id, meme_a_id, meme_b_id) VALUES (voter, m1, m2) RETURNING id INTO b1;
  INSERT INTO votes (battle_id, voter_id, winner_id, loser_id) VALUES (b1, voter, m1, m2);
  RAISE NOTICE 'PASS 3a: first vote accepted';

  -- 3b. same battle voted again (double-click / replayed request) -> blocked by UNIQUE(battle_id)
  BEGIN
    INSERT INTO votes (battle_id, voter_id, winner_id, loser_id) VALUES (b1, voter, m2, m1);
    RAISE EXCEPTION 'FAIL 3b: second vote on the same battle accepted';
  EXCEPTION WHEN unique_violation THEN
    GET STACKED DIAGNOSTICS c = CONSTRAINT_NAME;
    RAISE NOTICE 'PASS 3b: same battle blocked (constraint %)', c;
  END;

  -- 3c. NEW battle, same pair REVERSED (m2 vs m1) -> blocked by UNIQUE(voter_id, pair_lo, pair_hi)
  INSERT INTO battles (user_id, meme_a_id, meme_b_id) VALUES (voter, m2, m1) RETURNING id INTO b2;
  BEGIN
    INSERT INTO votes (battle_id, voter_id, winner_id, loser_id) VALUES (b2, voter, m2, m1);
    RAISE EXCEPTION 'FAIL 3c: reversed pair in a new battle accepted';
  EXCEPTION WHEN unique_violation THEN
    GET STACKED DIAGNOSTICS c = CONSTRAINT_NAME;
    IF c <> 'one_vote_per_pair_per_user' THEN RAISE EXCEPTION 'FAIL 3c: blocked by % instead of one_vote_per_pair_per_user', c; END IF;
    RAISE NOTICE 'PASS 3c: reversed pair blocked (constraint %)', c;
  END;

  -- 3d. a different pair (m1 vs m3) is still allowed
  INSERT INTO battles (user_id, meme_a_id, meme_b_id) VALUES (voter, m1, m3) RETURNING id INTO b3;
  INSERT INTO votes (battle_id, voter_id, winner_id, loser_id) VALUES (b3, voter, m3, m1);
  RAISE NOTICE 'PASS 3d: different pair accepted';

  -- 3e. meme cannot battle / beat itself
  BEGIN
    INSERT INTO battles (user_id, meme_a_id, meme_b_id) VALUES (voter, m1, m1);
    RAISE EXCEPTION 'FAIL 3e: battle of a meme against itself accepted';
  EXCEPTION WHEN check_violation THEN RAISE NOTICE 'PASS 3e: battle_distinct CHECK works';
  END;

  -- 4. absolute URL rejected
  BEGIN
    INSERT INTO memes (uploader_id, caption, url) VALUES (owner, 'x', 'https://evil.com/a.jpg');
    RAISE EXCEPTION 'FAIL 4: absolute URL accepted';
  EXCEPTION WHEN check_violation THEN RAISE NOTICE 'PASS 4: url_relative CHECK works';
  END;

  -- 5. week starts on Monday (UTC)
  IF extract(isodow FROM date_trunc('week', now() AT TIME ZONE 'UTC')) <> 1 THEN
    RAISE EXCEPTION 'FAIL 5: week does not start on Monday';
  END IF;
  RAISE NOTICE 'PASS 5: week starts Monday %', date_trunc('week', now() AT TIME ZONE 'UTC')::date;
END $$;

\echo '--- 5b. leaderboard query runs (shows the 2 test votes inside the transaction) ---'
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

ROLLBACK;
\echo 'All checks passed. Test rows rolled back.'
