# Database runbook — Movie Trivia Battle (RDS PostgreSQL)

Placeholders: `<rds-endpoint>`, `<ec2-sg-id>`, `<rds-sg-id>`. Never commit real values or the password.
Log every AWS step as a row in the Obsidian `DB Log.md` Runbook table.

## 0. Before anything
- [ ] Learner Lab: **Start Lab**, wait for the green dot, open **AWS**, region **us-east-1**. Check the budget.
- [ ] Get from Infrastructure: `ec2-sg` and `rds-sg` ids (they create both; `rds-sg` = TCP 5432 **from `ec2-sg` only**, by SG id, never an IP / 0.0.0.0/0).
- [ ] Get from Infrastructure: an EC2 reachable via **SSM Session Manager** (Amazon Linux 2023, `LabInstanceProfile`, SG `ec2-sg`), or use one from the ASG.

## 1. Create RDS (RDS → Create database → Standard create)
| Setting | Value |
|---|---|
| Engine | PostgreSQL 16.x |
| Template | **Dev/Test**, Single-AZ (no Multi-AZ) |
| Identifier | `trivia-db` |
| Master user | `trivia`, self-managed strong password (not Secrets Manager) |
| Class | `db.t3.micro` (burstable; `db.t3.small` only if the load test shows limits) |
| Storage | gp2, 20 GB, **storage autoscaling OFF** |
| Connectivity | default VPC · **Public access: No** · existing SG **`rds-sg` only** (remove `default`) |
| Additional | Initial DB name **`trivia`** · backups 1 day · **Enhanced Monitoring OFF** · Performance Insights off · no log exports |

About 10 minutes. Copy the endpoint (Connectivity tab) into your password manager, not into git or the vault.

## 2. Shell on the EC2 (SSM, no SSH)
EC2 → instance → **Connect → Session Manager**:
```bash
sudo dnf install -y postgresql16 python3-pip git          # v16 client: pg_dump refuses to dump a newer server
export PGHOST=<rds-endpoint> PGPORT=5432 PGDATABASE=trivia PGUSER=trivia PGSSLMODE=require
read -s PGPASSWORD; export PGPASSWORD                     # typed, not echoed, not saved
export DATABASE_URL="postgresql://trivia:${PGPASSWORD}@${PGHOST}:5432/trivia?sslmode=require"
psql -c 'select version();' -c 'show max_connections;' -c 'show jit;'
git clone <team-repo-url> repo && cd repo                 # or: aws s3 cp s3://<bucket>/private/database/ database/ --recursive
```
`max_connections` → send to Backend + Infrastructure. Budget: ASG max 4 × 2 gunicorn workers × pool 5 = **40**, must stay below `max_connections − 10`.

## 3. Schema + questions
```bash
psql -v ON_ERROR_STOP=1 -f database/schema.sql
pip3 install --user -r database/requirements.txt
python3 database/import_questions.py                      # ~1–2 min (6 s between requests)
# if opentdb.com is blocked from EC2:  psql -v ON_ERROR_STOP=1 -f database/seed/questions.sql
psql -f database/checks.sql
psql -v ON_ERROR_STOP=1 -f database/acceptance_tests.sql
```

## 4. Safety-net dump (once, after the first good import, locally or on EC2)
```bash
pg_dump --data-only --table=questions --column-inserts "$DATABASE_URL" > database/seed/questions.sql
```
Commit `seed/questions.sql` (it has no secrets).

## 5. Load test data + EXPLAIN (for the scaling slide)
```bash
psql -v ON_ERROR_STOP=1 -f database/test_data.sql
psql -v ON_ERROR_STOP=1 -f database/explain.sql > explain_output.txt 2>&1
psql -v ON_ERROR_STOP=1 -f database/test_data_cleanup.sql   # ⚠️ deletes all test_ users/games — before the demo
```
Copy the execution times into the RDS column of `queries.md`.

## 6. Demo data (optional, for the video)
```bash
psql -v ON_ERROR_STOP=1 -f database/seed/demo_players.sql
```
Real demo accounts are registered through the API.

## 7. After the import
- Terminate any extra EC2 that was only for the import (9-instance limit, budget).
- Race-condition demo (two SSM terminals, same game/position): both run the `FOR UPDATE` + `WHERE answered_at IS NULL` transaction from `queries.md`; the second waits, then updates 0 rows.
