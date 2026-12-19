# Deploying the backend (for Infrastructure)

## Changed since Meme Battle

- No image uploads: remove `S3_BUCKET` and `PUBLIC_MEDIA_BASE`, and the backend no longer needs a `/memes/*` path.
- New database name and user: `trivia` / `trivia`.

## What to run

- **Start command:** `gunicorn -w 2 -b 0.0.0.0:5000 app:app`
- **Working directory:** the folder that holds `app.py` (the root of the zip, with no `backend/` subfolder).
- **Port:** 5000.
- **Health check:** `GET /api/health` returns 200 `{"status":"ok"}` without touching the database. `/api/health/db` is for manual checks only, so do not use it for the ALB.
- **Install:** `pip3 install -r requirements.txt`.

## Build the release zip

From the `backend/` folder:

```bash
zip -r /tmp/backend.zip . -x '*.pyc' '*__pycache__/*' '.env' '.venv/*' '.gitignore' 'tests/*'
aws s3 cp /tmp/backend.zip s3://<bucket>/deploy/backend.zip --region us-east-1
```

## Environment file (read by the systemd unit)

Plain `KEY=value` lines, with no `export` and no quotes.

```
DATABASE_URL=postgresql://trivia:<PASSWORD>@<rds-endpoint>:5432/trivia
JWT_SECRET=<same long random string on every instance>
SNS_TOPIC_ARN=<topic arn>
AWS_REGION=us-east-1
DB_POOL_MAX=5
```

- **`JWT_SECRET`:** the same value on every instance, at least 32 characters. The app **refuses to start** without it, so a missing value shows up as a failed health check.
- **`DATABASE_URL`:** URL-encode special characters in the password (`@`, `/`, `#`, `:`).
- **`SNS_TOPIC_ARN`:** optional. If unset, notifications are skipped and nothing fails.
- **AWS keys:** never put them on the instance. SNS uses `LabInstanceProfile`.

## Things that will bite

- **ASG health-check grace period:** 120-180 s, because the instance pip-installs on boot.
- **CloudFront:** forward the `Authorization` header to the ALB, and do not cache `/api/*`.
- **Connection budget:** `instances x 2 workers x DB_POOL_MAX` must stay under the RDS `max_connections`.
- **Load testing:** `POST /api/login` is the CPU-heavy endpoint (password hashing), so use it to trigger scaling.
- **No sticky sessions:** none are needed. Auth is a stateless JWT.

## Weekly winner (demo)

On an instance, in the app folder, with the environment file loaded:

```bash
set -a; source <env file>; set +a
python3 weekly_winner.py
```

`source` runs the file as shell code, so quote values there if the password contains characters such as `&` or `;`.

## Tested so far

- `tests/acceptance.py` against local Postgres 18 (RDS will be 16) with gunicorn (2 workers), using the schema in `02-database.md` and placeholder questions.

Not tested: real SNS publishing with this version, EC2 with the instance profile, or RDS.
