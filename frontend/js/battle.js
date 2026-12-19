(function () {
  UI.requireAuth();
  UI.renderNav();

  const stage = document.getElementById('stage');
  const meta = document.getElementById('meta');
  let current = null;
  let cards = {};
  let locked = true;
  let votes = 0;

  function emptyState() {
    stage.replaceChildren(UI.el('div', { class: 'empty' },
      UI.el('div', {}, "You've voted on every available battle. 🎉"),
      UI.el('div', {}, 'Upload a meme or come back later for fresh matchups.'),
      UI.el('a', { class: 'btn', href: 'upload.html' }, 'Upload a meme')));
    meta.textContent = '';
  }

  function errorState(e) {
    stage.replaceChildren(UI.el('div', { class: 'empty' },
      UI.el('div', {}, e.message),
      UI.el('button', { class: 'btn', type: 'button', onclick: load }, 'Try again')));
  }

  function card(meme, side) {
    const btn = UI.el('button', {
      class: 'meme-card', type: 'button', 'aria-label': 'Vote for ' + meme.caption,
      onclick: () => vote(side)
    },
      UI.el('img', { src: meme.url, alt: meme.caption }),
      UI.el('div', { class: 'caption' }, meme.caption),
      UI.el('span', { class: 'key' }, side === 'a' ? '1 / ←' : '2 / →'));
    cards[side] = btn;
    return btn;
  }

  function render() {
    cards = {};
    stage.replaceChildren(UI.el('div', { class: 'versus' },
      card(current.a, 'a'), UI.el('div', { class: 'vs' }, 'VS'), card(current.b, 'b')));
    meta.textContent = votes ? 'Votes this session: ' + votes : '';
  }

  async function load() {
    locked = true;
    stage.replaceChildren(UI.el('div', { class: 'loading' }, 'Finding a battle…'));
    try {
      current = await API.battle();
      render();
      locked = false;
    } catch (e) {
      if (e.status === 404) emptyState(); else errorState(e);
    }
  }

  async function vote(side) {
    if (locked || !current) return;
    locked = true;
    const other = side === 'a' ? 'b' : 'a';
    cards.a.disabled = cards.b.disabled = true;
    try {
      await API.vote(current.battle_id, current[side].id);
      votes++;
      cards[side].classList.add('win');
      cards[other].classList.add('lose');
      meta.textContent = 'Votes this session: ' + votes;
      setTimeout(load, 900);
    } catch (e) {
      if (e.status === 409) {
        UI.toast('You already voted on this pair. Next one!', 'error');
        setTimeout(load, 700);
      } else if (e.status === 403) {
        UI.toast(e.message, 'error');
        setTimeout(load, 700);
      } else {
        UI.toast(e.message, 'error');
        cards.a.disabled = cards.b.disabled = false;
        locked = false;
      }
    }
  }

  document.addEventListener('keydown', (e) => {
    if (e.key === '1' || e.key === 'ArrowLeft') vote('a');
    else if (e.key === '2' || e.key === 'ArrowRight') vote('b');
  });

  load();
})();
