# Seeding sample memes

`seed_memes.py` downloads real memes (r/memes, via the free meme-api.com, no key; NSFW/spoilers skipped), stores them in S3,
and writes `seed_memes.sql` so the database has starter content for battles and the leaderboard.
Run it once, after the S3 bucket exists and the `memes` table has been created.

## Steps (AWS CloudShell, us-east-1)

1. Open CloudShell and upload `seed_memes.py` (Actions menu, Upload file).
2. Run:
   ```
   python3 seed_memes.py --bucket YOUR-BUCKET-NAME --count 30
   ```
3. Download `seed_memes.sql` from CloudShell and give it to the database person to run against RDS.
   (CloudShell cannot reach RDS by default.) For PostgreSQL: `psql -h <rds-endpoint> -U <user> -d <db> -f seed_memes.sql`.
4. In CloudFront add a behaviour: path `/memes/*`, origin = the S3 bucket (private, via Origin Access Control).
   Stored URLs look like `/memes/reddit_abc123.png`, so they load through the same domain as the site.
   (If you used `infra/setup_frontend.sh`, the default S3 behaviour already serves `/memes/*`.)

## Dry run (no AWS)

```
python seed_memes.py --local-dir ./out --count 5
```

## Things to agree with the team

- **Column names.** The SQL assumes `memes(caption, url, uploader_id)`. Edit the script (or the SQL) if the schema differs. Use `--table` for a different table name.
- **Uploader.** `--uploader-id` (default 1) must be a real `users.id`, for example a "memebot" user created first.
- **Same prefix for user uploads.** Flask should save uploads to the same bucket under `memes/` and store `/memes/<file>` in RDS, so seeded and uploaded memes behave the same.
- **Run it once.** Running again inserts duplicates.
- The memes are user-posted Reddit content: say on a slide that they are sample content, and glance at the captions before recording the demo.
