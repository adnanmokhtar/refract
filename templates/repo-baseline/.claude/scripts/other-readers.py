#!/usr/bin/env python3
"""other-readers.py <diff file or -> [--root=.] [--top=12]
The files a change does NOT touch that work with the same names, the likeliest to be left behind first."""
import math, os, re, sys
from collections import Counter
opt = dict(a[2:].split('=', 1) for a in sys.argv[1:] if a.startswith('--') and '=' in a)
args = [a for a in sys.argv[1:] if not a.startswith('--')]
root = opt.get('root', '.'); top = int(opt.get('top', 15))
CODE = re.compile(r'\.(tsx?|jsx?|mjs|cjs|vue|svelte|py|rb|php|go|java|kt|cs|rs|swift|dart|scala|ex|sql|prisma|graphql|tf|ya?ml)$')
SKIP = re.compile(r'(^|/)(node_modules|dist|build|coverage|vendor|\.[^/]+)(/|$)|\.(spec|test|stories|d)\.|(^|/)(tests?|__tests__|migrations|fixtures|i18n|locales)(/|$)|test-data')
WORD = re.compile(r'[A-Za-z_$][A-Za-z0-9_$]{5,}')
norm = lambda w: w.replace('_', '').lower()
diff = (sys.stdin if args[0] == '-' else open(args[0], errors='replace')).read()
touched, words, cur, file_ok = set(), Counter(), None, False
for l in diff.split('\n'):
    if l.startswith('+++ ') or l.startswith('--- '):
        p = l[4:].split('\t')[0]; p = re.sub(r'^[ab]/', '', p)
        if p != '/dev/null': touched.add(p)
        file_ok = bool(CODE.search(p)) and not SKIP.search(p); continue
    if not file_ok or l.startswith('@@') or re.match(r'[+\- ]\s*(import\b|//|\*|/\*|#|--)', l): continue
    weight = 3 if l[:1] in '+-' else 1
    for w in set(WORD.findall(l)):
        if re.search(r'[a-z][A-Z]|_', w): words[norm(w)] = max(words[norm(w)], weight)
files = {}
for d, ds, fs in os.walk(root):
    rel = os.path.relpath(d, root); ds[:] = [x for x in ds if not SKIP.search(os.path.normpath(os.path.join(rel, x)) + '/')]
    for f in fs:
        p = os.path.normpath(os.path.join(rel, f))
        if CODE.search(p) and not SKIP.search(p):
            try: files[p] = open(os.path.join(root, p), errors='replace').read()
            except OSError: pass
df, has = Counter(), {}
for p, t in files.items():
    s = {norm(w) for w in WORD.findall(t)} & words.keys(); has[p] = s; df.update(s)
N = len(files) or 1; cap = max(20, N // 60)
value = {w: words[w] * math.log(N / df[w]) ** 2 for w in words if 1 < df[w] <= cap}
score = {p: sum(value[w] for w in s & value.keys()) for p, s in has.items() if p not in touched}
rank = sorted((p for p in score if score[p] > 0), key=lambda p: -score[p])
if 'find' in opt:
    for f in opt['find'].split(','): print(f.split('/')[-1], next((i + 1 for i, p in enumerate(rank) if p == f), None), 'of', len(rank))
    sys.exit()
for p in rank[:top]:
    shared = sorted(has[p] & value.keys(), key=lambda w: -value[w])[:4]
    lines = files[p].split('\n'); out = []
    for w in shared:
        n = next((i for i, l in enumerate(lines) if not re.match(r'\s*(import\b|//|\*)', l) and any(norm(x) == w for x in WORD.findall(l))), None)
        if n is not None: out.append((n + 1, next(x for x in WORD.findall(lines[n]) if norm(x) == w)))
    print(p + '  ' + ', '.join(f'{x}:{n}' for n, x in sorted(out)))
