(function () {
  if (Auth.token()) { location.replace('battle.html'); return; }

  const $ = (id) => document.getElementById(id);
  let mode = 'login';

  if (CONFIG.USE_MOCK) $('mock-hint').hidden = false;

  function setMode(m) {
    mode = m;
    $('tab-login').classList.toggle('on', m === 'login');
    $('tab-register').classList.toggle('on', m === 'register');
    $('email-row').hidden = m === 'login';
    $('pw-hint').hidden = m === 'login';
    $('password').autocomplete = m === 'login' ? 'current-password' : 'new-password';
    $('submit').textContent = m === 'login' ? 'Log in' : 'Create account';
    $('err').textContent = '';
  }
  $('pw-toggle').addEventListener('click', () => {
    const input = $('password');
    const show = input.type === 'password';
    input.type = show ? 'text' : 'password';
    const btn = $('pw-toggle');
    btn.textContent = show ? '🙈' : '👁️';
    btn.setAttribute('aria-pressed', String(show));
    btn.setAttribute('aria-label', show ? 'Hide password' : 'Show password');
    btn.title = show ? 'Hide password' : 'Show password';
    input.focus();
  });

  $('tab-login').onclick = () => setMode('login');
  $('tab-register').onclick = () => setMode('register');

  $('form').addEventListener('submit', async (e) => {
    e.preventDefault();
    const username = $('username').value.trim();
    const email = $('email').value.trim();
    const password = $('password').value;
    const err = $('err');
    err.textContent = '';

    if (username.length < 3) return (err.textContent = 'Username must be at least 3 characters.');
    if (mode === 'register' && !/^\S+@\S+\.\S+$/.test(email)) return (err.textContent = 'Enter a valid email.');
    if (password.length < 6) return (err.textContent = 'Password must be at least 6 characters.');

    const btn = $('submit');
    btn.disabled = true;
    try {
      const data = mode === 'login'
        ? await API.login(username, password)
        : await API.register(username, email, password);
      Auth.save(data);
      location.href = 'battle.html';
    } catch (ex) {
      err.textContent = ex.message;
      btn.disabled = false;
    }
  });
})();
