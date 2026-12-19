# infra/ — frontend hosting scripts (run in AWS CloudShell, us-east-1)

| Order | Script | When |
|---|---|---|
| 1 | `setup_frontend.sh <bucket> [site-dir]` | Once. Private S3 bucket + CloudFront (OAC) + uploads the site. Prints the site URL and distribution ID. |
| 2 | `add_api_origin.sh <dist-id> <alb-dns>` | Once, after the ALB exists. Routes `/api/*` to the ALB (no cache, Authorization forwarded). |
| 3 | `deploy_frontend.sh <bucket> <dist-id> [site-dir]` | Every frontend change. Syncs files and invalidates the cache. Never touches `memes/*`. |

Backend/instance deployment: see `backend/DEPLOY.md`. Database: see `db/RUNBOOK.md`.
The seed script (`seed/seed_memes.py`) writes into the same bucket under `memes/`; backend uploads go to `memes/` too.

Switching the site from demo to real: set `USE_MOCK: false` in `frontend/js/config.js`, then run `deploy_frontend.sh`.
