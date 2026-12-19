# Infrastructure Doc: ALB, Auto Scaling, CloudWatch, Deployment, Load Test

**Audience:** the infrastructure owner (or the AI agent working for them).
Your job: run the backend on a load-balanced, auto-scaling group of EC2 instances, connect it to the database and S3, monitor it, script deployments, prove scaling with a load test, and draw the architecture diagram.

---

## 1. Project context (shared by all roles)

**Meme Battle** is a university cloud-computing course project (AAST, Spring 25-26). Users register, log in, upload memes, vote between two memes shown side by side ("battles"), and see a weekly leaderboard. The hard problem for the demo video is **fair ranking and blocking repeat votes** (solved by database constraints, see `02-database.md`). **Your part is the "how does it scale" story**, which is a required slide and part of the demo.

**Hard constraints from the course (AWS Learner Lab sandbox):**
- Everything in **us-east-1**. Use at least 4 AWS services (we will use S3, CloudFront, EC2, ELB, RDS, plus SNS and CloudWatch).
- **IAM is read-only.** You cannot create roles or policies. Use the pre-created **LabRole** and **LabInstanceProfile** (attach LabInstanceProfile to EC2 instances so they can reach S3 and SNS without access keys).
- EC2: **max 9 concurrent t2/t3 instances in total**. RDS: PostgreSQL, burstable, no Enhanced Monitoring.
- Not available: Cognito, DynamoDB, API Gateway. SSM Session Manager is pre-configured for shell access (no SSH keys needed). KMS is list-only.
- Lab sessions are time-limited and have a spending budget: stop or scale down unused resources, and check resources are still running before recording the video.

**Architecture:**
```
Browser -> CloudFront -+-- default + /memes/*  -> S3 bucket  (website files, meme images)
                       +-- /api/*              -> Application Load Balancer -> Auto Scaling group of EC2 (Flask via gunicorn, port 5000)
                                                                                  |-> RDS PostgreSQL (private)
                                                                                  |-> S3 (uploads), SNS (email)
CloudWatch: metrics, dashboard, alarms (alarms also drive Auto Scaling)
```

**Roles:** Frontend (done, `project/frontend/`; also owns S3 + CloudFront), Backend (`01-backend.md`), Database (`02-database.md`), **Infrastructure (you)**.

---

## 2. What the application needs from the infrastructure

- The Flask app listens on **port 5000**. Health check: **`GET /api/health`** returns 200 `{"status":"ok"}` without touching the database.
- The app is **stateless**: users are authenticated by a signed JWT, so **no sticky sessions** and no shared session store are needed. Any instance can serve any request. All instances must have the **same `JWT_SECRET`**.
- Required environment variables on every instance:

| Variable | Meaning |
|---|---|
| `DATABASE_URL` | `postgresql://memeadmin:PASS@<rds-endpoint>:5432/memebattle` |
| `JWT_SECRET` | same long random string everywhere |
| `S3_BUCKET` | bucket for site + images |
| `SNS_TOPIC_ARN` | email notification topic (optional but we want it) |
| `PUBLIC_MEDIA_BASE` | **empty** in production |
| `AWS_REGION` | `us-east-1` |

- Uploads are limited to 5 MB per request. Make sure nothing in front of Flask (ALB, CloudFront) blocks 5 MB request bodies (the defaults allow it).
- `/api/login` is **CPU-heavy on purpose** (password hashing). It is the best endpoint for demonstrating Auto Scaling, because CPU rises quickly under load. Cheap read endpoints barely move CPU.

---

## 3. Deliverables

1. Security groups, ALB, target group, launch template, and Auto Scaling group working end to end.
2. Scaling policy + CloudWatch alarms + a CloudWatch dashboard.
3. SNS topic with confirmed email subscriptions (team emails) for alarms and app notifications.
4. `deploy_backend.sh` and `deploy_frontend.sh` (section 8), so deployment is one command.
5. A load-test script and a recorded proof of an extra instance appearing (section 9).
6. The architecture diagram (draw.io / diagrams.net or similar) for the slides and the video.
7. Your slides: architecture, scaling, monitoring, and the load-test result.
8. A short runbook (how to deploy, restart, view logs, scale manually).

---

## 4. Build steps (in order)

### 4.1 Network and security groups (default VPC is fine)
Create three security groups:

| SG | Inbound | Notes |
|---|---|---|
| `alb-sg` | TCP 80 from `0.0.0.0/0` | the only public entry point for the API |
| `backend-sg` | TCP 5000 **from `alb-sg` only** | EC2 instances; no SSH rule (use SSM Session Manager) |
| `rds-sg` | TCP 5432 **from `backend-sg` only** | created by the Database role; confirm it references `backend-sg` |

Give the **backend-sg id** to the Database role, because they need it for `rds-sg`.

### 4.2 S3 bucket (shared with the frontend owner)
One bucket holds the website files at the root and meme images under `memes/`. Agree the name with the frontend owner. Also create a prefix `deploy/` for backend release zips (`deploy/backend.zip`). The bucket stays **private**; CloudFront reads it via Origin Access Control (frontend owner configures that).

### 4.3 SNS topic
Create topic `meme-battle-events` (Standard). Subscribe the team's emails **and ask everyone to click the confirmation link**: unconfirmed subscriptions receive nothing. Give the topic ARN to the backend developer. Use the same or a second topic for CloudWatch alarm notifications.

### 4.4 Launch template
- AMI: latest **Amazon Linux 2023** (x86_64).
- Instance type: **`t3.small`** (better CPU-credit headroom than micro for the demo; `t3.micro` also works).
- IAM instance profile: **LabInstanceProfile**.
- Security group: `backend-sg`.
- No key pair needed (use SSM Session Manager).
- Metadata: allow IMDSv2 (default).
- **User data** (installs the app on boot, so any new instance configures itself):

```bash
#!/bin/bash
set -euxo pipefail
dnf install -y python3-pip unzip
mkdir -p /opt/memebattle && cd /opt/memebattle

# fetch the latest release from S3 (written by deploy_backend.sh)
aws s3 cp s3://BUCKET_NAME/deploy/backend.zip /tmp/backend.zip --region us-east-1
unzip -o /tmp/backend.zip -d /opt/memebattle
pip3 install -r /opt/memebattle/requirements.txt

# environment (replace placeholders; do not commit real values to git)
cat > /etc/memebattle.env <<'EOF'
DATABASE_URL=postgresql://memeadmin:DB_PASSWORD@RDS_ENDPOINT:5432/memebattle
JWT_SECRET=SAME_LONG_RANDOM_STRING_ON_ALL_INSTANCES
S3_BUCKET=BUCKET_NAME
SNS_TOPIC_ARN=arn:aws:sns:us-east-1:ACCOUNT_ID:meme-battle-events
PUBLIC_MEDIA_BASE=
AWS_REGION=us-east-1
EOF
chmod 600 /etc/memebattle.env

cat > /etc/systemd/system/memebattle.service <<'EOF'
[Unit]
Description=Meme Battle Flask API
After=network-online.target
[Service]
WorkingDirectory=/opt/memebattle
EnvironmentFile=/etc/memebattle.env
ExecStart=/usr/local/bin/gunicorn -w 2 -b 0.0.0.0:5000 app:app
Restart=always
[Install]
WantedBy=multi-user.target
EOF
systemctl daemon-reload
systemctl enable --now memebattle
```
Notes: the exact path of `gunicorn` (`which gunicorn`) and `app:app` (module:object) must match the backend developer's code; confirm with them. Secrets in user data are visible to anyone who can read the launch template; for a course project this is acceptable. If Systems Manager Parameter Store allows `GetParameter` with the lab role, you can read secrets from there instead (`aws ssm get-parameter --with-decryption`), but KMS is list-only so SecureString may fail: test before relying on it.

### 4.5 Target group and Application Load Balancer
- **Target group:** protocol HTTP, port **5000**, target type instance. Health check path **`/api/health`**, success codes 200, interval 15 s, healthy threshold 2, unhealthy threshold 3, timeout 5 s. **Stickiness off.** Deregistration delay 30 s (faster scale-in).
- **ALB:** internet-facing, **at least 2 subnets in different AZs**, security group `alb-sg`, listener **HTTP :80 -> forward to the target group**. (CloudFront will talk to the ALB over HTTP; HTTPS is terminated at CloudFront for browsers.)
- Record the **ALB DNS name** and give it to the **frontend owner**, who creates the CloudFront origin for `/api/*` (see section 7).

### 4.6 Auto Scaling group
- Launch template from 4.4, the same 2+ subnets as the ALB, attach the target group, health check type **ELB** with a grace period of **120-180 s** (the instance needs time to install and start).
- **Min 2, desired 2, max 4** (stay far below the 9-instance account limit so other instances remain possible; also see the RDS connection limit in `02-database.md`: max instances x 2 workers x pool size must stay below `max_connections`).
- **Scaling policy:** target tracking on **Average CPU utilisation = 50 %** (simple and reliable). Instance warm-up 120 s. Optionally add a second policy on `ALBRequestCountPerTarget`.
- Scale-in protection is not needed.
- If the lab blocks Auto Scaling (IAM/service-linked role errors), fall back to: two manually launched instances registered in the target group, and demonstrate scaling by launching a third one live. Note this in the slides.

### 4.7 CloudWatch
- **Dashboard** `meme-battle` with: ALB `RequestCount`, `TargetResponseTime`, `HTTPCode_Target_5XX_Count`, `HealthyHostCount`; ASG `GroupInServiceInstances`; EC2 `CPUUtilization` (per ASG); RDS `CPUUtilization`, `DatabaseConnections`, `FreeableMemory`, `CPUCreditBalance`; CloudFront requests (the CloudFront metrics live in us-east-1, which fits).
- **Alarms** (action: SNS email): high 5xx, `UnHealthyHostCount` > 0 for 2 minutes, RDS `DatabaseConnections` near the limit, RDS CPU credit balance low. The target-tracking policy creates its own CPU alarms automatically.
- Only standard metrics (no Enhanced Monitoring).

---

## 5. Requests the frontend sends (so you can verify the path end to end)

Via CloudFront domain `https://dXXXX.cloudfront.net`:

| Request | Goes to |
|---|---|
| `/`, `/battle.html`, `/css/*`, `/js/*` | S3 (cached) |
| `/memes/*.jpg` | S3 (cached for a long time) |
| `/api/register`, `/api/login`, `/api/battle`, `/api/vote`, `/api/leaderboard`, `/api/memes`, `/api/me/memes` | ALB -> Flask (**never cached**) |

The frontend sends the JWT in the `Authorization` header, so **CloudFront must forward the Authorization header to the ALB and must not cache `/api/*`**.

---

## 6. Test the stack before the frontend is connected

```bash
ALB=<alb-dns-name>
curl -i http://$ALB/api/health                         # 200
curl -s http://$ALB/api/leaderboard?week=current       # JSON
# register + login (see 01-backend.md section 10), then:
curl -s -H "Authorization: Bearer $T" http://$ALB/api/battle
```
In the ALB target group, all targets must show **healthy**. Terminate one instance from the EC2 console: the ASG must replace it, and users must see no errors (the other instance keeps serving).

---

## 7. What the frontend owner configures (so you know the boundary)

You provide the ALB DNS name; the **frontend owner** (who owns S3 and CloudFront) then sets up:
- CloudFront origin 1: the S3 bucket via **Origin Access Control**, default root object `index.html`.
- CloudFront origin 2: the ALB, origin protocol **HTTP only**.
- Behaviors: default `*` -> S3; `/memes/*` -> S3; **`/api/*` -> ALB** with cache policy **CachingDisabled**, origin request policy **AllViewerExceptHostHeader** (forwards the Authorization header, query strings, all methods: allow `GET, HEAD, OPTIONS, PUT, POST, PATCH, DELETE`).
- CloudFront caches by URL path (the `?v=N` query strings in the HTML files are ignored by the default cache policy), so **every frontend deploy must invalidate `/*`** (included in `deploy_frontend.sh`).

If the lab blocks Origin Access Control, they will use S3 static website hosting as the origin instead.

---

## 8. Deployment scripts

Run from CloudShell or any shell with lab credentials. Put them in `project/scripts/`.

**`deploy_backend.sh`**: package the Flask app, upload it to S3, and roll new instances.
```bash
#!/bin/bash
set -euo pipefail
BUCKET=${BUCKET:?set BUCKET}
ASG=${ASG:-meme-battle-asg}
cd "$(dirname "$0")/../backend"
rm -f /tmp/backend.zip
zip -r /tmp/backend.zip . -x '*.pyc' '__pycache__/*' 'uploads/*' '.env' 'venv/*'
aws s3 cp /tmp/backend.zip s3://$BUCKET/deploy/backend.zip --region us-east-1
# replace instances one batch at a time so the site stays up
aws autoscaling start-instance-refresh --auto-scaling-group-name "$ASG" --region us-east-1 \
  --preferences '{"MinHealthyPercentage":50,"InstanceWarmup":120}'
echo "Instance refresh started. Watch: aws autoscaling describe-instance-refreshes --auto-scaling-group-name $ASG"
```

**`deploy_frontend.sh`**: build nothing (plain files), upload, invalidate.
```bash
#!/bin/bash
set -euo pipefail
BUCKET=${BUCKET:?set BUCKET}
DIST=${DIST:?set CloudFront distribution id}
cd "$(dirname "$0")/../frontend"
# production must NOT use the fake backend
grep -q "USE_MOCK: false" js/config.js || { echo "Set USE_MOCK: false in js/config.js first"; exit 1; }
aws s3 sync . s3://$BUCKET/ --delete --exclude "README.md" --exclude "memes/*" --region us-east-1
aws cloudfront create-invalidation --distribution-id "$DIST" --paths "/*"
```
`--exclude "memes/*"` matters: **`--delete` would otherwise remove uploaded and seeded images** from the same bucket. Double-check this before the first run.

---

## 9. Load test (proof that it scales)

Goal: show the instance count rising from 2 to 3-4 while the test runs, then falling back afterwards. Record the CloudWatch dashboard and the EC2/ASG instance list for the video.

- Tool: `hey`, `ab` (ApacheBench), or k6/Locust, run from CloudShell or a separate small EC2 instance (not from the backend group).
- Target: the **ALB DNS name directly** for the backend test (avoids CloudFront limits), and optionally CloudFront afterwards.
- Best endpoint: **`POST /api/login`** with the demo user (CPU-heavy hashing). Example:
  ```bash
  hey -z 5m -c 40 -m POST -H "Content-Type: application/json" \
      -d '{"username":"demo1","password":"PASSWORD"}' http://$ALB/api/login
  ```
- Also run a realistic mix: `GET /api/leaderboard`, and a script that logs in once and loops `GET /api/battle` + `POST /api/vote` with the token.
- Expected sequence (state it in the slides): CPU rises above 50 % -> alarm fires -> ASG launches an instance -> it passes health checks and joins the target group -> request latency drops -> after load stops and cool-down passes, the ASG scales back in.
- Watch RDS `DatabaseConnections` and `CPUCreditBalance` during the test. The database is the expected bottleneck: say so honestly in the slides ("the single database is the main limit").
- Note: `t3` instances are burstable; a long test can exhaust CPU credits and distort results. Use `t3.small` and keep the test to 5-10 minutes.
- Keep a 2-minute screen recording of the scale-out as a backup for the demo video.

---

## 10. Architecture diagram

Draw it with draw.io (diagrams.net), export PNG, and save to `project/diagram/`. It must show: browser, CloudFront (two origins), S3, ALB (2 AZs), Auto Scaling group of EC2, RDS, SNS (email), CloudWatch (alarms -> scaling), and the numbered flow:
1. browser -> CloudFront; 2. static files from S3; 3. `/api/*` to ALB; 4. ALB -> EC2; 5. EC2 -> RDS (votes, users); 6. EC2 -> S3 (uploads); 7. EC2 -> SNS -> email; 8. CloudWatch alarms -> Auto Scaling.
Also mark the "fair voting" point: the database unique constraints reject repeat votes.

---

## 11. Acceptance checklist

- [ ] ALB target group shows all targets **healthy**.
- [ ] `curl http://<alb>/api/health` returns 200; the app works through `https://<cloudfront>/api/...` with the Authorization header (test `/api/battle` with a token).
- [ ] Terminating one instance: ASG replaces it automatically; the site stays up.
- [ ] RDS is not publicly accessible; only `backend-sg` can reach 5432.
- [ ] Load test makes the ASG scale out (screenshot/recording) and back in.
- [ ] CloudWatch dashboard and at least one alarm with an email notification (SNS subscription confirmed).
- [ ] `deploy_backend.sh` and `deploy_frontend.sh` work from a clean shell; frontend deploy does **not** delete `memes/*`.
- [ ] Architecture diagram exported.
- [ ] All resources are in **us-east-1**; total EC2 instances never exceed 9.

---

## 12. Handoffs

| You give | To |
|---|---|
| `backend-sg` id | Database role (for `rds-sg`) |
| ALB DNS name | Frontend owner (CloudFront `/api/*` origin) |
| SNS topic ARN | Backend developer |
| Deploy scripts, env var list, restart/log instructions | whole team |

| You need | From |
|---|---|
| Final backend code, `requirements.txt`, gunicorn module name (`app:app`), confirmation of port 5000 and `/api/health` | Backend |
| RDS endpoint, DB name, user/password, `max_connections` | Database |
| S3 bucket name, CloudFront distribution id | Frontend owner |

## 13. Common mistakes to avoid

- Allowing SSH or 5000 from `0.0.0.0/0`; the backend SG should accept traffic **only from the ALB SG**.
- Forgetting the ASG health-check grace period (instances killed while still installing).
- Different `JWT_SECRET` values on different instances (users get random 401 errors).
- Enabling stickiness or caching `/api/*`.
- `aws s3 sync --delete` deleting the `memes/` images.
- Letting the ASG max exceed what RDS connections allow.
- Forgetting that unconfirmed SNS email subscriptions deliver nothing.
- Recording the demo after the lab session expired or resources were stopped.
