# Meme Battle

Cloud Computing course project (AAST, Spring 25-26). Upload memes, vote between two at a time, see the weekly winner.

| Folder | Owner | What |
|---|---|---|
| `frontend/` | Frontend | Static site (S3 + CloudFront). Runs on mock data with `USE_MOCK: true`. |
| `seed/` | Database | meme-api.com (real memes) -> S3 + SQL seeding script |
| `team-docs/` | Everyone | One spec per role: `01-backend.md`, `02-database.md`, `03-infrastructure.md` |

Backend (Flask), database schema and deploy scripts go in `backend/`, `database/` and `infra/`.
All AWS resources end up in ONE teammate's sandbox account, so keep everything script-driven and avoid hard-coded account values.
