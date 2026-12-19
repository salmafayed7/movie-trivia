# Database runbook — Sat 2026-12-19

Placeholders: `<rds-endpoint>`, `<backend-sg-id>`, `<rds-sg-id>`, `<alb-sg-id>`, `<bucket>`. Never commit the real values or the password.
Log each AWS step as a row in Obsidian `DB Log.md`.

## 0. At the meetup (5 min, decisions)
- [ ] Which teammate's Learner Lab account hosts everything? Everything goes in one account, us-east-1, default VPC.
- [ ] S3 bucket name (from Frontend).
- [ ] Tell Infra: "I'm creating `backend-sg` now. Use it in the launch template."
- [ ] Start the lab: Learner Lab → **Start Lab** → wait for the green dot → **AWS**. Check that the region is **us-east-1**.

## 1. Security groups (EC2 → Security Groups → Create)
| SG | Inbound | Outbound |
|---|---|---|
| `backend-sg` | TCP 5000 from `<alb-sg-id>` (leave empty if `alb-sg` doesn't exist yet; Infra adds it) | default |
| `rds-sg` | TCP 5432, source = **`<backend-sg-id>`** (security group, NOT an IP or 0.0.0.0/0) | default |

## 2. RDS (RDS → Create database → Standard create)
| Setting                | Value                                                                                                                                      |     |
| ---------------------- | ------------------------------------------------------------------------------------------------------------------------------------------ | --- |
| Engine                 | PostgreSQL 16.x                                                                                                                            |     |
| Template               | Free tier (or Dev/Test, Single-AZ)                                                                                                         |     |
| DB instance identifier | `memebattle-db`                                                                                                                            |     |
| Master username        | `memeadmin` · password: self-managed, keep it in a password manager (NOT Secrets Manager)                                                  |     |
| Class                  | db.t3.micro (burstable)                                                                                                                    |     |
| Storage                | gp2, 20 GB, **storage autoscaling OFF**                                                                                                    |     |
| Connectivity           | don't connect to an EC2 compute resource · default VPC · **Public access: No** · existing SG: **`rds-sg` only** (remove `default`)         |     |
| Additional config      | Initial database name: **`memebattle`** · backup retention 1 day · **Enhanced Monitoring OFF** · Performance Insights OFF · no log exports |     |
It takes about 10 minutes. Meanwhile, do step 3.

## 3. Admin EC2 for psql (no SSH, via SSM)
- Launch an instance named `db-admin`: Amazon Linux 2023, t3.micro, **no key pair**, SG **`backend-sg`**, IAM instance profile **`LabInstanceProfile`**. If the backend ASG instances already exist, you can use one of them instead.
- Connect: EC2 → instance → **Connect → Session Manager**.
```bash
sudo dnf install -y postgresql15          # psql client (works fine against PG16)
export PGHOST=<rds-endpoint> PGPORT=5432 PGDATABASE=memebattle PGUSER=memeadmin PGSSLMODE=require
read -s PGPASSWORD; export PGPASSWORD     # type the password; it's not echoed and not saved
psql -c 'select version();'
```
Get the SQL files onto the instance, either way:
- `aws s3 cp s3://<bucket>/db-tmp/ . --recursive` (upload them from your laptop first, then delete them from S3), or
- `cat > schema.sql <<'EOF'` … paste … `EOF`

## 4. Database setup (in the SSM session)
```bash
psql -v ON_ERROR_STOP=1 -f schema.sql                 # creates tables, indexes, constraints (idempotent)
psql -v ON_ERROR_STOP=1 -f acceptance_tests.sql       # all PASS lines, changes rolled back
psql -c 'SHOW max_connections;'                       # write it in DB Log + the backend handoff
psql -c "INSERT INTO users (username,email,password_hash) VALUES ('memebot','memebot@example.com','!disabled') ON CONFLICT DO NOTHING;"
psql -tAc "SELECT id FROM users WHERE username='memebot';"   # -> <memebot-id>
```
Seed memes, **ONCE ONLY** (needs the bucket name, run where the script and the AWS credentials are):
```bash
python seed_memes.py publish --dir candidates --bucket <bucket> --uploader-id <memebot-id>   # AFTER the memes were reviewed, see project/seed/README.md
psql -v ON_ERROR_STOP=1 -f seed_memes.sql
psql -c "SELECT count(*) FROM memes;"                 # ~30
```

## 5. Performance evidence
```bash
psql -v ON_ERROR_STOP=1 -f test_data.sql                      # 50 users / 200 memes / ~5.7k votes
psql -v ON_ERROR_STOP=1 -f explain.sql > explain_output.txt 2>&1
grep -E "===|Execution Time|Index" explain_output.txt          # copy into queries.md + the slide
psql -v ON_ERROR_STOP=1 -f test_data_cleanup.sql              # ⚠️ deletes all test_ rows. Run BEFORE recording the demo.
```

## 6. Network acceptance test
- Laptop: `nc -vz -w 5 <rds-endpoint> 5432` → must **time out** (the endpoint resolves to a private 172.31.x.x address).
- db-admin (in `backend-sg`): `psql -c 'select 1'` → works.
- Then **terminate `db-admin`** (it counts toward the 9-instance limit).

## 7. Handoffs (send in the group chat; send the password in a private DM)
**To Backend:**
> DB ready. `DATABASE_URL=postgresql://memeadmin:<PASSWORD>@<rds-endpoint>:5432/memebattle` (password in DM). Schema = 02-database.md §4, applied. `max_connections` = <N>. Use `ThreadedConnectionPool(minconn=1, maxconn=5)` per gunicorn worker: 4 instances × 2 workers × 5 = 40 ≤ <N> − 10. Map psycopg2 `UniqueViolation` (23505) on the vote INSERT to HTTP 409. Queries in `queries.md`. Please register demo1 and demo2 through the API.

**To Infrastructure:**
> `rds-sg` = <rds-sg-id> (5432 from `backend-sg` only). `backend-sg` = <backend-sg-id>, please use it in the launch template. Keep ASG max at 4 (connection budget). Dashboard: RDS `CPUUtilization`, `DatabaseConnections`, `FreeableMemory`, `CPUCreditBalance`. Alarms: `DatabaseConnections` > 0.8 × <N>, `CPUCreditBalance` < 20.

## Lab reminders
- Lab sessions expire after a few hours. Before each step, check that the lab is running and the RDS status is **Available**.
- Before the video: make sure the lab is running and RDS is available, and that `test_data_cleanup.sql` has been run.
