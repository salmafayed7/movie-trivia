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
| `home.html` + `js/home.js` | welcome, difficulty (Mixed/Easy/Medium/Hard), Start game, best score |
| `play.html` + `js/play.js` | the game: question, 4 options (click or keys 1-4), countdown, feedback |
| `result.html` + `js/result.js` | score, correct count, personal-best badge, week rank, answer review |
| `leaderboard.html` + `js/leaderboard.js` | weekly winner banner + table, own row highlighted, refresh every 30 s |
| `profile.html` + `js/profile.js` | games played, best score, accuracy, last 10 games |
| `js/api.js` | `api(method, path, body)`: base URL, Bearer token, JSON errors, 401 handling; `API.*` helpers |
| `js/mock.js`, `js/mock-questions.json` | fake backend + 30 real film questions from opentdb.com |
| `js/common.js` | DOM helper (`UI.el`, text only), toast, nav + dock, footer-safe helpers |
| `css/style.css` | dark cinema theme, phone-first responsive rules |

## Behaviours worth knowing

- **The server decides the time and the score.** The countdown is display only (`seconds_left` from the server). The page only sends `answer: null` when the display reaches 0. A refresh calls `/question` again and the timer continues.
- **Double click / two tabs:** only one answer is sent; a `409` on `/answer` just loads the next question.
- **401 on a protected call** clears the token and goes to `index.html` (not for `/login` and `/register`, which show their message).
- **Errors:** the `error` string from the API is shown as is.
- **All API text** (questions, answers, usernames) is inserted with `textContent`, never `innerHTML`.
- The Open Trivia DB attribution (CC BY-SA 4.0) is in the footer of every page.
- Token and user are stored in `localStorage` as `token` and `user`. The mock keeps its data in `tb_mock`.
- Mock extras: hard difficulty returns `503 Not enough questions yet` (the 30 sample questions contain only 6 hard ones); five fake players fill the leaderboard.

## Deploy

The deployable site is the contents of this folder (Infrastructure uploads it to S3 under `site/` and invalidates CloudFront). Before handing over: `USE_MOCK: false`, `API_BASE: '/api'`. After changing CSS/JS, bump the `?v=N` on the `<script>`/`<link>` tags (or rely on the invalidation).
