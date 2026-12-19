// API client. Implements the agreed contract (see README.md).
// Auth: JWT in the Authorization: Bearer header, stored in localStorage.
(function () {
  class ApiError extends Error {
    constructor(status, message) {
      super(message);
      this.status = status;
    }
  }

  const Auth = {
    token: () => localStorage.getItem('mb_token'),
    user: () => {
      try { return JSON.parse(localStorage.getItem('mb_user')); } catch (e) { return null; }
    },
    save(data) {
      localStorage.setItem('mb_token', data.token);
      localStorage.setItem('mb_user', JSON.stringify(data.user));
    },
    clear() {
      localStorage.removeItem('mb_token');
      localStorage.removeItem('mb_user');
    }
  };

  async function http(method, path, opts) {
    opts = opts || {};
    const headers = {};
    const token = Auth.token();
    if (token) headers['Authorization'] = 'Bearer ' + token;
    let body;
    if (opts.json) {
      headers['Content-Type'] = 'application/json';
      body = JSON.stringify(opts.json);
    } else if (opts.form) {
      body = opts.form; // browser sets the multipart boundary itself
    }
    let res;
    try {
      res = await fetch(CONFIG.API_BASE + path, { method, headers, body });
    } catch (e) {
      throw new ApiError(0, 'Cannot reach the server. Check your connection.');
    }
    let data = null;
    try { data = await res.json(); } catch (e) { /* empty or non-JSON body */ }
    if (!res.ok) {
      // Expired/invalid token on a protected call: send the user to log in.
      if (res.status === 401 && opts.redirect401 !== false) {
        Auth.clear();
        location.replace('login.html');
      }
      throw new ApiError(res.status, (data && data.error) || 'Request failed (' + res.status + ')');
    }
    return data;
  }

  const real = {
    register: (username, email, password) =>
      http('POST', '/register', { json: { username, email, password }, redirect401: false }),
    login: (username, password) =>
      http('POST', '/login', { json: { username, password }, redirect401: false }),
    battle: () => http('GET', '/battle'),
    vote: (battle_id, winner_id) => http('POST', '/vote', { json: { battle_id, winner_id } }),
    leaderboard: (week) =>
      http('GET', '/leaderboard?week=' + encodeURIComponent(week || 'current'), { redirect401: false }),
    uploadMeme: (file, caption) => {
      const form = new FormData();
      form.append('file', file);
      form.append('caption', caption);
      return http('POST', '/memes', { form });
    },
    myMemes: () => http('GET', '/me/memes')
  };

  // Pick real or mock at call time so config changes take effect on reload.
  const API = new Proxy({}, {
    get: (_, name) => (...args) => (CONFIG.USE_MOCK ? window.MockAPI : real)[name](...args)
  });

  window.ApiError = ApiError;
  window.Auth = Auth;
  window.API = API;
})();
