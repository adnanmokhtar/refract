#!/usr/bin/env python3
"""dead-names.py <root> <entry-regex>: two lanes a file search cannot give.

1c  exported or top-level names (TS, JS, Python, Go) that no other line of the tree holds, tests and config included.
4b  on/off keys the code reads from the environment, with every value any committed file gives them.
Candidates only: a loader, a decorator, a string token or a public API can still reach a name. Standard library, read-only.
"""
import collections, os, re, subprocess, sys


def git_walk(root, **kw):
    """os.walk without the folders git ignores under root (backups, other checkouts, tool output), as rg does.
    .claude, ai and docs are read even when a project keeps them out of git; no git: every folder is read."""
    skip = set()
    try:
        r = subprocess.run(['git', '-C', root, 'ls-files', '--others', '--ignored', '--exclude-standard', '--directory', '-z'],
                           capture_output=True, timeout=60, env=dict(os.environ, GIT_OPTIONAL_LOCKS='0'))
        if r.returncode == 0:
            skip = set(os.path.normpath(os.path.join(root, x)) for x in r.stdout.decode('utf-8', 'replace').split('\0')
                       if x.endswith('/') and x != './' and x.split('/')[0] not in ('.claude', 'ai', 'docs'))
    except (OSError, subprocess.SubprocessError):
        pass
    for dp, dns, fns in os.walk(root, **kw):
        dns[:] = [d for d in dns if os.path.normpath(os.path.join(dp, d)) not in skip]
        yield dp, dns, fns

root, entry = sys.argv[1], re.compile(sys.argv[2])
SKIP = {'node_modules', 'vendor', 'dist', 'build', '.next', 'target', '.venv', 'venv', '.git', 'coverage', '__pycache__'}
TEXT = re.compile(r'\.(?:[cm]?[jt]sx?|vue|svelte|py|go|ya?ml|json|toml|ini|cfg|env|properties|sh|html|tf|gradle|xml|mod)$|^(?:\.env[\w.]*|Dockerfile[\w.]*|Makefile|Procfile)$')
LOCK = re.compile(r'(?:lock\.(?:json|ya?ml)|\.lock|\.min\.\w+)$')
TEST = re.compile(r'(^|/)(tests?|__tests__|specs?|e2e|__mocks__|mocks|fixtures|testdata|stories)/|\.(spec|test|e2e-spec|stories)\.|(^|/)(test_[^/]*|[^/]*_test|conftest)\.\w+$')
SHIP = re.compile(r'(^|/)(generated|__generated__|migrations|seeds|scripts|docs|ai)/|\.d\.ts$')
DECL = {
    'js': re.compile(r'^\s*export\s+(?:default\s+)?(?:declare\s+)?(?:abstract\s+)?(?:async\s+)?(?:function\s*\*?|class|const|let|interface|type|enum)\s+([A-Za-z_$][\w$]*)'),
    'py': re.compile(r'^(?:async\s+)?(?:def|class)\s+([A-Za-z_]\w*)'),
    'go': re.compile(r'^(?:func|type)\s+([A-Za-z_]\w*)')}
LANG = lambda f: 'js' if re.search(r'\.[cm]?[jt]sx?$', f) else 'py' if f.endswith('.py') else 'go' if f.endswith('.go') else None
WORD = re.compile(r'[A-Za-z_$][\w$]*')
READ = re.compile(r'(?:process\.env|import\.meta\.env)(?:\.|\[["\'])([A-Z][A-Z0-9_]+)|os\.(?:environ(?:\.get)?[\[(]|getenv\(|Getenv\(|LookupEnv\()\s*["\']([A-Z][A-Z0-9_]+)')
SWITCH = {'true', 'false', 'on', 'off', 'yes', 'no', '0', '1', 'enabled', 'disabled'}

files = []
for d, ds, fs in git_walk(root):
    ds[:] = sorted(x for x in ds if x not in SKIP)
    for f in sorted(fs):
        p = os.path.relpath(os.path.join(d, f), root).replace(os.sep, "/")
        if TEXT.search(f) and not LOCK.search(f) and os.path.getsize(os.path.join(root, p)) < 1_000_000: files.append(p)

seen, tests, decl, reads, given = collections.Counter(), collections.Counter(), [], collections.defaultdict(list), collections.defaultdict(list)
for p in files:
    lines = open(os.path.join(root, p), encoding='utf8', errors='replace').read().split('\n')
    lang, test = LANG(p), bool(TEST.search(p))
    for i, l in enumerate(lines, 1):
        for w in WORD.findall(l): (tests if test else seen)[w] += 1
        if lang and not test:
            for a, b in READ.findall(l): reads[a or b].append(f'{p}:{i}')
            m = None if SHIP.search(p) else DECL[lang].match(l)
            if m and not (lang == 'py' and i > 1 and lines[i - 2].startswith('@')) and m.group(1) not in ('main', 'init'): decl.append((p, i, m.group(1)))
        if not lang and not test:
            m = re.match(r'^\s*(?:export\s+|ENV\s+|-\s+)?["\']?([A-Z][A-Z0-9_]+)["\']?\s*[:=]\s*["\']?([^"\'#,\s]*)', l)
            if m: given[m.group(1)].append((m.group(2), f'{p}:{i}'))
            m = re.match(r'^\s*-?\s*name:\s*["\']?([A-Z][A-Z0-9_]+)', l)
            v = m and i < len(lines) and re.match(r'^\s*value:\s*["\']?([^"\'#\s]*)', lines[i])
            if v: given[m.group(1)].append((v.group(1), f'{p}:{i + 1}'))

rows = [(p, i, n) for p, i, n in decl if seen[n] == 1]
print(f'== 1c names declared once and held by no other shipped line ({len(rows)} of {len(decl)}; first 80)')
for p, i, n in rows[:80]:
    print(f"{p}:{i}: {n}{'  TEST-ONLY' if tests[n] else ''}{'  (entry file: its runner may load it)' if entry.search(p) else ''}")
print('\n== 4b on/off keys the code reads, and every value a committed file gives them')
for k in sorted(reads):
    vals = {v.lower() for v, _ in given[k]}
    if not vals - {''} and not re.search(r'FEATURE|FLAG|ENABLE|DISABLE|^USE_|_ON$|_OFF$', k): continue
    if vals - SWITCH - {''}: continue
    where = ', '.join(f"{v or '(empty)'} at {w}" for v, w in given[k]) or 'given by no committed file'
    print(f"{reads[k][0]}: {k}: {'ONE VALUE: ' if len(vals) == 1 else ''}{where}")
