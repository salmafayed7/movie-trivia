// In-browser fake backend that follows the same contract as the Flask API.
// Data lives in localStorage ('mb_mock'). Reset it with MockAPI.reset() in the console.
(function () {
  const KEY = 'mb_mock';
  const DELAY = 250;

  function svgMeme(top, bottom, emoji, c1, c2) {
    const svg =
      "<svg xmlns='http://www.w3.org/2000/svg' width='600' height='600'>" +
      "<defs><linearGradient id='g' x1='0' y1='0' x2='1' y2='1'>" +
      "<stop offset='0' stop-color='" + c1 + "'/><stop offset='1' stop-color='" + c2 + "'/>" +
      "</linearGradient></defs><rect width='600' height='600' fill='url(#g)'/>" +
      "<text x='300' y='340' font-size='200' text-anchor='middle'>" + emoji + "</text>" +
      "<g font-family='Impact,Arial Black,sans-serif' font-size='42' font-weight='900' fill='white' " +
      "stroke='black' stroke-width='6' paint-order='stroke' text-anchor='middle'>" +
      "<text x='300' y='80'>" + top + "</text><text x='300' y='560'>" + bottom + "</text></g></svg>";
    return 'data:image/svg+xml;charset=utf-8,' + encodeURIComponent(svg);
  }

  function seed() {
    const m = [
      ['ME: I WILL SLEEP EARLY', 'ME AT 3AM', '🦉', '#4b6cb7', '#182848', 'Sleep schedule', 31],
      ['WORKS ON MY MACHINE', 'SHIP THE MACHINE', '💻', '#11998e', '#38ef7d', 'Works on my machine', 27],
      ['DEPLOY ON FRIDAY', 'WHAT COULD GO WRONG', '🔥', '#f12711', '#f5af19', 'Friday deploy', 22],
      ['AWS BILL', 'I ONLY USED ONE EC2', '💸', '#614385', '#516395', 'The AWS bill', 18],
      ['ONE QUICK FIX', 'REBUILDS THE WHOLE APP', '🛠️', '#cb2d3e', '#ef473a', 'Quick fix', 14],
      ['S3 BUCKET IS PUBLIC', 'SECURITY TEAM SCREAMS', '🪣', '#2193b0', '#6dd5ed', 'Public bucket', 9],
      ['AUTO SCALING KICKS IN', 'SO DOES THE BILL', '📈', '#f7971e', '#ffd200', 'Auto scaling', 6],
      ['TRAFFIC SPIKE', 'LOAD BALANCER: I GOT THIS', '⚖️', '#3a1c71', '#d76d77', 'Load balancer', 3]
    ];
    const names = ['memelord', 'cloudguy', 'nilefan'];
    const users = names.map((n, i) => ({ id: i + 1, username: n, email: n + '@example.com', password: 'password' }));
    const memes = m.map((x, i) => ({
      id: i + 1,
      url: svgMeme(x[0], x[1], x[2], x[3], x[4]),
      caption: x[5],
      uploader_id: (i % 3) + 1,
      uploader: names[i % 3],
      votes: x[6],
      created: Date.now() - i * 3600e3
    }));
    return { users, memes, battles: {}, voted: [], nextUser: 4, nextMeme: memes.length + 1, nextBattle: 1 };
  }

  function load() {
    try {
      const s = JSON.parse(localStorage.getItem(KEY));
      if (s) return s;
    } catch (e) { /* fall through */ }
    const s = seed();
    save(s);
    return s;
  }
  function save(s) {
    try { localStorage.setItem(KEY, JSON.stringify(s)); }
    catch (e) { throw new ApiError(507, 'Mock storage is full. Run MockAPI.reset() in the console.'); }
  }
  const wait = (v) => new Promise((r) => setTimeout(() => r(v), DELAY));
  const fail = (status, msg) => new Promise((_, rej) => setTimeout(() => rej(new ApiError(status, msg)), DELAY));

  function currentUser(s) {
    const t = Auth.token();
    if (!t || t.indexOf('mock.') !== 0) return null;
    const id = parseInt(t.slice(5), 10);
    return s.users.find((u) => u.id === id) || null;
  }
  const pub = (u) => ({ id: u.id, username: u.username });
  const publicMeme = (x) => ({ id: x.id, url: x.url, caption: x.caption });

  function monday(d) {
    const x = new Date(d);
    x.setHours(0, 0, 0, 0);
    x.setDate(x.getDate() - ((x.getDay() + 6) % 7));
    return x;
  }

  const MockAPI = {
    reset() { localStorage.removeItem(KEY); Auth.clear(); location.reload(); },

    register(username, email, password) {
      const s = load();
      username = (username || '').trim();
      if (username.length < 3 || !/^\S+@\S+\.\S+$/.test(email || '') || (password || '').length < 6)
        return fail(400, 'Invalid username, email or password.');
      if (s.users.some((u) => u.username.toLowerCase() === username.toLowerCase()))
        return fail(409, 'That username is already taken.');
      const u = { id: s.nextUser++, username, email, password };
      s.users.push(u);
      save(s);
      return wait({ token: 'mock.' + u.id, user: pub(u) });
    },

    login(username, password) {
      const s = load();
      const u = s.users.find((x) => x.username.toLowerCase() === (username || '').toLowerCase());
      if (!u || u.password !== password) return fail(401, 'Wrong username or password.');
      return wait({ token: 'mock.' + u.id, user: pub(u) });
    },

    battle() {
      const s = load();
      const me = currentUser(s);
      if (!me) return fail(401, 'Please log in.');
      // Pairs the user has not voted on, excluding their own memes.
      const pool = s.memes.filter((x) => x.uploader_id !== me.id);
      const pairs = [];
      for (let i = 0; i < pool.length; i++)
        for (let j = i + 1; j < pool.length; j++) {
          const key = me.id + ':' + Math.min(pool[i].id, pool[j].id) + '-' + Math.max(pool[i].id, pool[j].id);
          if (!s.voted.includes(key)) pairs.push([pool[i], pool[j]]);
        }
      if (!pairs.length) return fail(404, 'No more battles for you right now.');
      // Favour pairs with few total votes so new uploads get seen.
      const weights = pairs.map((p) => 1 / (1 + p[0].votes + p[1].votes));
      let r = Math.random() * weights.reduce((a, b) => a + b, 0);
      let idx = 0;
      while (idx < weights.length - 1 && (r -= weights[idx]) > 0) idx++;
      let [a, b] = pairs[idx];
      if (Math.random() < 0.5) [a, b] = [b, a];
      const id = 'b' + s.nextBattle++;
      s.battles[id] = { user: me.id, a: a.id, b: b.id };
      save(s);
      return wait({ battle_id: id, a: publicMeme(a), b: publicMeme(b) });
    },

    vote(battle_id, winner_id) {
      const s = load();
      const me = currentUser(s);
      if (!me) return fail(401, 'Please log in.');
      const b = s.battles[battle_id];
      if (!b || b.user !== me.id || (winner_id !== b.a && winner_id !== b.b))
        return fail(400, 'Invalid battle.');
      const winner = s.memes.find((x) => x.id === winner_id);
      if (winner.uploader_id === me.id) return fail(403, 'You cannot vote for your own meme.');
      const key = me.id + ':' + Math.min(b.a, b.b) + '-' + Math.max(b.a, b.b);
      if (s.voted.includes(key)) return fail(409, 'You already voted on this pair.');
      s.voted.push(key);
      winner.votes++;
      save(s);
      return wait({ ok: true });
    },

    leaderboard() {
      const s = load();
      const start = monday(new Date());
      const end = new Date(start); end.setDate(end.getDate() + 6);
      const iso = (d) => d.toISOString().slice(0, 10);
      const sorted = s.memes.slice().sort((x, y) => y.votes - x.votes);
      return wait({
        week_start: iso(start),
        week_end: iso(end),
        memes: sorted.map((x, i) => ({
          id: x.id, url: x.url, caption: x.caption, votes: x.votes, rank: i + 1, uploader: x.uploader
        }))
      });
    },

    uploadMeme(file, caption) {
      const s = load();
      const me = currentUser(s);
      if (!me) return fail(401, 'Please log in.');
      if (!CONFIG.ALLOWED_TYPES.includes(file.type)) return fail(415, 'Unsupported file type.');
      if (file.size > CONFIG.MAX_UPLOAD_MB * 1024 * 1024) return fail(413, 'File is too large.');
      // Shrink to keep localStorage small (the real backend stores the original in S3).
      return new Promise((resolve, reject) => {
        const img = new Image();
        const src = URL.createObjectURL(file);
        img.onload = () => {
          const scale = Math.min(1, 600 / Math.max(img.width, img.height));
          const c = document.createElement('canvas');
          c.width = Math.round(img.width * scale);
          c.height = Math.round(img.height * scale);
          c.getContext('2d').drawImage(img, 0, 0, c.width, c.height);
          URL.revokeObjectURL(src);
          try {
            const meme = {
              id: s.nextMeme++, url: c.toDataURL('image/jpeg', 0.8), caption: caption,
              uploader_id: me.id, uploader: me.username, votes: 0, created: Date.now()
            };
            s.memes.push(meme);
            save(s);
            setTimeout(() => resolve({ id: meme.id, url: meme.url, caption: meme.caption }), DELAY);
          } catch (e) { reject(e); }
        };
        img.onerror = () => { URL.revokeObjectURL(src); reject(new ApiError(415, 'Could not read that image.')); };
        img.src = src;
      });
    },

    myMemes() {
      const s = load();
      const me = currentUser(s);
      if (!me) return fail(401, 'Please log in.');
      return wait(s.memes.filter((x) => x.uploader_id === me.id).map((x) => ({
        id: x.id, url: x.url, caption: x.caption, votes: x.votes
      })));
    }
  };

  window.MockAPI = MockAPI;
})();
