(function () {
  UI.requireAuth();
  UI.renderNav();
  const out = document.getElementById('out');
  const me = ((Auth.user() || {}).username || '').toLowerCase();

  function draw(d) {
    document.getElementById('range').textContent = 'Week of ' + d.week_start + ' to ' + d.week_end + ' (UTC)';
    const refresh = UI.el('button', { class: 'btn ghost small', type: 'button', onclick: load }, '\u21BB Refresh');
    if (!d.players.length) {
      out.replaceChildren(UI.el('div', { class: 'panel empty' }, 'No games yet this week. Be the first!',
        UI.el('div', { class: 'actions' }, UI.el('a', { class: 'btn', href: 'home.html' }, 'Play now'))));
      return;
    }
    const w = d.players[0];
    const banner = UI.el('section', { class: 'winner', 'aria-label': 'Weekly winner' },
      UI.el('div', { class: 'trophy', 'aria-hidden': 'true' }, '\u2605'),
      UI.el('div', null, UI.el('div', { class: 'crown' }, 'Weekly winner'), UI.el('h2', null, w.username),
        UI.el('div', { class: 'hint' }, w.games_played + (w.games_played === 1 ? ' game' : ' games') + ' played')),
      UI.el('div', { class: 'wscore' }, String(w.score), UI.el('small', null, 'weighted score')));
    const rows = d.players.map((p) =>
      UI.el('tr', { class: p.username.toLowerCase() === me ? 'me' : null },
        UI.el('td', { class: 'rk' }, '#' + p.rank),
        UI.el('td', null, p.username + (p.username.toLowerCase() === me ? ' (you)' : '')),
        UI.el('td', { class: 'num' }, String(p.score)),
        UI.el('td', { class: 'num' }, String(p.games_played))));
    out.replaceChildren(banner,
      UI.el('div', { class: 'toolbar' }, UI.el('span', { class: 'hint' }, 'Each player\u2019s best game this week, weighted by level: Easy \u00d71, Medium \u00d71.5, Hard \u00d72, Mixed \u00d71.5. Updates every 30 s.'), refresh),
      UI.el('div', { class: 'panel table-wrap' },
        UI.el('table', { class: 'tbl' },
          UI.el('thead', null, UI.el('tr', null,
            UI.el('th', null, 'Rank'), UI.el('th', null, 'Player'),
            UI.el('th', { class: 'num' }, 'Weighted score'), UI.el('th', { class: 'num' }, 'Games'))),
          UI.el('tbody', null, ...rows))));
  }

  function load() {
    API.leaderboard().then(draw).catch((e) => {
      out.replaceChildren(UI.el('div', { class: 'panel center' }, UI.el('p', { class: 'error-text' }, e.message),
        UI.el('button', { class: 'btn', type: 'button', onclick: load }, 'Try again')));
    });
  }
  load();
  setInterval(load, 30000);
})();
