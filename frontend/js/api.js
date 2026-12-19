// API client for the contract in 04-frontend.md section 2.
// One function api(method, path, body) does everything: base URL, Bearer header, JSON, errors, 401 handling.
// With CONFIG.USE_MOCK it calls js/mock.js instead of fetch().
(function () {
  class ApiError extends Error {
    constructor(status, message) {
      super(message);
      this.status = status;
    }
  }

  const Auth = {
    token: () => localStorage.getItem('token'),
    user: () => {
      try { return JSON.parse(localStorage.getItem('user')); } catch (e) { return null; }
    },
    save(data) {
      localStorage.setItem('token', data.token);
      localStorage.setItem('user', JSON.stringify(data.user));
    },
    clear() {
      localStorage.removeItem('token');
      localStorage.removeItem('user');
    }
  };

  // /login and /register legitimately answer 401/409 with a message to show: no redirect for them.
  const NO_REDIRECT = ['/login', '/register'];

  async function api(method, path, body) {
    let data = null;
    let status = 200;
    if (CONFIG.USE_MOCK) {
      try {
        data = await window.MockAPI.request(method, path, body);
      } catch (e) {
        if (!(e instanceof ApiError)) throw e;
        status = e.status;
        data = { error: e.message };
      }
    } else {
      const headers = {};
      const token = Auth.token();
      if (token) headers['Authorization'] = 'Bearer ' + token;
      let payload;
      if (body !== undefined) {
        headers['Content-Type'] = 'application/json';
        payload = JSON.stringify(body);
      }
      let res;
      try {
        res = await fetch(CONFIG.API_BASE + path, { method, headers, body: payload });
      } catch (e) {
        throw new ApiError(0, 'Cannot reach the server. Check your connection.');
      }
      status = res.status;
      try { data = await res.json(); } catch (e) { data = null; }
      if (!res.ok && !data) data = { error: 'Request failed (' + res.status + ')' };
    }
    if (status >= 400) {
      if (status === 401 && !NO_REDIRECT.includes(path)) {
        Auth.clear();
        location.replace('index.html');
      }
      throw new ApiError(status, (data && data.error) || 'Request failed (' + status + ')');
    }
    return data;
  }

  const API = {
    register: (username, email, password) => api('POST', '/register', { username, email, password }),
    login: (username, password) => api('POST', '/login', { username, password }),
    startGame: (difficulty) => api('POST', '/games', { difficulty }),
    question: (id) => api('GET', '/games/' + encodeURIComponent(id) + '/question'),
    answer: (id, position, answer) =>
      api('POST', '/games/' + encodeURIComponent(id) + '/answer', { position, answer }),
    result: (id) => api('GET', '/games/' + encodeURIComponent(id) + '/result'),
    leaderboard: () => api('GET', '/leaderboard?week=current'),
    stats: () => api('GET', '/me/stats')
  };

  window.ApiError = ApiError;
  window.Auth = Auth;
  window.API = API;
})();
