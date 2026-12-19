-- checks.sql — data checks after the question import (02-database.md §4). Read-only.
-- Run: psql "$DATABASE_URL" -f database/checks.sql

\echo '1. per difficulty (each must be >= 30)'
SELECT difficulty, count(*) FROM questions GROUP BY 1 ORDER BY 1;

\echo '2. still URL-encoded (must be 0)'
SELECT count(*) AS still_encoded FROM questions
WHERE question ~ '%[0-9A-F]{2}' OR correct_answer ~ '%[0-9A-F]{2}'
   OR array_to_string(incorrect_answers, ' ') ~ '%[0-9A-F]{2}';

\echo '3. correct answer also listed as incorrect (must be 0)'
SELECT count(*) AS bad_answers FROM questions WHERE correct_answer = ANY(incorrect_answers);

\echo '4. category (must be only Entertainment: Film)'
SELECT category, count(*) FROM questions GROUP BY 1;
