(function () {
  UI.requireAuth();
  UI.renderNav();
  const $ = (id) => document.getElementById(id);
  const user = Auth.user();
  if (user) $('greet').textContent = 'Hi ' + user.username + '!';

  API.stats().then((s) => {
    if (s.games_played > 0) {
      $('best-v').textContent = s.best_score;
      $('best').hidden = false;
    }
  }).catch(() => { /* the best score is optional */ });

  $('start-form').addEventListener('submit', async (e) => {
    e.preventDefault();
    const btn = $('start');
    const err = $('err');
    err.textContent = '';
    btn.disabled = true;
    btn.textContent = 'Starting...';
    try {
      const difficulty = document.querySelector('input[name=difficulty]:checked').value;
      const g = await API.startGame(difficulty);
      location.href = 'play.html?game=' + encodeURIComponent(g.game_id);
    } catch (ex) {
      err.textContent = ex.message;
      btn.disabled = false;
      btn.textContent = 'Start game';
    }
  });
})();
