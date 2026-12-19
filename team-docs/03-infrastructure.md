# Infrastructure Doc: AWS Deployment for Movie Trivia Battle

**Audience:** the infrastructure developer (or the AI agent working for them).
**Read this fully before creating anything in AWS.** Your job: create the AWS environment, deploy the backend and frontend, make it scale, monitor it, load test it, and draw the architecture diagram. Prefer **scripts or CloudFormation** over console clicking, so the whole setup can be rebuilt if the lab resets.

---

## 1. Project context (shared by all roles)

**Movie Trivia Battle** is a university cloud-computing course project (AAST, Spring 25-26). Users register, log in, and play a **game** of 10 movie trivia questions against a timer. Faster correct answers score more. A weekly leaderboard ranks each player's best game. The hard problem in our demo video is **fair scoring and cheat prevention**.

**Questions come from the free Open Trivia Database** (https://opentdb.com, category *Entertainment: Film*), imported once into RDS by the Database role. The running app never calls the external API.

**Course constraints (AWS Learner Lab):**
- Everything in **us-east-1**; other regions give access errors.
- At least 4 AWS services (we use 7: S3, CloudFront, EC2 + Auto Scaling, ALB, RDS, SNS, CloudWatch).
- IAM is read-only: **you cannot create roles**. Use the pre-created **LabRole** (for services) and **LabInstanceProfile** (for EC2). Never put AWS keys in code.
- EC2: max **9** concurrent t2/t3 instances. RDS: PostgreSQL, burstable, max 100 GB gp2, no Enhanced Monitoring.
- Not available: Cognito, DynamoDB, API Gateway, WebSockets. Route 53 domain registration is not available (we use the CloudFront domain).
- Lab sessions end and credentials expire. Plan for **rebuilding** and for the lab **budget**.

**Architecture:**
```
Browser -> CloudFront -+-> S3                 (static website, default behaviour /)
                       +-> ALB -> EC2 (Flask + gunicorn, Auto Scaling group, port 5000) -> RDS PostgreSQL   (/api/*)
                                        |-> SNS (email notifications)
CloudWatch: metrics, alarms, dashboard for everything above
```
**Roles:** Backend (`01-backend.md`), Database (`02-database.md`), Infrastructure (you, `03-infrastructure.md`), Frontend (`04-frontend.md`).

---

## 2. Build order (do it in this order)

| # | Create | Notes |
|---|---|---|
| 1 | Security groups | see section 3 |
| 2 | RDS PostgreSQL | **Database role** creates it, you provide the security group |
| 3 | S3 bucket(s) | section 4 |
| 4 | SNS topic + email subscriptions | section 8 |
| 5 | Launch template + Target group + ALB + Auto Scaling group | sections 5-6 |
| 6 | CloudFront distribution (2 origins) | section 7 |
| 7 | CloudWatch dashboard + alarms | section 9 |
| 8 | Load test + diagram | sections 10-11 |

Use **tags** `Project=trivia` on everything, so you can find and delete it all at the end.

---

## 3. Security groups (least privilege)

| Group | Inbound | Why |
|---|---|---|
| `alb-sg` | TCP 80 from `0.0.0.0/0` | public entrance (CloudFront reaches the ALB over the internet) |
| `ec2-sg` | TCP 5000 **from `alb-sg` only** | only the load balancer talks to Flask |
| `rds-sg` | TCP 5432 **from `ec2-sg` only** | only the app talks to the database |

No SSH. Use **SSM Session Manager** (pre-configured in the lab) when you need a shell on an instance.

---

## 4. S3

Two prefixes in one bucket (or two buckets, your choice):

| Key | Content |
|---|---|
| `site/` | the frontend files (`index.html`, `css/`, `js/`...) , served by CloudFront |
| `deploy/` | `backend.zip` and `backend.env` (private), downloaded by new EC2 instances at boot |

- Bucket name example: `trivia-site-<random digits>` in us-east-1. **Block all public access** (CloudFront reads it with Origin Access Control).
- If Origin Access Control cannot be created in the lab, fall back to S3 static website hosting with public read **only for `site/*`**, and keep `deploy/*` private. Never make `deploy/` public.
- `backend.env` contains secrets (DB password, JWT secret): private, never commit it to Git.

---

## 5. Backend on EC2 (Launch Template)

**Launch template**
- AMI: Amazon Linux 2023, type `t3.micro`, **IAM instance profile `LabInstanceProfile`** (gives S3, SNS and SSM access with no keys).
- Security group: `ec2-sg`. No key pair needed (SSM).
- **User data** (outline, you write the real script):
  1. `dnf install -y python3-pip` (and any system packages `psycopg2-binary` needs).
  2. Download `s3://<bucket>/deploy/backend.zip` and `deploy/backend.env`, unzip to `/opt/trivia`.
  3. `python3 -m venv /opt/trivia/venv && /opt/trivia/venv/bin/pip install -r requirements.txt`.
  4. Install a systemd unit `trivia.service`: `EnvironmentFile=/opt/trivia/backend.env`, `ExecStart=/opt/trivia/venv/bin/gunicorn -w 2 -b 0.0.0.0:5000 app:app`, `Restart=always`.
  5. `systemctl enable --now trivia`.
- `backend.env` has: `DATABASE_URL`, `JWT_SECRET` (**the same on every instance**), `SNS_TOPIC_ARN`, `AWS_REGION=us-east-1`.

**Deploy script `deploy.sh`:** zip `backend/`, upload to `s3://<bucket>/deploy/backend.zip`, then run an **Auto Scaling instance refresh** so new instances pick up the new code. Keep it one command.

---

## 6. Load balancer and Auto Scaling

**Target group:** HTTP, port **5000**, health check path **`/api/health`** (it does not touch the database), healthy threshold 2, interval 15 s.
**ALB:** internet-facing, 2+ subnets in different AZs, listener HTTP 80 -> target group, security group `alb-sg`.
**Auto Scaling group:**
- Min **2**, desired 2, max **4** (stay well below the 9-instance lab limit, other teammates also use EC2).
- Attach to the target group, health check type **ELB**, grace period **120 s**.
- **Target tracking policy:** average CPU 50%. (Login hashing is CPU-heavy, so a load test on `POST /api/login` triggers it quickly.)
- Scale-in protection not needed.

Sanity check: stop one instance; the ALB must keep serving and the ASG must replace it. This is a great moment for the demo video.

**Connection budget:** tell the Backend and Database roles the final maximum, so `max instances (4) x gunicorn workers (2) x pool max (5) = 40` stays below RDS `max_connections`.

---

## 7. CloudFront (one domain for everything)

One distribution, **two origins**, no custom domain:

| Behaviour | Origin | Cache policy | Methods |
|---|---|---|---|
| Default `*` | S3 (`site/` as origin path, via OAC) | CachingOptimized | GET, HEAD |
| `/api/*` | ALB DNS name, **HTTP only** | **CachingDisabled** | all methods (GET, POST, PUT, DELETE, OPTIONS, PATCH, HEAD) |

For `/api/*`: origin request policy **AllViewer** (or at least forward `Authorization`, `Content-Type`). Without this the login token never reaches Flask.
- Default root object: `index.html`. Viewer protocol: redirect HTTP to HTTPS.
- Do **not** add custom error responses (403/404 -> `/index.html`). The site has several real pages, and such a rule would also hide real API 404s.
- After each frontend deploy: create an **invalidation** for `/*` (script it: `deploy_frontend.sh` = `aws s3 sync` + invalidation).
- The CloudFront domain `dxxxx.cloudfront.net` is the **final site URL**. Give it to the Frontend role.

---

## 8. SNS (email notifications)

- Create topic `trivia-events` (standard). Give the **ARN** to the Backend role and put it in `backend.env`.
- Add **email subscriptions** for each team member and the instructor. **Each address must click the confirmation link** in the email once, before it receives anything. Do this early, confirmation emails sometimes land in spam.
- A topic emails every subscriber, so the messages are broadcast events (new player, new weekly leader, weekly winner), not per-player emails.
- Test: publish a test message from CloudShell or the console.

---

## 9. CloudWatch

- **Dashboard `trivia`:** ALB request count and 5xx, target response time, ASG instance count, EC2 CPU (average), RDS CPU and connections, RDS free storage.
- **Alarms:** ALB 5xx > 5 in 5 min -> SNS topic; RDS CPU > 80% -> SNS topic. (The ASG target-tracking policy creates its own CPU alarms automatically.)
- Optional: have gunicorn/Flask logs shipped to CloudWatch Logs if the lab allows the agent. If not, use SSM Session Manager and `journalctl -u trivia` when debugging.
- Remember: RDS **Enhanced Monitoring is blocked**; standard metrics only.

---

## 10. Load test (for "how the system scales")

1. Tool: `hey` (`hey -z 3m -c 50 -m POST -H "Content-Type: application/json" -d '{"username":"loadtest","password":"wrong"}' https://<cloudfront>/api/login`) or `locust`. Wrong-password logins still run the hash, so they burn CPU safely. Also test `GET /api/leaderboard`.
2. Create a test user first. Run the test from your laptop (or CloudShell).
3. Watch the CloudWatch dashboard: CPU rises, an alarm fires, the ASG adds instances (2 -> 3 -> 4), the ALB spreads traffic. Take screenshots and note the timing; record the scale-out for the demo.
4. After the test, scale-in happens after the cooldown. Show that too.
5. Check RDS connections did not exceed the limit.

---

## 11. Architecture diagram (for the slides and video)

Draw it once, clearly: Browser -> CloudFront -> (S3 | ALB -> ASG of EC2 -> RDS), plus SNS and CloudWatch, with the region `us-east-1` and the VPC / subnets / security groups shown. diagrams.net (draw.io) has AWS icons. Export a PNG and give it to everyone for their slides.

---

## 12. Handoffs and dependencies

| You need | From | When |
|---|---|---|
| `backend/` folder, `requirements.txt`, env var list, start command, `/api/health` | Backend | when it runs locally |
| RDS endpoint, DB name, user, password, `max_connections` | Database | when RDS exists |
| `index.html` + `css/` + `js/` | Frontend | when the mock-mode site works |

| You give | To |
|---|---|
| Security group names, ALB DNS, SNS ARN, S3 bucket name | Backend, Database |
| CloudFront domain (the site URL) | everyone, esp. Frontend |
| `deploy.sh`, `deploy_frontend.sh`, `teardown.sh` | the whole team |
| An EC2 instance reachable via SSM (to run the question import) | Database |

## 13. Budget, lab sessions and clean-up

- The Learner Lab has a **budget**. ALB, RDS and running EC2 cost money while the lab is on. Check the budget display regularly.
- Credentials expire every session; re-copy them from the lab page and keep them only in `~/.aws/credentials`, never in Git or chat.
- **`teardown.sh`:** delete everything tagged `Project=trivia` (CloudFront distribution first and disable it, ASG, ALB, target group, RDS without final snapshot, S3 bucket, SNS topic). Run it after the demo and grading.
- Keep a **CloudFormation template or script set** in Git, so a reset lab can be rebuilt in about 30 minutes.

## 14. Common mistakes to avoid

- Creating anything outside us-east-1.
- Putting AWS keys, DB passwords or `JWT_SECRET` in user data, Git, or chat. Use `backend.env` in the private S3 prefix.
- A different `JWT_SECRET` on different instances (users get random 401s).
- Health check on a path that needs the database or a token.
- Not forwarding `Authorization` to the ALB through CloudFront.
- Caching `/api/*` responses in CloudFront.
- Leaving things running (budget) or forgetting to confirm SNS subscriptions before the demo.
- Max instances too high (the lab limit is 9 for the whole account).
