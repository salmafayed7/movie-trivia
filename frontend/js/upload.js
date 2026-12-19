(function () {
  UI.requireAuth();
  UI.renderNav();

  const $ = (id) => document.getElementById(id);
  const drop = $('drop'), input = $('file'), preview = $('preview'), err = $('err');
  let file = null;
  let previewUrl = null;

  function validate(f) {
    if (!CONFIG.ALLOWED_TYPES.includes(f.type)) return 'Only JPG, PNG, GIF or WebP images are allowed.';
    if (f.size > CONFIG.MAX_UPLOAD_MB * 1024 * 1024) return 'Image must be under ' + CONFIG.MAX_UPLOAD_MB + ' MB.';
    return '';
  }

  function pick(f) {
    err.textContent = '';
    if (!f) return;
    const problem = validate(f);
    if (problem) { err.textContent = problem; return; }
    file = f;
    if (previewUrl) URL.revokeObjectURL(previewUrl);
    previewUrl = URL.createObjectURL(f);
    preview.src = previewUrl;
    preview.hidden = false;
    $('drop-text').textContent = f.name + ' (click to change)';
  }

  drop.onclick = () => input.click();
  drop.onkeydown = (e) => { if (e.key === 'Enter' || e.key === ' ') { e.preventDefault(); input.click(); } };
  input.onchange = () => pick(input.files[0]);
  ['dragenter', 'dragover'].forEach((t) => drop.addEventListener(t, (e) => { e.preventDefault(); drop.classList.add('over'); }));
  ['dragleave', 'drop'].forEach((t) => drop.addEventListener(t, (e) => { e.preventDefault(); drop.classList.remove('over'); }));
  drop.addEventListener('drop', (e) => pick(e.dataTransfer.files[0]));

  $('caption').addEventListener('input', (e) => {
    $('count').textContent = e.target.value.length + ' / ' + CONFIG.MAX_CAPTION;
  });

  $('form').addEventListener('submit', async (e) => {
    e.preventDefault();
    err.textContent = '';
    const caption = $('caption').value.trim();
    if (!file) return (err.textContent = 'Choose an image first.');
    if (!caption) return (err.textContent = 'Add a caption.');

    const btn = $('submit');
    btn.disabled = true;
    btn.textContent = 'Uploading…';
    try {
      await API.uploadMeme(file, caption);
      UI.toast('Meme uploaded! It will show up in battles.', 'ok');
      setTimeout(() => (location.href = 'mine.html'), 900);
    } catch (ex) {
      err.textContent = ex.message;
      btn.disabled = false;
      btn.textContent = 'Upload';
    }
  });
})();
