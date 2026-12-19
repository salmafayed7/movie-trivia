// The game page. The countdown is DISPLAY ONLY: the server measures the time and decides the score.
// We only send `answer: null` when the display reaches 0 (the server then records a timeout).
(function () {
  UI.requireAuth();
  UI.renderNav();
  const gameId = UI.gameIdOrHome();
  if (!gameId) return;

  const TIME_LIMIT = 15; // display scale only (the server sends the real seconds_left)
  const box = document.getElementById('game');
  let q = null;
  let deadline = 0;
  let ticker = null;
  let answering = false;
  let score = null;

  const wait = (ms) => new Promise((r) => setTimeout(r, ms));

  // Network error (status 0): say so, wait 2 s and try once more.
  async function withRetry(fn) {
    try {
      return await fn();
    } catch (e) {
      if (e.status !== 0) throw e;
      const n = document.getElementById('notice');
      if (n) n.textContent = 'Connection problem, retrying...';
      await wait(2000);
      const r = await fn();
      if (n) n.textContent = '';
      return r;
    }
  }

  function showLoading(text) {
    box.replaceChildren(UI.el('div', { class: 'loading' }, UI.el('div', { class: 'spinner' }), text));
  }

  function showFatal(message) {
    box.replaceChildren(UI.el('div', { class: 'panel center' },
      UI.el('p', { class: 'error-text' }, message),
      UI.el('div', { class: 'actions' },
        UI.el('button', { class: 'btn', type: 'button', onclick: loadQuestion }, 'Try again'),
        UI.el('a', { class: 'btn ghost', href: 'home.html' }, 'Back home'))));
  }

  async function loadQuestion() {
    answering = false;
    clearInterval(ticker);
    showLoading('Loading question...');
    try {
      q = await withRetry(() => API.question(gameId));
    } catch (e) {
      if (e.status === 404) { UI.flash('Game not found.'); location.replace('home.html'); return; }
      if (e.status === 409) { location.replace('result.html?game=' + encodeURIComponent(gameId)); return; }
      showFatal(e.message);
      return;
    }
    render();
  }

  function render() {
    // Everything from the API goes in through textContent (el() uses text nodes).
    const letters = ['1', '2', '3', '4'];
    const optBtns = q.options.map((text, i) =>
      UI.el('button', { class: 'opt', type: 'button', 'data-text': text, onclick: () => submit(text) },
        UI.el('span', { class: 'k', 'aria-hidden': 'true' }, letters[i]),
        UI.el('span', { class: 'ot' }, text)));

    const secs = UI.el('span', { class: 'secs', role: 'timer', 'aria-live': 'off' }, String(q.seconds_left));
    const barFill = UI.el('i');
    deadline = Date.now() + q.seconds_left * 1000;

    box.replaceChildren(
      UI.el('div', { class: 'panel' },
        UI.el('div', { class: 'q-top' },
          UI.el('span', { class: 'q-pos' }, 'Question ' + q.position + ' / ' + q.total),
          UI.el('span', { class: 'badge ' + q.difficulty }, q.difficulty),
          UI.el('span', { class: 'score-pill', id: 'score' }, score == null ? '' : 'Score ' + score)),
        UI.el('div', { class: 'timer', id: 'timer' }, UI.el('div', { class: 'bar' }, barFill), secs),
        UI.el('h1', { class: 'q-text' }, q.question),
        UI.el('div', { class: 'opts', id: 'opts' }, ...optBtns),
        UI.el('div', { class: 'feedback', id: 'feedback', 'aria-live': 'assertive' }),
        UI.el('div', { class: 'notice', id: 'notice' })));

    const timerEl = document.getElementById('timer');
    function tick() {
      const left = Math.max(0, (deadline - Date.now()) / 1000);
      barFill.style.transform = 'scaleX(' + Math.min(1, left / TIME_LIMIT) + ')';
      secs.textContent = Math.ceil(left) + 's';
      timerEl.classList.toggle('low', left <= 5);
      if (left <= 0 && !answering) { clearInterval(ticker); submit(null); }
    }
    tick();
    ticker = setInterval(tick, 100);
  }

  async function submit(text) {
    if (answering) return; // double click / key repeat: only one request
    answering = true;
    clearInterval(ticker);
    const btns = [...document.querySelectorAll('#opts .opt')];
    btns.forEach((b) => { b.disabled = true; if (text !== null && b.dataset.text === text) b.classList.add('picked'); });

    let r;
    try {
      r = await withRetry(() => API.answer(gameId, q.position, text));
    } catch (e) {
      if (e.status === 409) { loadQuestion(); return; }      // already answered (two tabs): just move on
      if (e.status === 404) { UI.flash('Game not found.'); location.replace('home.html'); return; }
      UI.toast(e.message, 'error');
      if (e.status === 400) { loadQuestion(); return; }
      answering = false;
      btns.forEach((b) => { b.disabled = false; b.classList.remove('picked'); });
      return;
    }

    score = r.score;
    document.getElementById('score').textContent = 'Score ' + r.score;
    btns.forEach((b) => {
      b.classList.remove('picked');
      if (b.dataset.text === r.correct_answer) b.classList.add('right');
      else if (text !== null && b.dataset.text === text) b.classList.add('wrong');
    });
    const fb = document.getElementById('feedback');
    if (r.timed_out) { fb.textContent = "Time's up! +0"; fb.className = 'feedback no'; }
    else if (r.correct) { fb.textContent = 'Correct! +' + r.points; fb.className = 'feedback ok'; }
    else { fb.textContent = 'Wrong. +0'; fb.className = 'feedback no'; }

    await wait(1500);
    if (r.finished) location.href = 'result.html?game=' + encodeURIComponent(gameId);
    else loadQuestion();
  }

  // Keyboard: 1-4 pick an option.
  document.addEventListener('keydown', (e) => {
    if (answering || !q || e.ctrlKey || e.metaKey || e.altKey) return;
    const i = ['1', '2', '3', '4'].indexOf(e.key);
    if (i >= 0 && q.options[i] !== undefined) submit(q.options[i]);
  });

  loadQuestion();
})();
