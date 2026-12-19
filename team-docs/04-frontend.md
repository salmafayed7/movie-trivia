# Frontend Doc: Website for Movie Trivia Battle

**Audience:** the frontend developer (or the AI agent working for them).
**Read this fully before writing code.** Build the website exactly against the API contract in section 2. The backend is built in parallel, so you first run on a **fake backend** (`js/mock.js`) that implements the same contract, then flip one config flag to use the real API.

---

## 1. Project context (shared by all roles)

**Movie Trivia Battle** is a university cloud-computing course project (AAST, Spring 25-26). Users register, log in, and play a **game** of 10 movie trivia questions, 15 seconds each. Faster correct answers score more. A weekly leaderboard ranks each player's best game. The hard problem in our demo video is **fair scoring and cheat prevention** (the server measures the time, the browser only displays it).

**Questions:** the game uses our own questions about the movies the team picked (273 of them, 91 per difficulty), loaded into the database by the Database role. They are not from Open Trivia DB any more, so no CC BY-SA attribution is needed. Put a short footer line on every page: *"Trivia about our favourite movies, written for this project."*

**Course constraints:** everything on AWS in **us-east-1**; at least 4 AWS services; no Cognito, API Gateway or WebSockets (polling/plain requests only).

**Architecture:**
```
Browser -> CloudFront -+-> S3                 (your static files, /)
                       +-> ALB -> EC2 (Flask) -> RDS PostgreSQL   (/api/*)
```
You are the content in the S3 box. CloudFront serves your site and `/api/*` on the **same domain**, so use **relative URLs** in production.

**Roles:** Backend (`01-backend.md`), Database (`02-database.md`), Infrastructure (`03-infrastructure.md`), Frontend (you, `04-frontend.md`).

---

## 2. The API contract (what the backend does)

- Base path `/api`. JSON bodies. Auth header `Authorization: Bearer <token>`.
- Every error is `{"error": "Human readable message"}`. **Show that string to the user.**
- Any **401** on a protected call: clear the token, go to `index.html` (login). (Exception: `/login` itself returns 401 for wrong credentials: show the message.)
- Public: `/register`, `/login`, `/leaderboard`. Everything else needs the token.

| Call | Request | Success | Errors to handle |
|---|---|---|---|
| `POST /api/register` | `{"username","email","password"}` | **201** `{"token","user":{"id","username"}}` | 400 message, 409 message |
| `POST /api/login` | `{"username","password"}` | **200** same as above | 401 message |
| `POST /api/games` | `{"difficulty":"mixed"}` (`mixed\|easy\|medium\|hard`) | **201** `{"game_id","total":10,"time_limit":15}` | 400, 503 message |
| `GET /api/games/<id>/question` | none | **200** `{"position","total","difficulty","category","question","options":[4 strings],"seconds_left"}` | 404 (go home), 409 (game finished: go to result) |
| `POST /api/games/<id>/answer` | `{"position":1,"answer":"text" or null}` | **200** `{"correct","timed_out","correct_answer","points","score","finished"}` | 400 message, 409 (already answered: just load next question) |
| `GET /api/games/<id>/result` | none | **200** `{"game_id","score","max_score","correct_count","total","week_rank","is_personal_best","answers":[{"position","question","your_answer","correct_answer","correct","points"}]}` | 404, 409 (not finished) |
| `GET /api/leaderboard?week=current` | none | **200** `{"week_start","week_end","players":[{"rank","username","score","games_played"}]}` | none |
| `GET /api/me/stats` | none | **200** `{"games_played","best_score","total_correct","total_answered","recent":[{"game_id","score","correct_count","finished_at"}]}` | none |

Facts to rely on:
- Scoring is **server side**: correct = 100 + up to 100 speed bonus, wrong/timeout = 0, max 2000 per game. You only display what `answer` returns.
- `answer` may be `null` (time ran out). The response then has `timed_out: true`.
- The question text and options are plain text (already decoded). Always insert with **`textContent`**, never `innerHTML` (the text comes from an outside source).
- `seconds_left` from `/question` is the truth. A page refresh returns the **same question with less time**, not a fresh timer.
- `players[0]` of the leaderboard is the **weekly winner**. `week_rank` can be `null`.
- Dates: `week_start`/`week_end` are `YYYY-MM-DD` (Monday to Sunday, UTC). `finished_at` is ISO 8601 UTC.

If you think the contract needs a change (names, status codes), tell the **Backend** owner first.

---

## 3. Project layout (plain HTML/CSS/JS, no build step, no framework)

```
frontend/
  index.html          # login + register (tabs or two forms)
  home.html           # welcome, difficulty choice, Start game button, my best score
  play.html           # the game: ?game=<id>
  result.html         # final score and answer review: ?game=<id>
  leaderboard.html    # weekly leaderboard
  profile.html        # my stats and recent games
  css/style.css
  js/config.js        # { USE_MOCK: true, API_BASE: '/api' }
  js/api.js           # fetch wrapper: base URL, token header, JSON errors, 401 handling
  js/mock.js          # fake backend implementing section 2 (used when USE_MOCK is true)
  js/mock-questions.json  # 60 sample questions (20 per difficulty) copied from the team's movie-picks questions
  js/*.js             # one small script per page
```

**`js/config.js`**
```js
window.CONFIG = { USE_MOCK: true, API_BASE: '/api' };
```
- Production (CloudFront): `USE_MOCK: false`, `API_BASE: '/api'`.
- Local with the real backend: `USE_MOCK: false`, `API_BASE: 'http://localhost:5000/api'`; serve the site with `python -m http.server 8080`.

**`js/api.js`:** one function `api(method, path, body)` that adds the `Authorization` header from `localStorage.token`, parses JSON, throws an `Error(error message)` on non-2xx, and on **401** (except login/register) clears the token and redirects to `index.html`. All pages use this wrapper only. When `USE_MOCK` is true it calls `mock.js` instead of `fetch`.

**`js/mock.js`:** implements every endpoint in section 2 in the browser with `localStorage`, including: validation errors, 409 on a repeated answer, timing (store `shown_at`, compute `seconds_left`, time out after 15 s plus grace), scoring, a leaderboard with a few fake players, and `mock-questions.json` as the question source. **Questions for the mock:** `js/mock-questions.json` holds sample questions taken from the real question set (`database/seed/movie_picks_questions.sql`), at least 10 per difficulty so every difficulty is playable. Keep the mock behaviour as close to the real server as you can: it is how you find contract problems early.

---

## 4. Pages in detail

**All pages (except `index.html`):** if there is no token, redirect to `index.html`. Shared header with the logo, links **Play / Leaderboard / Profile**, the username and **Log out** (clears the token). Footer line (see section 1).

### `index.html` (login / register)
- Two forms (tabs). Fields as in the contract; client-side checks before sending (username 3-30 chars `A-Za-z0-9_.-`, valid email, password >= 6). Disable the button while the request runs. Show server errors under the form.
- On success: save `token` and `user` in `localStorage`, go to `home.html`.

### `home.html`
- Greeting with the username, **difficulty selector** (Mixed / Easy / Medium / Hard), big **Start game** button.
- Click: `POST /api/games`, then go to `play.html?game=<game_id>`. Show the error message on 400/503.
- Optional: small "your best score" from `/api/me/stats`.

### `play.html?game=<id>` (the core page)
Loop:
1. `GET /question` -> show `Question 3 / 10`, difficulty badge, the question, **4 option buttons**, and a **countdown bar and number** starting at `seconds_left`.
2. The countdown is **display only**. Use `Date.now()` at load plus `seconds_left` to draw it smoothly. Do not use it to decide scoring.
3. Player clicks an option: lock all buttons, `POST /answer` with `{position, answer: <the option text>}`.
4. When the countdown reaches 0 with no click: `POST /answer` with `answer: null`.
5. Show the result for ~1.5 s: highlight your choice green/red, highlight `correct_answer` green, show `+points` and the running `score`.
6. If `finished` is true, go to `result.html?game=<id>`; otherwise next question (step 1).

Edge cases you must handle:
- **Page refresh in the middle:** just call `/question` again; the timer continues from the server value. A refresh must not give extra time.
- `409` on `/answer` (already answered, e.g. double click or two tabs): ignore the error and load the next question.
- `409` on `/question` (game finished): go to the result page.
- `404`: back to `home.html` with a short message.
- Network error: show a "Connection problem, retrying" message and retry once after 2 s.
- Disable the options after the first click (prevents double submission). Do not reveal anything in the DOM or console about the correct answer before the response (you do not have it anyway).

### `result.html?game=<id>`
- `GET /result`. Show big score `1450 / 2000`, `8 / 10 correct`, a "New personal best!" badge when `is_personal_best`, and "You are #3 this week" when `week_rank` is not null.
- Answer review list: each question, your answer (or "Time ran out"), the correct answer, green/red mark, points.
- Buttons: **Play again** (goes to `home.html`) and **Leaderboard**.
- On 409 (game not finished), send the player back to `play.html?game=<id>`.

### `leaderboard.html`
- `GET /leaderboard?week=current` (works without login, but the page can still require it for simplicity).
- Title with `week_start` to `week_end`. Highlight the **weekly winner** (`players[0]`) as a banner (crown/trophy). Table: rank, username, weighted score, games played. The score is weighted by difficulty (easy x1, medium x1.5, hard x2, mixed x1.5; see `LEADERBOARD_WEIGHTS` in `backend/game.py`), so say so on the page. Highlight the row of the logged-in user. Empty list: "No games yet this week. Be the first!".
- A refresh button (and optionally auto refresh every 30 s).

### `profile.html`
- `GET /me/stats`: games played, best score, accuracy (`total_correct / total_answered` as a percentage, guard against division by zero), and a table of the last 10 games with date (local time), level (`difficulty`, shown as a badge), score, correct count; each links to its `result.html?game=<id>`.

---

## 5. Look and feel

- Letterboxd-style theme: slate background (#14181c), three overlapping dots (orange, green, blue) as the logo, serif headings, green buttons and green rating stars, flat square-ish cards. Works on a **phone** (links become a bottom tab bar) (students will open it on phones during the demo): single column, large tap targets (min 48 px), no horizontal scroll.
- Good contrast, visible focus outlines, buttons are real `<button>` elements, countdown not conveyed by colour alone.
- Loading states (spinner or "Loading...") and clear error messages. No page should look broken when the API is slow.
- Keep it light: no heavy libraries. Small CSS, small JS. Fonts: system fonts are fine.

---

## 6. Deploying (with the Infrastructure role)

- The deployable site is just the `frontend/` folder contents. Infrastructure uploads them to S3 (`site/` prefix) and invalidates CloudFront.
- Before handing over: `USE_MOCK: false`, `API_BASE: '/api'`. Leave `mock.js` in place (harmless) or remove it.
- All links between pages are **relative** (`home.html`, not `/home.html`), and API calls use `API_BASE`, never a hard-coded host.
- Never put keys or secrets in the frontend. The only stored value is the JWT in `localStorage`.

---

## 7. Test checklist

1. With `USE_MOCK: true`: register, log in, play a whole game, see the result, leaderboard and profile.
2. Refresh in the middle of a question: the countdown continues, not restarts.
3. Let the timer run out: the game records a timeout and moves on.
4. Double click an option: only one answer is sent, no error shown.
5. Log in with a wrong password: the error message is shown. Delete the token in dev tools and click anything: you land on the login page.
6. Phone size (Chrome dev tools, 375 px wide): everything usable.
7. With the real backend (`USE_MOCK: false`): the same checks, plus the weekly winner banner after a few games.
8. Footer line present on every page.

---

## 8. Handoffs and dependencies

| You need | From | When |
|---|---|---|
| A running backend (`localhost:5000`) to test against | Backend | when the API works locally |
| The CloudFront domain (the final site URL) | Infrastructure | for the demo and testing in the cloud |

| You give | To | When |
|---|---|---|
| The `frontend/` folder (with `USE_MOCK: false`) | Infrastructure | when the mock-mode site works |
| Screenshots of each page | everyone (slides) | before the proposal and video |

## 9. Common mistakes to avoid

- Using `innerHTML` with question text (XSS risk, the text is external).
- Letting the browser clock decide scores or "time out" (the server decides; you only display).
- Resetting the timer on refresh.
- Hard-coding `http://localhost:5000` in code other than `config.js`.
- Absolute links (`/home.html`) or absolute API hosts.
- Showing raw error objects instead of the `error` string.
- Leaving the old "Open Trivia DB" attribution in the footer (the questions are ours now).
