(function () {
  UI.requireAuth();
  UI.renderNav();

  const plural = (n) => n + (n === 1 ? ' vote' : ' votes');

  async function load() {
    const week = document.getElementById('week');
    const winner = document.getElementById('winner');
    const list = document.getElementById('list');
    try {
      const data = await API.leaderboard('current');
      week.textContent = 'Week of ' + data.week_start + ' to ' + data.week_end;

      if (!data.memes.length) {
        list.replaceChildren(UI.el('div', { class: 'empty' }, 'No votes yet this week. Go battle!'));
        return;
      }

      const top = data.memes[0];
      winner.replaceChildren(UI.el('div', { class: 'winner' },
        UI.el('img', { src: top.url, alt: top.caption }),
        UI.el('div', {},
          UI.el('div', { class: 'crown' }, '👑 WEEKLY WINNER'),
          UI.el('h2', {}, top.caption),
          UI.el('div', { class: 'by' }, 'by ' + top.uploader + ' · ' + plural(top.votes)))));

      list.replaceChildren(...data.memes.map((m) => UI.el('li', { class: 'rank-item' },
        UI.el('div', { class: 'n' }, '#' + m.rank),
        UI.el('img', { src: m.url, alt: m.caption }),
        UI.el('div', {},
          UI.el('div', { class: 'cap' }, m.caption),
          UI.el('div', { class: 'by' }, 'by ' + m.uploader)),
        UI.el('div', { class: 'v' }, plural(m.votes)))));
    } catch (e) {
      week.textContent = '';
      list.replaceChildren(UI.el('div', { class: 'empty' }, e.message));
    }
  }

  load();
})();
