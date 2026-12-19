# Movie Trivia Battle

Cloud Computing course project (AAST, Spring 25-26). Play a game of 10 film trivia questions against the clock; faster correct answers score more; a weekly leaderboard ranks each player's best game. Questions come from [Open Trivia DB](https://opentdb.com) (CC BY-SA 4.0).

| Folder | Role | What |
|---|---|---|
| `frontend/` | Frontend | Static site (S3 + CloudFront). Runs on a fake backend with `USE_MOCK: true`; see `frontend/README.md`. |
| `backend/` | Backend | Flask API on EC2 |
| `db/` | Database | RDS PostgreSQL schema and runbook (still being converted from the old meme version) |
| `infra/` | Infrastructure | S3 + CloudFront scripts from the old layout (site at the bucket root; the new docs use a `site/` prefix) |
| `seed/` | (old) | Meme seeding script from the previous idea, no longer used |
| `team-docs/` | Everyone | One spec per role: `01-backend.md`, `02-database.md`, `03-infrastructure.md`, `04-frontend.md` |

All AWS resources end up in ONE teammate's sandbox account, so keep everything script-driven and avoid hard-coded account values.
