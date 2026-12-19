-- acceptance_tests.sql — proves the fair-scoring / cheat-prevention rules of the schema.
-- Runs inside BEGIN ... ROLLBACK: NO rows are left behind. Needs >= 11 imported questions.
-- Each check prints "PASS n: ..."; any failure aborts with "FAIL n: ...".
-- Run: psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f database/acceptance_tests.sql

BEGIN;
DO $$
DECLARE
  uid int; gid uuid; q int[]; n int; pts int; c text;
BEGIN
  SELECT array_agg(id) INTO q FROM (SELECT id FROM questions ORDER BY id LIMIT 11) s;
  IF coalesce(array_length(q, 1), 0) < 11 THEN RAISE EXCEPTION 'FAIL 0: import questions first'; END IF;

  INSERT INTO users (username, email, password_hash) VALUES ('test_Alice', 'test_alice@example.com', 'h')
  RETURNING id INTO uid;

  -- 1a. username unique case-insensitively
  BEGIN
    INSERT INTO users (username, email, password_hash) VALUES ('TEST_alice', 'other@example.com', 'h');
    RAISE EXCEPTION 'FAIL 1a: "TEST_alice" accepted although "test_Alice" exists';
  EXCEPTION WHEN unique_violation THEN RAISE NOTICE 'PASS 1a: username unique case-insensitively';
  END;
  -- 1b. email unique (backend stores it lowercased)
  BEGIN
    INSERT INTO users (username, email, password_hash) VALUES ('test_bob', 'test_alice@example.com', 'h');
    RAISE EXCEPTION 'FAIL 1b: duplicate email accepted';
  EXCEPTION WHEN unique_violation THEN RAISE NOTICE 'PASS 1b: email unique';
  END;

  -- 2. question needs exactly 3 wrong answers and a valid difficulty
  BEGIN
    INSERT INTO questions (external_hash, category, difficulty, question, correct_answer, incorrect_answers)
    VALUES (repeat('0', 40), 'Entertainment: Film', 'easy', 'x?', 'a', ARRAY['b', 'c']);
    RAISE EXCEPTION 'FAIL 2a: question with 2 wrong answers accepted';
  EXCEPTION WHEN check_violation THEN RAISE NOTICE 'PASS 2a: exactly 3 incorrect answers enforced';
  END;
  BEGIN
    INSERT INTO questions (external_hash, category, difficulty, question, correct_answer, incorrect_answers)
    VALUES (repeat('0', 40), 'Entertainment: Film', 'insane', 'x?', 'a', ARRAY['b', 'c', 'd']);
    RAISE EXCEPTION 'FAIL 2b: difficulty "insane" accepted';
  EXCEPTION WHEN check_violation THEN RAISE NOTICE 'PASS 2b: difficulty CHECK works';
  END;

  -- 3. a game with 10 questions
  INSERT INTO games (user_id) VALUES (uid) RETURNING id INTO gid;
  INSERT INTO game_questions (game_id, position, question_id)
  SELECT gid, i, q[i] FROM generate_series(1, 10) i;
  RAISE NOTICE 'PASS 3: game with 10 questions created';

  -- 3a. same question twice in one game
  BEGIN
    UPDATE game_questions SET question_id = q[1] WHERE game_id = gid AND position = 2;
    RAISE EXCEPTION 'FAIL 3a: same question twice in one game accepted';
  EXCEPTION WHEN unique_violation THEN
    GET STACKED DIAGNOSTICS c = CONSTRAINT_NAME;
    RAISE NOTICE 'PASS 3a: duplicate question blocked (%)', c;
  END;
  -- 3b. same position twice
  BEGIN
    INSERT INTO game_questions (game_id, position, question_id) VALUES (gid, 1, q[11]);
    RAISE EXCEPTION 'FAIL 3b: second row for position 1 accepted';
  EXCEPTION WHEN unique_violation THEN RAISE NOTICE 'PASS 3b: one row per position (primary key)';
  END;
  -- 3c. position 11
  BEGIN
    INSERT INTO game_questions (game_id, position, question_id) VALUES (gid, 11, q[11]);
    RAISE EXCEPTION 'FAIL 3c: position 11 accepted';
  EXCEPTION WHEN check_violation THEN RAISE NOTICE 'PASS 3c: position must be 1-10';
  END;

  -- 4. shown_at is set once by the DB clock; a refresh does not reset it
  UPDATE game_questions SET shown_at = now() - interval '3 seconds' WHERE game_id = gid AND position = 1;
  UPDATE game_questions SET shown_at = coalesce(shown_at, now()) WHERE game_id = gid AND position = 1;
  IF (SELECT shown_at FROM game_questions WHERE game_id = gid AND position = 1) <> now() - interval '3 seconds' THEN
    RAISE EXCEPTION 'FAIL 4: shown_at was reset';
  END IF;
  RAISE NOTICE 'PASS 4: shown_at kept on refresh (coalesce pattern)';

  -- 5. answer = lock + guarded update. The second answer to the same question changes 0 rows -> 409.
  PERFORM 1 FROM game_questions gq WHERE gq.game_id = gid AND gq.position = 1 FOR UPDATE OF gq;
  UPDATE game_questions
     SET answered_at = now(), chosen_answer = 'x', is_correct = true,
         points = 100 + round(100 * greatest(0, 1 - extract(epoch FROM now() - shown_at) / 15))::int
   WHERE game_id = gid AND position = 1 AND answered_at IS NULL
  RETURNING points INTO pts;
  GET DIAGNOSTICS n = ROW_COUNT;
  IF n <> 1 OR pts <> 180 THEN RAISE EXCEPTION 'FAIL 5a: first answer rows=% points=% (expected 1, 180)', n, pts; END IF;
  UPDATE games SET score = score + pts WHERE id = gid;
  RAISE NOTICE 'PASS 5a: first answer counted, % points (DB clock, 3 s elapsed)', pts;

  UPDATE game_questions SET answered_at = now(), points = 200
   WHERE game_id = gid AND position = 1 AND answered_at IS NULL;
  GET DIAGNOSTICS n = ROW_COUNT;
  IF n <> 0 THEN RAISE EXCEPTION 'FAIL 5b: second answer changed % row(s)', n; END IF;
  RAISE NOTICE 'PASS 5b: second answer changes 0 rows -> backend returns 409';

  -- 6. finished-game leaderboard: only status = finished counts, best game per user
  UPDATE games SET status = 'finished', finished_at = now() WHERE id = gid;
  INSERT INTO games (user_id, status, score, finished_at) VALUES (uid, 'finished', 50, now());
  IF (SELECT count(*) FROM (
        SELECT DISTINCT ON (user_id) user_id, score FROM games
        WHERE status = 'finished' AND user_id = uid ORDER BY user_id, score DESC, finished_at) b
      WHERE b.score = 180) <> 1 THEN
    RAISE EXCEPTION 'FAIL 6: best-game-per-user did not return the 180 game';
  END IF;
  RAISE NOTICE 'PASS 6: leaderboard keeps only the best game (180, not 50)';

  -- 7. week starts on Monday (UTC)
  IF extract(isodow FROM date_trunc('week', now() AT TIME ZONE 'UTC')) <> 1 THEN
    RAISE EXCEPTION 'FAIL 7: week does not start on Monday';
  END IF;
  RAISE NOTICE 'PASS 7: week starts Monday %', date_trunc('week', now() AT TIME ZONE 'UTC')::date;
END $$;
ROLLBACK;
\echo 'All checks passed. Test rows rolled back.'
