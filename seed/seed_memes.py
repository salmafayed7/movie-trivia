#!/usr/bin/env python3
"""Seed Meme Battle with real memes from the free https://meme-api.com (Reddit, no API key).

Because the memes are user-posted, nothing goes on the site without a human check:

  Step 1  fetch    download candidates, apply automatic filters, build a review page
  Step 2  (you)    open <dir>/review.html, untick anything inappropriate, click "Download approved.json"
  Step 3  publish  upload ONLY the approved memes (S3, or a local folder) and write seed_memes.sql

Automatic filters in step 1 (they reduce the work but do not replace your review):
  * clean subreddits by default (--subreddits), NSFW / spoiler posts skipped
  * titles containing profanity or adult words skipped (BLOCKED_WORDS below; add your own with --block)
  * only jpg/png/gif/webp, max 5 MB
  * text INSIDE the image is read with Tesseract OCR (if installed) and checked against the same word list;
    matches are flagged and unticked in the review page
  * optional --moderate: AWS Rekognition image moderation (needs AWS credentials, e.g. CloudShell)

Examples:
  python seed_memes.py fetch --count 40 --dir candidates
  # open candidates/review.html, untick bad ones, download approved.json into candidates/
  python seed_memes.py publish --dir candidates --local-dir ../backend/uploads --uploader-id 5   # local dev
  python seed_memes.py publish --dir candidates --bucket YOUR-BUCKET --uploader-id 5            # AWS (CloudShell)
"""
import argparse
import html
import json
import mimetypes
import os
import re
import shutil
import subprocess
import sys
import tempfile
import urllib.request

MEMEAPI_URL = "https://meme-api.com/gimme/%s/%d"
HEADERS = {"User-Agent": "meme-battle-seed/1.0"}
IMAGE_EXTS = (".jpg", ".jpeg", ".png", ".gif", ".webp")
MAX_BYTES = 5 * 1024 * 1024
MAX_CAPTION = 140
DEFAULT_SUBREDDITS = "wholesomememes,ProgrammerHumor,memes,AdviceAnimals"

# Matched as whole words, case-insensitive. Extend with --block word1,word2
BLOCKED_WORDS = [
    "fuck", "fucking", "fucked", "shit", "bitch", "bastard", "asshole", "dick", "cock", "pussy", "cunt",
    "slut", "whore", "mf", "mfs", "motherfucker", "wtf", "stfu", "porn", "porno", "sex", "sexy", "sexual",
    "nude", "nudes", "naked", "nsfw", "boob", "boobs", "tits", "horny", "rape", "raped", "rapist",
    "suicide", "kill yourself", "kys", "nazi", "hitler", "genocide", "holocaust", "terrorist",
    "drug", "drugs", "cocaine", "heroin", "weed", "stoned", "drunk",
]


def fetch(url, timeout=30):
    req = urllib.request.Request(url, headers=HEADERS)
    with urllib.request.urlopen(req, timeout=timeout) as resp:
        return resp.read()


def sql_str(value):
    return "'" + value.replace("'", "''") + "'"


def blocked_re(extra):
    words = BLOCKED_WORDS + [w.strip() for w in (extra or "").split(",") if w.strip()]
    return re.compile(r"\b(" + "|".join(re.escape(w) for w in words) + r")\b", re.I)


# --------------------------------------------------------------------------- fetch
def list_candidates(subreddits, count, bad_re):
    """Collect filtered memes per subreddit, then interleave them so the mix is even."""
    skipped = {"nsfw/spoiler": 0, "bad title": 0, "not an image": 0}
    seen, per = set(), []
    subs = [s.strip() for s in subreddits.split(",") if s.strip()]
    per_sub = max(5, min(50, -(-count * 2 // len(subs))))  # ask for extra: some get filtered out
    for sub in subs:
        lst = []
        try:
            data = json.loads(fetch(MEMEAPI_URL % (sub, per_sub)))
        except Exception as e:
            print("  ! r/%s failed (%s)" % (sub, e))
            per.append(lst)
            continue
        for m in data.get("memes", []):
            url = m.get("url", "")
            ext = os.path.splitext(url.split("?")[0])[1].lower()
            title = html.unescape((m.get("title") or "meme")).strip()
            if url in seen:
                continue
            seen.add(url)
            if m.get("nsfw") or m.get("spoiler"):
                skipped["nsfw/spoiler"] += 1
            elif bad_re.search(title):
                skipped["bad title"] += 1
            elif ext not in IMAGE_EXTS:
                skipped["not an image"] += 1
            else:
                lst.append({"id": os.path.splitext(os.path.basename(url))[0], "title": title[:MAX_CAPTION],
                            "url": url, "ext": ext, "subreddit": m.get("subreddit", sub)})
        per.append(lst)
    out = []
    for i in range(max((len(l) for l in per), default=0)):
        for lst in per:
            if i < len(lst):
                out.append(lst[i])
    return out[:count], skipped


def ocr_text(body, ext):
    """Read the text in an image with the tesseract CLI (None if tesseract is not installed)."""
    exe = shutil.which("tesseract")
    if not exe:
        return None
    with tempfile.TemporaryDirectory() as td:
        path = os.path.join(td, "img" + ext)
        with open(path, "wb") as fh:
            fh.write(body)
        try:
            res = subprocess.run([exe, path, "stdout"], capture_output=True, timeout=60)
        except Exception:
            return ""
        return res.stdout.decode("utf-8", "ignore")


def moderate(image_bytes):
    """Return a list of Rekognition moderation labels (empty = looks clean). Needs boto3 + AWS credentials."""
    import boto3
    rek = boto3.client("rekognition", region_name="us-east-1")
    resp = rek.detect_moderation_labels(Image={"Bytes": image_bytes}, MinConfidence=50)
    return [l["Name"] for l in resp.get("ModerationLabels", [])]


REVIEW_HTML = """<!doctype html><meta charset="utf-8"><title>Review memes</title>
<style>
body{font-family:system-ui,sans-serif;background:#12102b;color:#eee;margin:0;padding:20px 20px 90px}
h1{margin:0 0 4px} p{color:#aab;margin:0 0 16px}
.grid{display:grid;grid-template-columns:repeat(auto-fill,minmax(240px,1fr));gap:14px}
.c{background:#1c1946;border:3px solid #2e8b57;border-radius:12px;padding:8px}
.c.off{border-color:#c0392b;opacity:.45}
.c img{width:100%;height:230px;object-fit:contain;background:#07061a;border-radius:8px}
.t{font-weight:700;margin:8px 0 2px;word-break:break-word} .m{color:#99a;font-size:12px}
label{display:flex;gap:8px;align-items:center;margin-top:6px;cursor:pointer}
.bar{position:fixed;left:0;right:0;bottom:0;background:#0a0920;padding:14px 20px;display:flex;gap:16px;align-items:center;border-top:1px solid #333}
button{background:#e91e8c;color:#fff;border:0;border-radius:8px;padding:10px 18px;font-weight:700;cursor:pointer}
.flag{color:#ff6b6b;font-size:12px;font-weight:700}
</style>
<h1>Review memes</h1>
<p>Untick anything that is inappropriate, offensive or not funny. Then click <b>Download approved.json</b> and save it in this folder.</p>
<div class="grid" id="g"></div>
<div class="bar"><span id="n"></span><button onclick="save()">Download approved.json</button>
<button style="background:#444" onclick="setAll(false)">Untick all</button><button style="background:#444" onclick="setAll(true)">Tick all</button></div>
<script>
const items=__ITEMS__;
const g=document.getElementById('g');
items.forEach((m)=>{
  const d=document.createElement('div');d.className='c'+(m.flag?' off':'');
  d.innerHTML='<img loading="lazy"><div class="t"></div><div class="m"></div>'+(m.flag?'<div class="flag"></div>':'')+
    '<label><input type="checkbox" '+(m.flag?'':'checked')+'> keep</label>';
  d.querySelector('img').src=m.file;d.querySelector('.t').textContent=m.title;
  d.querySelector('.m').textContent='r/'+m.subreddit;
  if(m.flag)d.querySelector('.flag').textContent='auto-flagged: '+m.flag;
  const cb=d.querySelector('input');cb.onchange=()=>{d.classList.toggle('off',!cb.checked);count()};
  m.cb=cb;m.el=d;g.appendChild(d);
});
function count(){document.getElementById('n').textContent=items.filter(m=>m.cb.checked).length+' of '+items.length+' kept'}
function setAll(v){items.forEach(m=>{m.cb.checked=v;m.el.classList.toggle('off',!v)});count()}
function save(){
  const ids=items.filter(m=>m.cb.checked).map(m=>m.id);
  const a=document.createElement('a');
  a.href=URL.createObjectURL(new Blob([JSON.stringify(ids,null,1)],{type:'application/json'}));
  a.download='approved.json';a.click();
}
count();
</script>
"""


def cmd_fetch(args):
    bad_re = blocked_re(args.block)
    os.makedirs(args.dir, exist_ok=True)
    print("Fetching candidates from meme-api.com (r/%s)..." % args.subreddits.replace(",", ", r/"))
    cands, skipped = list_candidates(args.subreddits, args.count, bad_re)
    if not shutil.which("tesseract"):
        print("(tesseract not found: skipping the read-the-text-in-the-image check. Review carefully.)")
    print("Skipped by automatic filters: %s" % ", ".join("%d %s" % (v, k) for k, v in skipped.items()))

    kept = []
    for i, m in enumerate(cands, 1):
        fname = "reddit_%s%s" % (m["id"], m["ext"])
        try:
            body = fetch(m["url"])
            if len(body) > MAX_BYTES:
                raise ValueError("over 5 MB")
        except Exception as e:
            print("  [%d/%d] SKIP %s (%s)" % (i, len(cands), m["title"][:40], e))
            continue
        flag = ""
        text = ocr_text(body, m["ext"])
        if text:
            hit = bad_re.search(text)
            if hit:
                flag = "text in image: '%s'" % hit.group(0).lower()
        if args.moderate and not flag:
            try:
                labels = moderate(body)
                if labels:
                    flag = "Rekognition: " + ", ".join(labels)
            except Exception as e:
                sys.exit("--moderate failed (needs boto3 + AWS credentials with Rekognition access): %s" % e)
        with open(os.path.join(args.dir, fname), "wb") as f:
            f.write(body)
        kept.append({"id": m["id"], "title": m["title"], "subreddit": m["subreddit"], "file": fname, "flag": flag})
        print("  [%d/%d] %s%s" % (i, len(cands), m["title"][:60], "   <-- " + flag if flag else ""))

    with open(os.path.join(args.dir, "candidates.json"), "w", encoding="utf-8") as f:
        json.dump(kept, f, indent=1)
    page = REVIEW_HTML.replace("__ITEMS__", json.dumps(kept).replace("</", "<\\/"))
    with open(os.path.join(args.dir, "review.html"), "w", encoding="utf-8") as f:
        f.write(page)
    print("\n%d candidates saved. NEXT: open %s in a browser, untick bad memes, click 'Download approved.json'"
          " and save it in %s" % (len(kept), os.path.join(args.dir, "review.html"), args.dir))


# --------------------------------------------------------------------------- publish
def cmd_publish(args):
    if not args.bucket and not args.local_dir:
        sys.exit("give --bucket (S3) or --local-dir (local dev)")
    cand_path = os.path.join(args.dir, "candidates.json")
    if not os.path.exists(cand_path):
        sys.exit("%s not found: run the fetch step first" % cand_path)
    with open(cand_path, encoding="utf-8") as fh:
        cands = json.load(fh)

    approved_path = args.approved or os.path.join(args.dir, "approved.json")
    if args.approve_all:
        approved = {c["id"] for c in cands}
        print("WARNING: --approve-all skips the human review.")
    elif os.path.exists(approved_path):
        with open(approved_path, encoding="utf-8") as fh:
            approved = set(json.load(fh))
    else:
        sys.exit("%s not found. Review the memes in %s first (or pass --approve-all, not recommended)."
                 % (approved_path, os.path.join(args.dir, "review.html")))
    chosen = [c for c in cands if c["id"] in approved]
    if not chosen:
        sys.exit("No approved memes.")

    prefix = args.prefix if args.prefix.endswith("/") else args.prefix + "/"
    s3 = None
    if args.bucket:
        try:
            import boto3  # preinstalled in AWS CloudShell
        except ImportError:
            sys.exit("boto3 is missing: pip install boto3")
        s3 = boto3.client("s3", region_name="us-east-1")
    else:
        os.makedirs(args.local_dir, exist_ok=True)

    rows = []
    for i, c in enumerate(chosen, 1):
        with open(os.path.join(args.dir, c["file"]), "rb") as fh:
            body = fh.read()
        if s3:
            s3.put_object(Bucket=args.bucket, Key=prefix + c["file"], Body=body,
                          ContentType=mimetypes.guess_type(c["file"])[0] or "image/jpeg")
        else:
            with open(os.path.join(args.local_dir, c["file"]), "wb") as fh:
                fh.write(body)
        rows.append((c["title"], "/" + prefix + c["file"]))
        print("  [%d/%d] %s" % (i, len(chosen), c["title"][:60]))

    with open(args.out, "w", encoding="utf-8") as f:
        f.write("-- Generated by seed_memes.py (approved memes only). Columns: caption, url, uploader_id.\nBEGIN;\n")
        for caption, url in rows:
            f.write("INSERT INTO %s (caption, url, uploader_id) VALUES (%s, %s, %d);\n"
                    % (args.table, sql_str(caption), sql_str(url), args.uploader_id))
        f.write("COMMIT;\n")
    print("\nDone: %d approved memes %s. SQL written to %s" % (
        len(rows), "uploaded to s3://%s/%s" % (args.bucket, prefix) if s3 else "copied to " + args.local_dir, args.out))


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = p.add_subparsers(dest="cmd", required=True)

    f = sub.add_parser("fetch", help="download candidates + build review.html")
    f.add_argument("--count", type=int, default=40, help="candidates to collect (default 40)")
    f.add_argument("--dir", default="candidates", help="working folder (default ./candidates)")
    f.add_argument("--subreddits", default=DEFAULT_SUBREDDITS, help="comma list (default %s)" % DEFAULT_SUBREDDITS)
    f.add_argument("--block", help="extra comma-separated words to reject in titles")
    f.add_argument("--moderate", action="store_true",
                   help="also run AWS Rekognition image moderation (flags only, never auto-approves)")
    f.set_defaults(fn=cmd_fetch)

    u = sub.add_parser("publish", help="upload approved memes and write the SQL")
    u.add_argument("--dir", default="candidates")
    u.add_argument("--approved", help="path to approved.json (default <dir>/approved.json)")
    u.add_argument("--approve-all", action="store_true", help="skip the review (not recommended)")
    u.add_argument("--bucket", help="S3 bucket (AWS run)")
    u.add_argument("--local-dir", help="copy images here instead of S3 (local dev, e.g. ../backend/uploads)")
    u.add_argument("--prefix", default="memes/", help="S3 key prefix (default memes/)")
    u.add_argument("--uploader-id", type=int, default=1, help="users.id that owns the seeded memes (memebot)")
    u.add_argument("--table", default="memes")
    u.add_argument("--out", default="seed_memes.sql")
    u.set_defaults(fn=cmd_publish)

    args = p.parse_args()
    args.fn(args)


if __name__ == "__main__":
    main()
