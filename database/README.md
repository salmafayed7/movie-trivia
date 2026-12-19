# database/ — Amazon RDS PostgreSQL for Movie Trivia Battle

Owner: Database role. Spec: `02-database.md`. **Table and column names are fixed** (Backend codes against them). Tell Backend before changing anything.

| File | What | Writes data? |
|---|---|---|
| `schema.sql` | Tables, keys, indexes (spec §3). Safe to re-run. | creates objects |
| `use_movie_picks.sql` | **The questions we use:** loads the movie picks and removes all others. Safe to re-run. | ⚠️ inserts and deletes |
| `seed/movie_picks_questions.sql` | 273 questions about the team's movie picks (loaded by the script above) | inserts questions |
| `import_questions.py` | Not used any more: imports general film questions from Open Trivia DB, which would mix with the picks | inserts questions |
| `requirements.txt` | `requests`, `psycopg2-binary` for the import | – |
| `checks.sql` | Data checks after import (≥ 30 per difficulty, nothing URL-encoded, correct ∉ incorrect) | read-only |
| `acceptance_tests.sql` | Proves the fair-scoring rules (unique keys, guarded answer, best game). Rolled back. | none |
| `test_data.sql` | 200 `test_` users, 3,300 fake games for EXPLAIN | inserts test rows |
| `explain.sql` | EXPLAIN (ANALYZE, BUFFERS) of the backend's queries | none (rolled back) |
| `test_data_cleanup.sql` | ⚠️ Deletes all `test_` users and their games | deletes |
| `seed/demo_players.sql` | Optional: 10 `demo_` players, 30 games this week for the video | inserts demo rows |
| `queries.md` | The queries + EXPLAIN results | – |
| `RUNBOOK.md` | Step-by-step for RDS, import and handoffs | – |

## Local quick start (Docker)
```bash
docker run -d --name trivia-pg -e POSTGRES_PASSWORD=pw -e POSTGRES_DB=trivia -p 5432:5432 postgres:16
export DATABASE_URL=postgresql://postgres:pw@localhost:5432/trivia
psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f database/schema.sql
psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f database/use_movie_picks.sql
psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f database/acceptance_tests.sql
```

Never commit the RDS endpoint or password. Use `DATABASE_URL` from the environment (`backend.env` in the private S3 prefix on EC2).

Questions: written for this project about the team's movie picks (by Claude, from memory: spot-check them).
