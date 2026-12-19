(function () {
  UI.requireAuth();
  UI.renderNav();
  const out = document.getElementById('out');
  const user = Auth.user();
  if (user) document.getElementById('who').textContent = user.username;

  API.stats().then((s) => {
    const acc = s.total_answered > 0 ? Math.round((100 * s.total_correct) / s.total_answered) + '%' : '\u2014';
    const stat = (v, l) => UI.el('div', { class: 'stat' }, UI.el('div', { class: 'v' }, String(v)), UI.el('div', { class: 'l' }, l));
    const recent = s.recent.length
      ? UI.el('div', { class: 'panel table-wrap' },
          UI.el('h2', null, 'Last 10 games'),
          UI.el('table', { class: 'tbl' },
            UI.el('thead', null, UI.el('tr', null, UI.el('th', null, 'Date'), UI.el('th', null, 'Level'), UI.el('th', { class: 'num' }, 'Score'),
              UI.el('th', { class: 'num' }, 'Correct'), UI.el('th', null, ''))),
            UI.el('tbody', null, ...s.recent.map((g) =>
              UI.el('tr', null,
                UI.el('td', null, UI.fmtDate(g.finished_at)),
                UI.el('td', null, UI.levelBadge(g.difficulty)),
                UI.el('td', { class: 'num' }, String(g.score)),
                UI.el('td', { class: 'num' }, g.correct_count + ' / 10'),
                UI.el('td', { class: 'num' }, UI.el('a', { href: 'result.html?game=' + encodeURIComponent(g.game_id) }, 'Review \u2192')))))))
      : UI.el('div', { class: 'panel empty' }, 'No finished games yet.',
          UI.el('div', { class: 'actions' }, UI.el('a', { class: 'btn', href: 'home.html' }, 'Play your first game')));
    out.replaceChildren(
      UI.el('div', { class: 'stats' },
        stat(s.games_played, 'Games played'), stat(s.best_score, 'Best score'),
        stat(acc, 'Accuracy'), stat(s.total_correct + ' / ' + s.total_answered, 'Correct answers')),
      recent);
  }).catch((e) => {
    out.replaceChildren(UI.el('div', { class: 'panel center' }, UI.el('p', { class: 'error-text' }, e.message)));
  });
})();
