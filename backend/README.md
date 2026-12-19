# Movie Trivia Battle backend (Flask API)

Implements the contract in `01-backend.md`. Port **5000**. Stateless (JWT), so any number of instances can run behind the ALB.

## Run locally

```bash
docker run -e POSTGRES_PASSWORD=pw -e POSTGRES_USER=trivia -e POSTGRES_DB=trivia -p 5432:5432 postgres:16
# apply schema.sql and load the questions (both from the Database role)

cd backend
python3 -m venv .venv && source .venv/bin/activate
pip install -r requirements.txt

export DATABASE_URL=postgresql://trivia:pw@localhost:5432/trivia
export JWT_SECRET=dev-secret-change-me-at-least-32-chars

python -m flask --app app run --port 5000
```

## Environment variables

| Variable | Required | Meaning |
|---|---|---|
| `DATABASE_URL` | yes | `postgresql://trivia:PASS@<rds-endpoint>:5432/trivia` |
| `JWT_SECRET` | yes | identical on every instance |
| `SNS_TOPIC_ARN` | no | unset = notifications skipped |
| `AWS_REGION` | no | default `us-east-1` |
| `DB_POOL_MAX` | no | pool size per worker, default 5 |
| `CORS_ORIGINS` | no | default `http://localhost:8080,http://127.0.0.1:8080` |

AWS credentials are never set: on EC2 the LabInstanceProfile supplies them.

## Test

With the server running:

```bash
DATABASE_URL=... python tests/acceptance.py      # BASE_URL=http://<host> to test elsewhere
```

It creates test users and games. Without `DATABASE_URL` it waits 20 s to test the timeout and skips the correct-answer scoring checks.

## Weekly winner (demo)

```bash
python weekly_winner.py      # needs DATABASE_URL and SNS_TOPIC_ARN
```

## Files

- `app.py` routes, auth endpoints, JSON error handlers
- `game.py` question picking, scoring, answer transaction, leaderboard, stats
- `auth.py` JWT + `login_required`
- `db.py` psycopg2 pool, transaction helper
- `errors.py` `ApiError`
- `notify.py` best-effort SNS
- `weekly_winner.py` publishes this week's winner
- `tests/acceptance.py` section 9 checks
