# Deploying the backend (for Infrastructure)

The backend is the `backend/` folder of this repo. It matches section 4.4 of `team-docs/03-infrastructure.md`.

## What to run

- **Module and start command:** `app:app`, so `gunicorn -w 2 -b 0.0.0.0:5000 app:app`.
- **Working directory:** the folder that holds `app.py`. That is the root of the zip, with no `backend/` subfolder.
- **Port:** 5000.
- **Health check:** `GET /api/health` returns 200 `{"status":"ok"}` and does not touch the database. `/api/health/db` is for manual checks only, so do not use it for the ALB.
- **Install:** `pip3 install -r requirements.txt` with the system Python on Amazon Linux 2023 (about 20-60 s). gunicorn ends up at `/usr/local/bin/gunicorn`; confirm with `which gunicorn`.

## Build and upload the release zip

```bash
git clone https://github.com/salmafayed7/meme-battle && cd meme-battle/backend
zip -r /tmp/backend.zip . -x '*.pyc' '__pycache__/*' 'uploads/*' '.env' '.venv/*' '.gitignore'
aws s3 cp /tmp/backend.zip s3://<bucket>/deploy/backend.zip --region us-east-1
```

## `/etc/memebattle.env`

Read by systemd's `EnvironmentFile`: plain `KEY=value` lines, with no `export` and no quotes.

```
DATABASE_URL=postgresql://memeadmin:<PASSWORD>@<rds-endpoint>:5432/memebattle
JWT_SECRET=<same long random string on every instance>
S3_BUCKET=<bucket>
SNS_TOPIC_ARN=<topic arn>
PUBLIC_MEDIA_BASE=
AWS_REGION=us-east-1
DB_POOL_MAX=5
```

- **`JWT_SECRET`:** use the same value on every instance, at least 32 characters. The app **refuses to start** without it, so a missing value shows up as a failed health check.
- **`DATABASE_URL`:** URL-encode special characters in the password (`@`, `/`, `#`, `:`), or the connection string breaks.
- **`PUBLIC_MEDIA_BASE`:** leave empty in production.
- **`S3_BUCKET`:** if unset, uploads go to the instance's local disk and vanish when instances are replaced. It must be set in production.
- **`SNS_TOPIC_ARN`:** optional. If unset, notifications are skipped and nothing fails.
- **AWS keys:** never put them on the instance. S3 and SNS use `LabInstanceProfile`.

## Things that will bite

- **ASG health-check grace period:** 120-180 s, because the instance pip-installs on boot.
- **CloudFront:** forward the `Authorization` header to the ALB, and do not cache `/api/*`.
- **Connection budget:** `instances x 2 workers x DB_POOL_MAX` must stay under the RDS `max_connections` minus about 10. With the ASG capped at 4 instances that is 40, which fits a `db.t3.micro` once the Database teammate confirms the limit.
- **Load testing:** `POST /api/login` is the CPU-heavy endpoint (scrypt password hashing), so it is the best one for triggering scaling.
- **No sticky sessions:** none are needed. Auth is a stateless JWT.

## Updating a running deployment

Upload a new `backend.zip`, then run `aws autoscaling start-instance-refresh` with `MinHealthyPercentage` 50.

## Debugging on an instance

- `journalctl -u memebattle -f` shows the app logs.
- `curl localhost:5000/api/health` should return 200.

## Tested so far

- All API acceptance checks, run locally against Postgres.
- S3 upload and SNS publish, run against a real AWS account with the lab user credentials.

Not tested: running on EC2 with the instance profile, or against RDS.

## Needed from Infrastructure

The bucket name, the SNS topic ARN, and a note once the instances are up, so the section 10 curl tests can be run through the ALB.
