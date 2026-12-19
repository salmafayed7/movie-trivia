# Key queries — Movie Trivia Battle (for Backend and the "how it scales" slide)

Source: `02-database.md` §5. psycopg2 parameters use `%(name)s`; `explain.sql` uses psql `:name`.
Plans come from `explain.sql` on `test_data.sql` (200 users, 3,300 games, 33,000 answers, 370 questions).

| # | Query | Runs on | Index used | Local PG 16 | RDS db.t3.micro |
|---|---|---|---|---|---|
| Q1 | Pick 10, unseen first | every new game | `games_user_status_idx` (user's games), then a scan of `questions` + top-N sort | 5 ms (JIT off), ~30 ms (JIT on) | ⏳ |
| Q2 | Weekly leaderboard | every leaderboard view, every result | `games_finished_idx` (this week only) + `games_user_status_idx` for `games_played` | 2.4 ms | ⏳ |
| Q3a | Stats: games, best | `/api/me/stats` | `games_user_status_idx` | 0.08 ms | ⏳ |
| Q3b | Stats: correct/answered | `/api/me/stats` | `games_user_status_idx`, seq scan of `game_questions` | 7 ms | ⏳ |
| Q4 | Answer transaction | every answer | `game_questions_pkey`, `questions_pkey`, `games_pkey` | 0.1 + 0.3 + 0.1 ms | ⏳ |

Notes:
- **JIT:** Q1's estimated cost is high (the planner over-estimates the `EXISTS` subplan), so JIT compiles it. That costs ~25 ms and saves nothing for a 10-row OLTP query. Check `SHOW jit;` on RDS. If it is `on`, `ALTER DATABASE trivia SET jit = off;` (no schema change, takes effect on new connections) would make Q1 ~5x faster. Decide before the load test.
- **What grows linearly:** Q1 scans all questions (a few hundred: fine) and Q3b scans all of `game_questions` (grows ~10 rows per game). At 33k rows Q3b is 7 ms (hash join over the whole table). Future work: keep a `correct_count` on `games` so stats never touch `game_questions`. **Not done: that is a schema change and needs Backend's agreement.**
- **Main scaling limit is the single RDS instance**: connections (`max_connections`), burstable CPU credits, and Q1's `random()` sort as the question table grows. Future work: read replica for leaderboard/stats, caching the leaderboard for a few seconds, db.t3.small.

## Q1 — Pick 10 questions, unseen first
```sql
SELECT q.id FROM questions q
WHERE (%(diff)s = 'mixed' OR q.difficulty = %(diff)s)
ORDER BY EXISTS (SELECT 1 FROM game_questions gq JOIN games g ON g.id = gq.game_id
                 WHERE g.user_id = %(uid)s AND gq.question_id = q.id),
         random()
LIMIT 10;
```
`false` sorts before `true`, so questions the user has never seen come first; `random()` shuffles inside each group.

## Q2 — Weekly leaderboard (best finished game per user, Monday–Sunday UTC)
```sql
WITH best AS (
  SELECT DISTINCT ON (user_id) user_id, score, finished_at
  FROM games
  WHERE status = 'finished' AND finished_at >= %(week_start)s AND finished_at < %(week_end_exclusive)s
  ORDER BY user_id, score DESC, finished_at ASC
)
SELECT ROW_NUMBER() OVER (ORDER BY b.score DESC, b.finished_at ASC, b.user_id) AS rank,
       u.username, b.score,
       (SELECT count(*) FROM games g WHERE g.user_id = b.user_id AND g.status = 'finished'
          AND g.finished_at >= %(week_start)s AND g.finished_at < %(week_end_exclusive)s) AS games_played
FROM best b JOIN users u ON u.id = b.user_id
ORDER BY rank
LIMIT 50;
```
Week bounds in SQL: `date_trunc('week', now() AT TIME ZONE 'UTC') AT TIME ZONE 'UTC'` and `+ interval '7 days'`.

## Q3 — User stats
```sql
SELECT count(*) AS games_played, coalesce(max(score), 0) AS best_score
FROM games WHERE user_id = %(uid)s AND status = 'finished';

SELECT count(*) FILTER (WHERE gq.is_correct) AS total_correct, count(*) AS total_answered
FROM game_questions gq JOIN games g ON g.id = gq.game_id
WHERE g.user_id = %(uid)s AND g.status = 'finished';
```

## Q4 — Answer (ONE transaction, race-safe)
```sql
BEGIN;
SELECT gq.shown_at, q.correct_answer, q.incorrect_answers
FROM game_questions gq JOIN questions q ON q.id = gq.question_id
WHERE gq.game_id = %(gid)s AND gq.position = %(pos)s
FOR UPDATE OF gq;                                   -- a second request waits here

UPDATE game_questions
   SET answered_at = now(), chosen_answer = %(answer)s, is_correct = %(ok)s, points = %(points)s
 WHERE game_id = %(gid)s AND position = %(pos)s AND answered_at IS NULL;   -- rowcount 0 -> ROLLBACK, 409

UPDATE games SET score = score + %(points)s
             -- on position 10 also: , status = 'finished', finished_at = now()
 WHERE id = %(gid)s;
COMMIT;
```
- Timing uses the DB clock: `elapsed = now() - shown_at`. `shown_at` is set once with `SET shown_at = coalesce(shown_at, now())`, so a page refresh does not reset the timer.
- Two simultaneous answers: the second waits on the row lock, then sees `answered_at` already set, updates 0 rows and gets 409. Only one can count.
