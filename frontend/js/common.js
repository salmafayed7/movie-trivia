// Shared UI helpers. All user-provided text is inserted with textContent (never innerHTML)
// so captions and usernames cannot inject scripts (XSS), which matters because the JWT
// lives in localStorage.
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
    setTimeout(() => t.remove(), 3500);
  }

  function requireAuth() {
    if (!Auth.token()) location.replace('login.html');
  }

  function renderNav() {
    const nav = document.getElementById('nav');
    if (!nav) return;
    if (CONFIG.USE_MOCK) {
      document.body.prepend(el('div', { class: 'mock-banner' }, 'DEMO MODE: fake backend (js/config.js)'));
    }
    const here = location.pathname.split('/').pop() || 'index.html';
    const items = [
      ['battle.html', '\u2694\uFE0F', 'Battle'],
      ['leaderboard.html', '\uD83C\uDFC6', 'Ranks'],
      ['upload.html', '\uD83D\uDE80', 'Upload'],
      ['mine.html', '\uD83D\uDDBC\uFE0F', 'My memes']
    ];
    const user = Auth.user();

    // Slim top bar: brand on the left, player chip and logout on the right.
    nav.append(
      el('a', { class: 'brand', href: 'battle.html' }, 'Meme Battle'),
      el('div', { class: 'who' },
        user ? el('span', { class: 'uname' }, user.username) : null,
        el('button', {
          class: 'btn ghost small', type: 'button', onclick: () => {
            Auth.clear();
            location.href = 'login.html';
          }
        }, 'Log out'))
    );

    // Bottom dock, like a game hotbar.
    document.body.append(el('nav', { class: 'dock', 'aria-label': 'Main' },
      ...items.map(([href, icon, label]) =>
        el('a', { href, class: href === here ? 'active' : '', 'aria-current': href === here ? 'page' : null },
          el('span', { class: 'ico', 'aria-hidden': 'true' }, icon),
          el('span', { class: 'lbl' }, label)))));
  }

  window.UI = { el, toast, requireAuth, renderNav };
})();
