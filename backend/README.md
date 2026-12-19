# Meme Battle backend (Flask API)

Implements the contract in `01-backend.md`. Port **5000**. Stateless (JWT), so any number of instances can run behind the ALB.

## Run locally

```bash
cd backend
python3 -m venv .venv && source .venv/bin/activate
pip install -r requirements.txt

export DATABASE_URL=postgresql://postgres:pass@localhost:5432/memebattle
export JWT_SECRET=dev-secret-change-me
export PUBLIC_MEDIA_BASE=http://localhost:5000     # local only
# S3_BUCKET unset -> uploads go to ./uploads and are served at /memes/<name>

python -m flask --app app run --port 5000
```

The database schema comes from the Database role (`schema.sql`). Local Postgres:
`docker run -e POSTGRES_PASSWORD=pass -e POSTGRES_DB=memebattle -p 5432:5432 postgres:16`

## Environment variables

| Variable | Required | Meaning |
|---|---|---|
| `DATABASE_URL` | yes | `postgresql://memeadmin:PASS@<rds-endpoint>:5432/memebattle` |
| `JWT_SECRET` | yes | identical on every instance |
| `S3_BUCKET` | prod | image bucket; unset = local `./uploads` |
| `SNS_TOPIC_ARN` | no | unset = notifications skipped |
| `PUBLIC_MEDIA_BASE` | dev | empty in prod; `http://localhost:5000` locally |
| `AWS_REGION` | no | default `us-east-1` |
| `DB_POOL_MAX` | no | pool size per worker, default 5 |
| `CORS_ORIGINS` | no | default `http://localhost:8080,http://127.0.0.1:8080` |

AWS credentials are never set: on EC2 the LabInstanceProfile supplies them.

## Production

```bash
gunicorn -w 2 -b 0.0.0.0:5000 app:app
```

Health check for the ALB: `GET /api/health` (no DB). `GET /api/health/db` runs `SELECT 1`.

Connections: instances x 2 workers x `DB_POOL_MAX` must stay below RDS `max_connections`.

## Files

- `app.py` routes, JSON error handlers, vote/battle logic
- `auth.py` JWT + `login_required`
- `db.py` psycopg2 pool, transaction helper
- `storage.py` magic-byte check, S3 / local save, `PUBLIC_MEDIA_BASE`
- `notify.py` best-effort SNS
