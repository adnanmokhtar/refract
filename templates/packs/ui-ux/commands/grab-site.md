---
description: "Use when asked to copy or mirror a live website so it looks like the original: downloads the real HTML, CSS, images and fonts, one page per template, into a folder that opens offline. Not for a design system without the brand (/clone-design), a look invented from goals (/art-direct), or a working shop: scripts do not run in the copy."
kind: command
pack: ui-ux
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash]
---

# /grab-site <url> [<out-dir>]

Mirrors the real site into plain files. Needs only `python3`; no project. Full map: [`ui-sweep.md § The ui-ux command map`](ui-sweep.md).

**Say this before the first run:**
- One page per **template** (home, collection, product, cart, page, article), not every address.
- Nothing that needs JavaScript works: sliders, cart, search. A site drawn wholly in the browser gives only its empty shell.
- It carries the owner's content. Put in your own logo, products and text before any public use. Passing it off as theirs is out of scope.

**Arguments:** `--pages=/a,/b` (the first is `index`) · `--max-assets=<N>` (800; styles and fonts come before images) · `--delay=<seconds>` (1.0 per host; a longer `Crawl-delay` wins; lower it only on your own site) · `--plan` (page and file list only; [`plan-flag.md`](../../../snippets/plan-flag.md)). The output folder defaults to the host's name.

## Run

Write the script below once to `.claude/scripts/grab-site.py`, unchanged, then:

```bash
python3 .claude/scripts/grab-site.py <url> [out-dir] [--pages=...] [--max-assets=N] [--delay=SECONDS]
```

It obeys `robots.txt`, waits between requests, names itself honestly, and stops on a wall.

<details><summary>Bundled script — write verbatim to <code>.claude/scripts/grab-site.py</code></summary>

```python
#!/usr/bin/env python3
"""grab-site — faithful static mirror of a website (Shopify/storefront-friendly).
Grabs REAL html + css + images + fonts for one page per template family and
rewrites every remote reference to a local path so the folder opens offline.
It identifies itself honestly, obeys each host's robots.txt (RFC 9309) and waits between requests.
Usage:  grab-site.py <url> [out-dir] [--pages=/a,/b,/c] [--max-assets=N] [--delay=SECONDS]"""
import os, re, socket, sys, time, hashlib, urllib.request, urllib.parse, urllib.robotparser

socket.setdefaulttimeout(30)

if len(sys.argv) < 2 or sys.argv[1].startswith("-"):
    sys.exit("usage: grab-site.py <url> [out-dir] [--pages=/a,/b] [--max-assets=N] [--delay=SECONDS]")

START = sys.argv[1].rstrip("/")
P = urllib.parse.urlparse(START)
BASE = f"{P.scheme}://{P.netloc}"
argv = sys.argv[2:]
OUT = next((a for a in argv if not a.startswith("--")), P.netloc.split(":")[0])
PAGES_ARG = next((a.split("=", 1)[1] for a in argv if a.startswith("--pages=")), None)
MAX_ASSETS = int(next((a.split("=", 1)[1] for a in argv if a.startswith("--max-assets=")), "800"))
DELAY = float(next((a.split("=", 1)[1] for a in argv if a.startswith("--delay=")), "1.0"))
UA = "grab-site/1.1 (static design-reference mirror; python-urllib)"   # never a browser UA
WALL = ("just a moment", "enable javascript", "access denied", "cf-browser-verification",
        "captcha", "attention required", "checking your browser", "ddos-guard")

_robots, _last, ROBOTS_SKIPPED = {}, {}, set()

def robots(u):
    """The host's robots.txt. Unreachable (network error, 5xx) means complete disallow (RFC 9309 2.3.1.4)."""
    p = urllib.parse.urlparse(u); key = f"{p.scheme}://{p.netloc}"
    if key not in _robots:
        rp = urllib.robotparser.RobotFileParser(key + "/robots.txt")
        try: rp.read()
        except Exception: rp.disallow_all = True
        _robots[key] = rp
    return _robots[key]

def fetch(u, binary=False):
    rp = robots(u)
    if not rp.can_fetch(UA, u):
        ROBOTS_SKIPPED.add(u); raise PermissionError(f"robots.txt disallows {u}")
    host = urllib.parse.urlparse(u).netloc
    wait = max(DELAY, float(rp.crawl_delay(UA) or 0)) - (time.time() - _last.get(host, 0))
    if wait > 0: time.sleep(wait)
    _last[host] = time.time()
    req = urllib.request.Request(u, headers={"User-Agent": UA})
    with urllib.request.urlopen(req, timeout=30) as r:
        return r.read() if binary else r.read().decode("utf-8", "replace")

def norm(u, page):
    if not u: return None
    u = u.strip().strip('"\'').replace("&amp;","&")
    if u[:5] in ("data:", "javas") or u.startswith("#") or u.startswith("mailto"): return None
    if u.startswith("//"): return "https:" + u
    if u.startswith("http"): return u
    if u.startswith("/"):  return BASE + u
    return urllib.parse.urljoin(page, u)   # resolves against the PAGE, not the root

def looks_blocked(html):
    low = html.lower()
    # a genuine bot-wall / challenge page is SHORT (the challenge IS the whole page); a real
    # page can mention "captcha"/"enable javascript" in a widget/noscript and be huge — don't flag it.
    if len(html) < 4000 and any(w in low for w in WALL): return True
    # empty-shell: no stylesheet AND no images AND almost no text (a real page has at least one)
    if "<link" not in low and "<img" not in low and len(re.sub(r"<[^>]+>", "", html).strip()) < 200:
        return True
    return False

# ---- Capture gate: hard-fetch the FIRST page (runs even with --pages); HALT on failure/wall ----
def hard_first_fetch(path):
    url = BASE + path if path.startswith("/") else path
    try:
        html = fetch(url)
    except Exception as e:
        sys.exit(f"CAPTURE FAILED — {url} did not return real HTML ({e})")
    if looks_blocked(html):
        sys.exit(f"CAPTURE FAILED — {url} returned a bot-wall / empty shell, not real content. "
                 "The owner blocks automated clients; this script stops here (no browser UA, no challenge solving).")
    return url, html

def discover(home):
    is_shopify = ("cdn.shopify.com" in home) or ("Shopify" in home) or ('href="/cart' in home)
    pages = {"index": P.path or "/"}
    for key, pat in [("collection", r'/collections/[a-z0-9\-]+'),
                     ("product",    r'/products/[a-z0-9\-]+'),
                     ("page",       r'/pages/[a-z0-9\-]+'),
                     ("article",    r'/blogs/[a-z0-9\-]+/[a-z0-9\-]+')]:
        m = re.search(pat, home, re.I)
        if m: pages[key] = m.group(0)
    if is_shopify:
        pages.setdefault("cart", "/cart"); pages.setdefault("search", "/search?q=a")
    if len(pages) <= 2:   # generic (non-Shopify) fallback: harvest same-host internal links
        seen = set()
        for href in re.findall(r'<a[^>]+href=["\']([^"\']+)["\']', home, re.I):
            n = norm(href, BASE + "/")
            if not n or not n.startswith(BASE): continue
            path = urllib.parse.urlparse(n).path
            seg = path.strip("/").split("/")[0]
            if not seg or seg in seen or path in ("/", P.path): continue
            seen.add(seg); pages[("nav-" + seg)[:20]] = path
            if len(pages) >= 6: break
    return pages

if PAGES_ARG:
    plist = [p for p in PAGES_ARG.split(",") if p]
    first_url, first_html = hard_first_fetch(plist[0])
    PAGES = {("index" if i == 0 else f"page{i}"): p for i, p in enumerate(plist)}
else:
    first_url, first_html = hard_first_fetch(P.path or "/")
    PAGES = discover(first_html)

os.makedirs(os.path.join(OUT, "assets"), exist_ok=True)
_cache = {}
_prefetched = {first_url: first_html}

def local_name(u):
    path = urllib.parse.urlparse(u).path
    ext = (os.path.splitext(path)[1].split("?")[0] or ".bin")[:6]
    stem = re.sub(r"[^A-Za-z0-9]+", "-", os.path.basename(path).split("?")[0])[:40] or "asset"
    return f"{stem}-{hashlib.md5(u.encode()).hexdigest()[:10]}{ext}"

def grab_asset(u, page, depth=0):
    u = norm(u, page)
    if not u or u in _cache: return _cache.get(u)
    if len(_cache) >= MAX_ASSETS: return None
    try:
        is_css = ".css" in u.split("?")[0]
        raw = fetch(u, binary=not is_css)
    except Exception:
        return None
    name = local_name(u); _cache[u] = "assets/" + name
    if is_css and depth < 3:
        for ref in set(re.findall(r"url\(([^)]+)\)", raw)) | set(re.findall(r'@import\s+["\']([^"\']+)', raw)):
            child = grab_asset(urllib.parse.urljoin(u, ref.strip('"\' ')), u, depth + 1)
            if child: raw = raw.replace(ref, child.split("/")[-1])
        open(os.path.join(OUT, "assets", name), "w", encoding="utf-8").write(raw)
    else:
        open(os.path.join(OUT, "assets", name), "wb").write(raw if isinstance(raw, bytes) else raw.encode())
    return _cache[u]

def rewrite(html, page_url):
    # 1) CSS + fonts FIRST — the layout/colour/type skeleton is what makes it "look like the
    #    original"; grab it before images so a tight --max-assets never leaves an unstyled page.
    for m in set(re.findall(r'<link[^>]+href=["\']([^"\']+)["\']', html)):
        if ".css" in m or "font" in m:
            loc = grab_asset(m, page_url)
            if loc: html = html.replace(m, loc)
    # 2) IMAGES — src / data-src / background-image
    imgs = set(re.findall(r'(?:data-src|src)=["\']([^"\']+\.(?:png|jpe?g|webp|gif|svg|avif)[^"\']*)["\']', html, re.I))
    for m in re.findall(r'background-image:\s*url\(([^)]+)\)', html, re.I):
        imgs.add(m.strip('"\' '))
    for u in imgs:
        loc = grab_asset(u, page_url)
        if loc: html = html.replace(u, loc)
    # 3) SRCSET / DATA-SRCSET — localize EVERY candidate, not just the first
    for m in set(re.findall(r'(?:data-srcset|srcset)=["\']([^"\']+)["\']', html, re.I)):
        parts = []
        for cand in m.split(","):
            seg = cand.strip().split()
            if not seg: continue
            loc = grab_asset(seg[0], page_url); seg[0] = loc or seg[0]
            parts.append(" ".join(seg))
        html = html.replace(m, ", ".join(parts))
    # 4) promote lazy attrs to ONE working src/srcset (fix duplicate-src + blank data-srcset)
    def fix_img(mo):
        tag = mo.group(0)
        if re.search(r'\sdata-src=', tag, re.I):
            tag = re.sub(r'\ssrc=(["\']).*?\1', '', tag, count=1, flags=re.I)   # drop placeholder src
            tag = re.sub(r'\sdata-src=', ' src=', tag, count=1, flags=re.I)      # promote data-src -> src
        if re.search(r'\sdata-srcset=', tag, re.I):
            tag = re.sub(r'\sdata-srcset=', ' srcset=', tag, count=1, flags=re.I)
        if re.search(r'\ssrcset=', tag, re.I) and not re.search(r'\ssrc=', tag, re.I):
            sm = re.search(r'\ssrcset=(["\'])(.*?)\1', tag, re.I)
            if sm:
                first = sm.group(2).split(",")[0].strip().split(" ")[0]
                if first: tag = re.sub(r'\s*/?>$', f' src="{first}">', tag)
        return tag
    return re.sub(r'<img\b[^>]*>', fix_img, html, flags=re.I)

manifest = []
for name, path in PAGES.items():
    url = BASE + path if path.startswith("/") else path
    try:
        html = _prefetched.get(url) or fetch(url)
    except Exception as e:
        print(f"  page fail {name}: {e}"); continue
    open(os.path.join(OUT, f"{name}.html"), "w", encoding="utf-8").write(rewrite(html, url))
    manifest.append((name, path)); print(f"PAGE  {name:11} {path}")

if not manifest:
    sys.exit("CAPTURE FAILED — no pages could be grabbed")

# ---- real gate reporting (Asset-localization / Offline-open / Template-coverage) ----
idx = open(os.path.join(OUT, f"{manifest[0][0]}.html")).read()
css_local = len(re.findall(r'href="assets/[^"]+\.css"', idx))
img_local = len(re.findall(r'src="assets/[^"]+\.(?:png|jpe?g|webp|gif|svg|avif)"', idx, re.I))
img_assets = sum(1 for v in _cache.values() if re.search(r'\.(?:png|jpe?g|webp|gif|svg|avif)$', v, re.I))
remote_left = len(re.findall(r'(?:src|href)="https?://', idx)) + len(re.findall(r'(?:src|href)="//', idx))
cap_hit = len(_cache) >= MAX_ASSETS
links = "\n".join(f'<li><a href="{n}.html">{n}</a> <small>{p}</small></li>' for n, p in manifest)
open(os.path.join(OUT, "_gallery.html"), "w").write(
    f"<meta charset=utf8><h1>{P.netloc} — grabbed</h1><ul>{links}</ul>")
print(f"\nDONE  {BASE}  pages={len(manifest)}  assets={len(_cache)}  -> {OUT}/  (open _gallery.html)")
print(f"  localized: css={css_local} img-refs={img_local} img-assets={img_assets} · residual-remote-refs={remote_left}")
print(f"  robots: {len(ROBOTS_SKIPPED)} URL(s) skipped (disallowed or robots.txt unreachable) · delay {DELAY}s per host")
if css_local == 0: print("  WARN: no local CSS on the index page — layout may be wrong (assets blocked?)")
if img_assets == 0: print("  WARN: no images localized — the mirror will look empty")
if cap_hit: print(f"  WARN: --max-assets={MAX_ASSETS} cap hit — coverage is partial; raise it")
print("  limits: JS interactions not live (visual copy) · carries source content — swap your brand before shipping")
```
</details>

## Read what it prints

| Line | Meaning |
|---|---|
| `CAPTURE FAILED` | refused, missing, a bot wall or an empty shell. The owner said no to automated clients: stop. Use a page you saved in your own browser, ask the owner, or `/clone-design` on a screenshot |
| `localized: css=N img-refs=N img-assets=N` | `css=0` or no images: the copy is not done, and you say so |
| `residual-remote-refs=N` | still loaded from the site. High: do not say "opens offline" |
| `page fail <name>` | that template is missing |
| `robots: N skipped` | those files stay remote |
| `WARN: --max-assets` | partial: raise it or narrow `--pages` |

**Never** use a browser's name as the client, solve a challenge, retry against a wall, or fetch what `robots.txt` forbids.

## Output

Print the script's own `PAGE`, `DONE`, `localized:` and `WARN` lines, then the folder, `_gallery.html`, and the limits above. Delete the folder to undo. Next: `/redesign` or `/add-theme-variant` rebuilds it in your own language.
