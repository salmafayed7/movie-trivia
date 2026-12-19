// In-browser fake backend implementing the API contract (01-backend.md / 04-frontend.md section 2).
// Used when CONFIG.USE_MOCK is true. State lives in localStorage ('tb_mock').
// It mimics the real server on purpose: server-side timing, scoring, 404 -> 400 -> 409 order,
// stable option order, refresh does not reset the timer, weekly leaderboard (Monday-Sunday UTC).
(function () {
  const TOTAL = 10;
  const TIME_LIMIT = 15;
  const GRACE = 1.5;
  const KEY = 'tb_mock';
  const LATENCY = 120; // ms, so loading states are visible

  // Fake players so the leaderboard is not empty (best game this week).
  const FAKE_PLAYERS = [
    { username: 'farida', score: 1740, games_played: 4 },
    { username: 'omar', score: 1560, games_played: 3 },
    { username: 'nour', score: 1385, games_played: 2 },
    { username: 'youssef', score: 1120, games_played: 5 },
    { username: 'mariam', score: 890, games_played: 1 }
  ];

  let questions = null;
  async function loadQuestions() {
    if (!questions) {
      const res = await fetch('js/mock-questions.json');
      const raw = await res.json();
      questions = raw.map((q, i) => Object.assign({ id: i + 1 }, q));
    }
    return questions;
  }

  function load() {
    try {
      const s = JSON.parse(localStorage.getItem(KEY));
      if (s) return s;
    } catch (e) { /* fall through */ }
    return {
      nextUser: 1,
      users: [{ id: 1, username: 'demo', email: 'demo@example.com', password: 'password' }],
      games: {}
    };
  }
  const state = load();
  if (state.nextUser === 1) state.nextUser = 2;
  const save = () => localStorage.setItem(KEY, JSON.stringify(state));

  const fail = (status, message) => { throw new ApiError(status, message); };
  const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

  // ---------- helpers ----------
  function authUser() {
    const t = Auth.token() || '';
    const m = /^mock\.(\d+)$/.exec(t);
    const u = m && state.users.find((x) => x.id === Number(m[1]));
    if (!u) fail(401, 'Please log in first.');
    return u;
  }
  const tokenFor = (u) => ({ token: 'mock.' + u.id, user: { id: u.id, username: u.username } });

  function hash(str) { // small deterministic string hash (stands in for md5 in the real backend)
    let h = 2166136261;
    for (let i = 0; i < str.length; i++) { h ^= str.charCodeAt(i); h = Math.imul(h, 16777619); }
    return h >>> 0;
  }
  function optionsFor(game, gq) {
    const q = questions.find((x) => x.id === gq.question_id);
    const all = [q.correct_answer].concat(q.incorrect_answers);
    return all
      .map((t) => ({ t, k: hash(game.id + '|' + gq.position + '|' + t) }))
      .sort((a, b) => a.k - b.k)
      .map((x) => x.t);
  }
  const qById = (id) => questions.find((x) => x.id === id);

  function weekBounds(now) {
    const d = new Date(Date.UTC(now.getUTCFullYear(), now.getUTCMonth(), now.getUTCDate()));
    const dow = (d.getUTCDay() + 6) % 7; // Monday = 0
    const start = new Date(d.getTime() - dow * 86400000);
    return { start, end: new Date(start.getTime() + 7 * 86400000) };
  }
  const ymd = (d) => d.toISOString().slice(0, 10);

  const WEIGHTS = { easy: 1, medium: 1.5, hard: 2, mixed: 1.5 };

  function weekBoard() {
    const { start, end } = weekBounds(new Date());
    const best = {};
    Object.values(state.games).forEach((g) => {
      if (g.status !== 'finished') return;
      const t = new Date(g.finished_at);
      if (t < start || t >= end) return;
      const b = best[g.user_id] || (best[g.user_id] = { score: -1, finished_at: g.finished_at, games_played: 0 });
      b.games_played++;
      const w = WEIGHTS[g.difficulty] || 1; // leaderboard points = score x level weight, like the real backend
      const ws = Math.round(g.score * w);
      if (ws > b.score) { b.score = ws; b.finished_at = g.finished_at; }
    });
    const rows = Object.keys(best).map((uid) => ({
      uid: Number(uid),
      username: state.users.find((u) => u.id === Number(uid)).username,
      score: best[uid].score, games_played: best[uid].games_played, finished_at: best[uid].finished_at
    }));
    FAKE_PLAYERS.forEach((f, i) => rows.push({
      uid: -1 - i, username: f.username, score: f.score, games_played: f.games_played,
      finished_at: new Date(start.getTime() + (i + 1) * 3600000).toISOString()
    }));
    rows.sort((a, b) => b.score - a.score || a.finished_at.localeCompare(b.finished_at) || a.uid - b.uid);
    return { start, end, rows: rows.slice(0, 50).map((r, i) => Object.assign({ rank: i + 1 }, r)) };
  }

  function ownGame(u, id) {
    const g = state.games[id];
    if (!g || g.user_id !== u.id) fail(404, 'Game not found.');
    return g;
  }

  // ---------- endpoints ----------
  const routes = [];
  const route = (method, re, fn) => routes.push({ method, re, fn });

  route('POST', /^\/register$/, (m, b) => {
    b = b || {};
    const username = String(b.username == null ? '' : b.username).trim();
    const email = String(b.email == null ? '' : b.email).trim().toLowerCase();
    const password = String(b.password == null ? '' : b.password);
    if (!/^[A-Za-z0-9_.-]{3,30}$/.test(username)) fail(400, 'Username must be 3-30 characters: letters, numbers, _ . -');
    if (!/^[^@\s]+@[^@\s]+\.[^@\s]+$/.test(email)) fail(400, 'Please enter a valid email address.');
    if (password.length < 6) fail(400, 'Password must be at least 6 characters.');
    if (state.users.some((u) => u.username.toLowerCase() === username.toLowerCase())) fail(409, 'That username is already taken.');
    if (state.users.some((u) => u.email === email)) fail(409, 'That email is already registered.');
    const u = { id: state.nextUser++, username, email, password };
    state.users.push(u);
    save();
    return { status: 201, body: tokenFor(u) };
  });

  route('POST', /^\/login$/, (m, b) => {
    b = b || {};
    const u = state.users.find((x) => x.username.toLowerCase() === String(b.username || '').trim().toLowerCase());
    if (!u || u.password !== b.password) fail(401, 'Wrong username or password.');
    return tokenFor(u);
  });

  route('POST', /^\/games$/, (m, b) => {
    const u = authUser();
    const difficulty = (b && b.difficulty) || 'mixed';
    if (!['mixed', 'easy', 'medium', 'hard'].includes(difficulty)) fail(400, 'Invalid difficulty.');
    const pool = questions.filter((q) => difficulty === 'mixed' || q.difficulty === difficulty);
    if (pool.length < TOTAL) fail(503, 'Not enough questions yet.');
    Object.values(state.games).forEach((g) => {
      if (g.user_id === u.id && g.status === 'active') g.status = 'abandoned';
    });
    const seen = new Set();
    Object.values(state.games).forEach((g) => {
      if (g.user_id === u.id) g.qs.forEach((x) => seen.add(x.question_id));
    });
    // unseen first, then random
    const picked = pool
      .map((q) => ({ q, k: (seen.has(q.id) ? 1 : 0) + Math.random() * 0.99 }))
      .sort((a, b2) => a.k - b2.k)
      .slice(0, TOTAL)
      .map((x) => x.q);
    const id = (crypto.randomUUID && crypto.randomUUID()) || 'g' + Date.now() + Math.random().toString(16).slice(2);
    state.games[id] = {
      id, user_id: u.id, difficulty, status: 'active', score: 0, total: TOTAL,
      started_at: new Date().toISOString(), finished_at: null,
      qs: picked.map((q, i) => ({
        position: i + 1, question_id: q.id, shown_at: null, answered_at: null,
        chosen_answer: null, is_correct: null, points: 0
      }))
    };
    save();
    return { status: 201, body: { game_id: id, total: TOTAL, time_limit: TIME_LIMIT } };
  });

  route('GET', /^\/games\/([^/]+)\/question$/, (m) => {
    const u = authUser();
    const g = ownGame(u, decodeURIComponent(m[1]));
    if (g.status === 'finished') fail(409, 'This game is already finished.');
    const gq = g.qs.find((x) => !x.answered_at);
    if (!gq) fail(409, 'This game is already finished.');
    let seconds_left;
    if (!gq.shown_at) { // first time served: start the clock; a refresh never resets it
      gq.shown_at = Date.now();
      save();
      seconds_left = TIME_LIMIT;
    } else {
      seconds_left = Math.max(0, Math.floor(TIME_LIMIT - (Date.now() - gq.shown_at) / 1000));
    }
    const q = qById(gq.question_id);
    return {
      position: gq.position, total: g.total, difficulty: q.difficulty, category: q.category,
      question: q.question, options: optionsFor(g, gq), seconds_left
    };
  });

  route('POST', /^\/games\/([^/]+)\/answer$/, (m, b) => {
    const u = authUser();
    const g = ownGame(u, decodeURIComponent(m[1]));                       // 404
    b = b || {};
    const gq = g.qs.find((x) => x.position === b.position);
    const answer = b.answer === undefined ? null : b.answer;
    if (!gq || !gq.shown_at) fail(400, 'Invalid answer.');                 // 400
    if (answer !== null && !optionsFor(g, gq).includes(answer)) fail(400, 'Invalid answer.');
    if (gq.answered_at || g.status === 'finished') fail(409, 'You already answered this question.'); // 409
    const q = qById(gq.question_id);
    const elapsed = (Date.now() - gq.shown_at) / 1000;                     // measured here, never sent by the page
    let correct, timed_out, points;
    if (answer === null || elapsed > TIME_LIMIT + GRACE) {
      correct = false; timed_out = true; points = 0;
    } else {
      timed_out = false;
      correct = answer === q.correct_answer;
      points = correct ? 100 + Math.round(100 * Math.max(0, 1 - elapsed / TIME_LIMIT)) : 0;
    }
    gq.answered_at = Date.now();
    gq.chosen_answer = timed_out ? null : answer;
    gq.is_correct = correct;
    gq.points = points;
    g.score += points;
    const finished = gq.position === g.total;
    if (finished) { g.status = 'finished'; g.finished_at = new Date().toISOString(); }
    save();
    return { correct, timed_out, correct_answer: q.correct_answer, points, score: g.score, finished };
  });

  route('GET', /^\/games\/([^/]+)\/result$/, (m) => {
    const u = authUser();
    const g = ownGame(u, decodeURIComponent(m[1]));
    if (g.status !== 'finished') fail(409, 'This game is not finished yet.');
    const board = weekBoard().rows.find((r) => r.uid === u.id);
    const rank = board ? board.rank : null;
    const others = Object.values(state.games).filter((x) => x.user_id === u.id && x.status === 'finished' && x.id !== g.id);
    return {
      game_id: g.id, difficulty: g.difficulty, score: g.score, max_score: g.total * 200,
      correct_count: g.qs.filter((x) => x.is_correct).length, total: g.total,
      week_rank: rank, // this player's position in this week's board (null if not in the top 50)
      is_personal_best: others.every((x) => g.score >= x.score),
      answers: g.qs.map((x) => {
        const q = qById(x.question_id);
        return {
          position: x.position, question: q.question, your_answer: x.chosen_answer,
          correct_answer: q.correct_answer, correct: !!x.is_correct, points: x.points
        };
      })
    };
  });

  route('GET', /^\/leaderboard$/, () => {
    const w = weekBoard();
    return {
      week_start: ymd(w.start), week_end: ymd(new Date(w.end.getTime() - 86400000)),
      players: w.rows.map((r) => ({ rank: r.rank, username: r.username, score: r.score, games_played: r.games_played }))
    };
  });

  route('GET', /^\/me\/stats$/, () => {
    const u = authUser();
    const fin = Object.values(state.games)
      .filter((g) => g.user_id === u.id && g.status === 'finished')
      .sort((a, b) => b.finished_at.localeCompare(a.finished_at));
    let correct = 0, answered = 0;
    fin.forEach((g) => g.qs.forEach((x) => { answered++; if (x.is_correct) correct++; }));
    return {
      games_played: fin.length, best_score: fin.reduce((mx, g) => Math.max(mx, g.score), 0),
      total_correct: correct, total_answered: answered,
      recent: fin.slice(0, 10).map((g) => ({
        game_id: g.id, difficulty: g.difficulty, score: g.score, correct_count: g.qs.filter((x) => x.is_correct).length, finished_at: g.finished_at
      }))
    };
  });

  // ---------- entry point used by api.js ----------
  async function request(method, fullPath, body) {
    await Promise.all([loadQuestions(), sleep(LATENCY)]);
    const path = fullPath.split('?')[0];
    for (const r of routes) {
      const m = r.method === method && r.re.exec(path);
      if (m) {
        const out = r.fn(m, body);
        return out && out.status ? out.body : out;
      }
    }
    return fail(404, 'Not found.');
  }

  window.MockAPI = {
    request,
    reset() { localStorage.removeItem(KEY); localStorage.removeItem('token'); localStorage.removeItem('user'); location.reload(); }
  };
})();
