# Meme Battle: Frontend

Plain HTML, CSS and JavaScript. No build step. Hosted on S3 and served through CloudFront.

## Run locally (demo mode, no backend needed)

```
cd project/frontend
python -m http.server 8080
```

Open http://localhost:8080. `js/config.js` has `USE_MOCK: true`, so a fake backend
(`js/mock.js`, data in localStorage) answers every call exactly like the real API.
Demo login: `memelord` / `password`, or register a new user.
To reset the fake data, run `MockAPI.reset()` in the browser console.

## Switch to the real backend

In `js/config.js`:
- set `USE_MOCK: false`
- keep `API_BASE: '/api'` in production (CloudFront routes `/api/*` to the load balancer)
- for local Flask testing use `API_BASE: 'http://localhost:5000/api'` (Flask needs `flask-cors`)

## API contract

All paths start with `/api`. JSON bodies except the upload. Auth is a JWT in
`Authorization: Bearer <token>`. Errors look like `{"error": "message"}`.

| Endpoint | Request | Success | Errors |
|---|---|---|---|
| `POST /register` | `{username, email, password}` | `201 {token, user:{id, username}}` | 409 taken, 400 invalid |
| `POST /login` | `{username, password}` | `200 {token, user:{id, username}}` | 401 |
| `GET /battle` | none | `200 {battle_id, a:{id,url,caption}, b:{id,url,caption}}` | 404 no pair available |
| `POST /vote` | `{battle_id, winner_id}` | `200 {ok:true}` | 409 repeat vote, 403 own meme |
| `GET /leaderboard?week=current` | none | `200 {week_start, week_end, memes:[{id,url,caption,votes,rank,uploader}]}` | |
| `POST /memes` | multipart `file` + `caption` | `201 {id,url,caption}` | 413 over 5 MB, 415 wrong type |
| `GET /me/memes` | none | `200 [{id,url,caption,votes}]` | |

## Files

| File | Purpose |
|---|---|
| `login.html`, `js/login.js` | Login and register |
| `battle.html`, `js/battle.js` | Two memes, click or press 1/2 to vote |
| `upload.html`, `js/upload.js` | Pick image, validate, caption, upload |
| `leaderboard.html`, `js/leaderboard.js` | Weekly winner and ranking |
| `mine.html`, `js/mine.js` | The user's uploads |
| `js/api.js` | Real API client (fetch) |
| `js/mock.js` | Fake backend for development and demos |
| `js/common.js` | DOM helper, toasts, nav, auth guard |

All user text is rendered with `textContent` (never `innerHTML`), which protects the
token in localStorage from XSS via captions or usernames.

## Deploy to S3 and CloudFront (us-east-1)

1. Set `USE_MOCK: false` in `js/config.js`.
2. Create an S3 bucket in us-east-1 and upload the contents of this folder (keep the `css/` and `js/` folders).
3. Create a CloudFront distribution:
   - Default behaviour: origin = the S3 bucket. Use an Origin Access Control so the bucket stays private, and set the default root object to `index.html`.
   - Second behaviour: path `/api/*`, origin = the Application Load Balancer. Allow all HTTP methods, forward the `Authorization` header, and disable caching for this behaviour.
4. After changing files, invalidate `/*` in CloudFront.
5. Open the CloudFront domain, register, and test a vote end to end.

If the Learner Lab blocks Origin Access Control, make the bucket serve static website
hosting and use that website endpoint as the CloudFront origin.
