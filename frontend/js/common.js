// Shared UI helpers. ALL text that comes from the API (questions, usernames, answers) is inserted
// with textContent / createTextNode, never innerHTML: the questions come from an outside source.
(function () {
  function el(tag, attrs) {
    const node = document.createElement(tag);
    for (const k in attrs || {}) {
      const v = attrs[k];
      if (v == null) continue;
      if (k === 'class') node.className = v;
      else if (k.slice(0, 2) === 'on') node.addEventListener(k.slice(2), v);
      else node.setAttribute(k, v);
    }
    for (let i = 2; i < arguments.length; i++) {
      const c = arguments[i];
      if (c == null) continue;
      node.append(c.nodeType ? c : document.createTextNode(String(c)));
    }
    return node;
  }

  function toast(message, type) {
    let box = document.getElementById('toasts');
    if (!box) {
      box = el('div', { id: 'toasts', 'aria-live': 'polite' });
      document.body.append(box);
    }
    const t = el('div', { class: 'toast ' + (type || '') }, message);
    box.append(t);
    setTimeout(() => t.remove(), 3800);
  }

  function requireAuth() {
    if (!Auth.token()) location.replace('index.html');
  }

  function renderNav() {
    showFlash();
    const nav = document.getElementById('nav');
    if (!nav) return;
    if (CONFIG.USE_MOCK) {
      document.body.prepend(el('div', { class: 'mock-banner' }, 'DEMO MODE: fake backend (js/config.js)'));
    }
    const here = location.pathname.split('/').pop() || 'index.html';
    const playing = here === 'play.html' || here === 'result.html' || here === 'home.html';
    const items = [
      ['home.html', 'Play'],
      ['leaderboard.html', 'Leaderboard'],
      ['profile.html', 'Profile']
    ];
    const user = Auth.user();
    nav.append(
      el('a', { class: 'brand', href: 'home.html' }, dots(), 'Movie Trivia'),
      el('nav', { class: 'links', 'aria-label': 'Main' },
        ...items.map(([href, label]) => {
          const active = href === here || (href === 'home.html' && playing);
          return el('a', { href, class: active ? 'active' : '', 'aria-current': active ? 'page' : null }, label);
        })),
      el('div', { class: 'who' },
        user ? el('span', { class: 'uname' }, user.username) : null,
        el('button', {
          class: 'btn ghost small', type: 'button', onclick: () => {
            Auth.clear();
            location.href = 'index.html';
          }
        }, 'Log out'))
    );
  }

  // The three overlapping dots (orange, green, blue).
  function dots() {
    return el('span', { class: 'dots', 'aria-hidden': 'true' }, el('i'), el('i'), el('i'));
  }

  // Score -> 0..5 stars in half-star steps, like a film rating. Example: stars(1400, 2000) = "3.5 stars".
  function stars(score, max) {
    const half = Math.max(0, Math.min(10, Math.round((score / (max || 1)) * 10)));
    const text = '\u2605'.repeat(Math.floor(half / 2)) + (half % 2 ? '\u00BD' : '');
    return el('span', { class: 'stars', role: 'img', 'aria-label': (half / 2) + ' out of 5 stars' }, text || '\u2606');
  }

  const fmtDate = (iso) => {
    const d = new Date(iso);
    return isNaN(d) ? '' : d.toLocaleString([], { dateStyle: 'medium', timeStyle: 'short' });
  };

  // Read ?game=<id> and send the player home if it is missing.
  function gameIdOrHome() {
    const id = new URLSearchParams(location.search).get('game');
    if (!id) location.replace('home.html');
    return id;
  }

  // Show a short message on the NEXT page (used when we redirect because of an error).
  function flash(message) { sessionStorage.setItem('flash', message); }
  function showFlash() {
    const m = sessionStorage.getItem('flash');
    if (m) { sessionStorage.removeItem('flash'); toast(m, 'error'); }
  }

  // "Easy" / "Medium" / "Hard" / "Mixed" pill; nothing if the API did not send a level.
  function levelBadge(level) {
    if (!level) return null;
    return el('span', { class: 'badge ' + level }, level);
  }

  // Leaderboard weights: keep in sync with LEADERBOARD_WEIGHTS in backend/game.py.
  const WEIGHTS = { easy: 1, medium: 1.5, hard: 2, mixed: 1.5 };
  const weighted = (score, level) => Math.round(score * (WEIGHTS[level] || 1));

  window.UI = { el, dots, stars, levelBadge, WEIGHTS, weighted, toast, requireAuth, renderNav, fmtDate, gameIdOrHome, flash };
})();
