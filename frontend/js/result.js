(function () {
  UI.requireAuth();
  UI.renderNav();
  const gameId = UI.gameIdOrHome();
  if (!gameId) return;
  const out = document.getElementById('out');

  API.result(gameId).then((r) => {
    const badges = UI.el('div', { class: 'badges' });
    if (r.is_personal_best) badges.append(UI.el('span', { class: 'pb' }, '\u2B50 New personal best!'));
    if (r.difficulty) badges.append(UI.el('span', { class: 'chip' }, 'Leaderboard: ', UI.el('b', null, UI.weighted(r.score, r.difficulty)), ' (\u00d7' + (UI.WEIGHTS[r.difficulty] || 1) + ')'));
    if (r.week_rank != null) badges.append(UI.el('span', { class: 'chip' }, 'You are #', UI.el('b', null, r.week_rank), ' this week'));

    const review = UI.el('ol', { class: 'review' }, ...r.answers.map((a) =>
      UI.el('li', { class: a.correct ? 'ok' : 'no' },
        UI.el('span', { class: 'mark', 'aria-label': a.correct ? 'Correct' : 'Wrong' }, a.correct ? '\u2713' : '\u2717'),
        UI.el('div', null,
          UI.el('div', { class: 'rq' }, a.position + '. ' + a.question),
          UI.el('div', { class: 'ra' },
            'You: ', UI.el('b', null, a.your_answer == null ? 'Time ran out' : a.your_answer),
            a.correct ? '' : ' \u00B7 Correct: ',
            a.correct ? null : UI.el('b', null, a.correct_answer))),
        UI.el('span', { class: 'pts' }, '+' + a.points))));

    out.replaceChildren(
      UI.el('div', { class: 'panel' },
        UI.el('div', { class: 'center level-line' }, UI.levelBadge(r.difficulty)),
        UI.el('h1', { class: 'center' }, 'Game over'),
        UI.el('div', { class: 'big-score' }, String(r.score), UI.el('small', null, ' / ' + r.max_score)),
        UI.el('div', { class: 'result-stars' }, UI.stars(r.score, r.max_score)),
        UI.el('p', { class: 'sub center' }, r.correct_count + ' / ' + r.total + ' correct'),
        badges,
        UI.el('div', { class: 'actions' },
          UI.el('a', { class: 'btn', href: 'home.html' }, 'Play again'),
          UI.el('a', { class: 'btn ghost', href: 'leaderboard.html' }, 'Leaderboard'))),
      review);
  }).catch((e) => {
    if (e.status === 409) { location.replace('play.html?game=' + encodeURIComponent(gameId)); return; }
    if (e.status === 404) { UI.flash('Game not found.'); location.replace('home.html'); return; }
    out.replaceChildren(UI.el('div', { class: 'panel center' },
      UI.el('p', { class: 'error-text' }, e.message), UI.el('a', { class: 'btn', href: 'home.html' }, 'Back home')));
  });
})();
