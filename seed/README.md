# Seeding sample memes (with a human review step)

`seed_memes.py` collects real memes from r/wholesomememes, r/ProgrammerHumor, r/memes and r/AdviceAnimals through the free
`meme-api.com` (no key). The content is user-posted, so **nothing is published until a person has reviewed it**.

## 1. Fetch candidates (your laptop, needs internet)

```
python seed_memes.py fetch --count 40 --dir candidates
```

Automatic filters (they reduce the work, they do not replace your eyes):
- NSFW and spoiler posts, non-images, files over 5 MB
- titles containing profanity / adult / violent words (list at the top of the script; add more with `--block word1,word2`)
- text *inside* the image is read with Tesseract OCR (if `tesseract` is installed) and flagged the same way
- optional `--moderate`: AWS Rekognition image moderation (needs AWS credentials, e.g. CloudShell; untested)

## 2. Review

Open `candidates/review.html` in a browser (double-click it). Untick anything inappropriate, political, offensive or
not funny; auto-flagged memes start unticked. Click **Download approved.json** and save it inside `candidates/`.

## 3. Publish only the approved memes

Local development (copies images to the backend's upload folder):
```
python seed_memes.py publish --dir candidates --local-dir ../backend/uploads --uploader-id <memebot-id>
docker exec -i memebattle-pg psql -U postgres -d memebattle < seed_memes.sql
```

AWS (CloudShell, us-east-1): upload `seed_memes.py` and the whole `candidates/` folder, then:
```
python3 seed_memes.py publish --dir candidates --bucket YOUR-BUCKET --uploader-id <memebot-id>
```
Give the generated `seed_memes.sql` to the database person: `psql -f seed_memes.sql` against RDS (CloudShell cannot reach RDS).
Stored URLs look like `/memes/reddit_abc123.png`. With `infra/setup_frontend.sh` the default CloudFront behaviour already serves `/memes/*`.

`publish` refuses to run without `approved.json` (`--approve-all` exists but skips the review: do not use it for the demo).

## Notes

- **Run publish once.** Running it again inserts duplicates.
- `--uploader-id` must be a real `users.id`: the "memebot" user (see `db/RUNBOOK.md`).
- Run `fetch` ahead of time and keep `candidates/` (it is gitignored): the API is a free third-party service and may be down on demo day.
- Say on a slide that the memes are sample content from Reddit.
