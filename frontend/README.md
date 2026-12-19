# Movie Trivia Battle: frontend

Plain HTML/CSS/JS, no build step, no framework. Built against `04-frontend.md` and the API contract in `01-backend.md`.

## Run locally

```
cd frontend
python -m http.server 8080
```
Open http://localhost:8080. It starts in **demo mode** (`USE_MOCK: true` in `js/config.js`): a fake backend in `js/mock.js` implements the whole contract in the browser, so no server is needed. Demo login: `demo` / `password`, or register.

## Switch to the real backend

Edit `js/config.js`:

| Where | `USE_MOCK` | `API_BASE` |
|---|---|---|
| Local, Flask on port 5000 | `false` | `'http://localhost:5000/api'` |
| Production (CloudFront) | `false` | `'/api'` |

(The backend allows CORS from `http://localhost:8080` only, so serve the site on port 8080.)

## Files

| File | Purpose |
|---|---|
| `index.html` + `js/login.js` | login / register (tabs, show-password button) |
| `home.html` + `js/home.js` | welcome, difficulty (Mixed/Easy/Medium/Hard, each with its leaderboard weight), Start game, best score |
| `play.html` + `js/play.js` | the game: question, 4 options (click or keys 1-4), countdown, feedback |
| `result.html` + `js/result.js` | score, correct count, personal-best badge, week rank, answer review |
| `leaderboard.html` + `js/leaderboard.js` | weekly winner banner + table of weighted scores (easy x1, medium x1.5, hard x2, mixed x1.5), own row highlighted, refresh every 30 s |
| `profile.html` + `js/profile.js` | games played, best score, accuracy, last 10 games with a level badge |
| `js/api.js` | `api(method, path, body)`: base URL, Bearer token, JSON errors, 401 handling; `API.*` helpers |
| `js/mock.js`, `js/mock-questions.json` | fake backend + 60 sample questions (20 per difficulty) taken from the team's movie-picks questions |
| `js/common.js` | DOM helper (`UI.el`, text only), toast, top nav (bottom tab bar on phones), logo dots, star rating, helpers |
| `css/style.css` | Letterboxd-style theme (slate background, orange/green/blue dots, serif headings, green buttons and stars), phone-first responsive rules |

## Behaviours worth knowing

- **The server decides the time and the score.** The countdown is display only (`seconds_left` from the server). The page only sends `answer: null` when the display reaches 0. A refresh calls `/question` again and the timer continues.
- **Double click / two tabs:** only one answer is sent; a `409` on `/answer` just loads the next question.
- **401 on a protected call** clears the token and goes to `index.html` (not for `/login` and `/register`, which show their message).
- **Errors:** the `error` string from the API is shown as is.
- **All API text** (questions, answers, usernames) is inserted with `textContent`, never `innerHTML`.
- The footer on every page says the questions are about our favourite movies and written for this project (the game no longer uses Open Trivia DB, so no CC BY-SA attribution is needed).
- Token and user are stored in `localStorage` as `token` and `user`. The mock keeps its data in `tb_mock`.
- Mock extras: five fake players fill the leaderboard. With fewer than 10 questions for a difficulty the mock returns `503 Not enough questions yet`, like the real backend.

## Deploy

The deployable site is the contents of this folder (Infrastructure uploads it to S3 under `site/` and invalidates CloudFront). Before handing over: `USE_MOCK: false`, `API_BASE: '/api'`. After changing CSS/JS, bump the `?v=N` on the `<script>`/`<link>` tags (or rely on the invalidation).

## Leaderboard weights

The leaderboard ranks `score x weight` (easy x1, medium x1.5, hard x2, mixed x1.5). The backend decides (`LEADERBOARD_WEIGHTS` in `backend/game.py`); the frontend only repeats the numbers for display in `UI.WEIGHTS` (`js/common.js`) and in `js/mock.js`. If the backend weights change, update those two places and the text on `home.html` and `leaderboard.js`.
