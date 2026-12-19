(function () {
  UI.requireAuth();
  UI.renderNav();

  (async function () {
    const grid = document.getElementById('grid');
    try {
      const memes = await API.myMemes();
      if (!memes.length) {
        grid.replaceChildren(UI.el('div', { class: 'empty', style: 'grid-column:1/-1' },
          UI.el('div', {}, "You haven't uploaded anything yet."),
          UI.el('a', { class: 'btn', href: 'upload.html' }, 'Upload your first meme')));
        return;
      }
      grid.replaceChildren(...memes.map((m) => UI.el('div', { class: 'tile' },
        UI.el('img', { src: m.url, alt: m.caption }),
        UI.el('div', { class: 'cap' }, m.caption),
        UI.el('div', { class: 'v' }, m.votes + (m.votes === 1 ? ' vote' : ' votes')))));
    } catch (e) {
      grid.replaceChildren(UI.el('div', { class: 'empty', style: 'grid-column:1/-1' }, e.message));
    }
  })();
})();
