#!/usr/bin/env bash
# docstring-coverage.sh [root] : public symbols, their doc comments, and where a comment contradicts its signature
# Every row is a candidate, never a finding. A § or number that opens a row is the class in SKILL.md.
# A tool or lane that did not run prints NOT-RUN, BLOCKED or N/A with the reason: that is never a clean result.
# Writes nothing into the root; working files go to a new folder under $TMPDIR. bash 3.2 and later.
# Windows (Git Bash): Python ends its lines with CRLF, and `python3` is often the shop's empty stub beside a real `python`.
[[ ! ${OSTYPE:-} =~ ^(msys|cygwin) ]] || python3() {
  local p; p=$(type -P python3) || p=""
  case "$p" in "" | */WindowsApps/*) p=python ;; esac
  PYTHONUTF8=1 "$p" "$@" | tr -d '\r'; return "${PIPESTATUS[0]}"
}
here="$(cd "$(dirname "$0")" && pwd)"
root="${1:-.}"; cd "$root" 2>/dev/null || { echo "NOT-RUN: no such folder: $root" >&2; exit 2; }
command -v rg >/dev/null 2>&1 || echo "NOT-RUN: ripgrep (rg) is not installed: every search below prints BLOCKED. Read the files with the questions in SKILL.md."

OUT="$(mktemp -d "${TMPDIR:-/tmp}/docstring.XXXXXX")"; export GIT_OPTIONAL_LOCKS=0 CI=true DO_NOT_TRACK=1; : > "$OUT/stamp"
ck() { [ "$2" -lt 2 ] || echo "$1 BLOCKED (rg exit $2) — the class is blocked, never 0 hits"; }
X=(-g '!**/node_modules/**' -g '!**/{dist,build,vendor,.venv,target,coverage,generated,__generated__}/**' -g '!**/{test,tests,__tests__,spec,fixtures,testdata}/**')
# P1. What is published (DD-1 severity) and where each package's public entry is.
rg -n --pcre2 '"(?:private|main|types|exports|name)"\s*:' -g '**/package.json' "${X[@]}" .; ck P1a $?
rg -n --pcre2 '^\[project\]|^name\s*=|^__all__\s*=|^\[lib\]|^publish\s*=\s*false' -g '**/pyproject.toml' -g '**/Cargo.toml' -g '**/__init__.py' "${X[@]}" .; ck P1b $?
# P2. The convention and the gates the repo already declares (mirror them; a silenced gate is a §1 row, not a style note).
rg -n --pcre2 '\[tool\.(?:interrogate|pydoclint)\]|fail[-_]under|pydocstyle|convention\s*=|select\s*=.*\bD\d*\b|"?notDocumented"?|treatValidationWarningsAsErrors|invalidLink|ae-undocumented|eslint-plugin-jsdoc|jsdoc/|missing_docs|broken_intra_doc_links|-Xdoclint|public_member_api_docs|\bexported\b' -g '*.{toml,cfg,ini,json,jsonc,yml,yaml,mjs,cjs,js,ts,rs,gradle,kts,xml}' -g '!**/package-lock.json' -g '!**/pnpm-lock.yaml' "${X[@]}" .; ck P2 $?
# P3. The stdlib census: public symbols, their doc comments, and the comment-vs-signature contradictions (§1–§3 candidates).
# The program text is written from inside the working folder: bash keeps a here-document in a folder it can write to, and the root may be read-only.
( cd "$OUT" && cat > census.py <<'PY'
import ast, json, os, re, sys
PRUNE = {'node_modules', 'dist', 'build', '.venv', 'venv', 'target', 'tests', 'test', '__tests__', 'spec', 'fixtures', 'generated', '.git'}
def walk(top):
    for d, ds, fs in os.walk(top):
        ds[:] = [x for x in ds if x not in PRUNE and not x.startswith('.')]
        yield d, fs
pkgs = [p for p in sys.argv[1].split(',') if p] or sorted({d for d, fs in walk('.') for f in fs if f in ('package.json', 'pyproject.toml')})
def out(c, f, *r): print('\t'.join([c, os.path.normpath(f)] + [str(x) for x in r]))
for pk in pkgs:
    pj = os.path.join(pk, 'package.json'); pub = 'app'
    if os.path.isfile(pj):
        m = json.load(open(pj)); pub = 'private' if m.get('private') else 'published'
        entry = next((os.path.join(pk, c) for c in ('src/index.ts', 'src/index.tsx', 'index.ts', 'src/index.js') if os.path.isfile(os.path.join(pk, c))), None)
        if not entry: continue
        files, seen = [entry], set()
        while files:
            f = files.pop()
            if f in seen or not os.path.isfile(f): continue
            seen.add(f); t = open(f, encoding='utf-8', errors='replace').read(); L = t.split('\n')
            for rel in re.findall(r'export\s+(?:\*|\{[^}]*\})\s+from\s+[\'"](\.[^\'"]+)[\'"]', t):
                b = os.path.normpath(os.path.join(os.path.dirname(f), re.sub(r'\.(?:js|mjs|cjs)$', '', rel))); files += [b + e for e in ('.ts', '.tsx', '/index.ts')]
            names = set(re.findall(r'export\s+(?:declare\s+)?(?:async\s+)?(?:function|class|const|interface|type|enum)\s+(\w+)', t))
            for i, l in enumerate(L):
                m2 = re.match(r'\s*export\s+(?:declare\s+)?(?:default\s+)?(?:async\s+)?(function|class|const|interface|type|enum)\s+(\w+)\s*(?:<[^>]*>)?\s*(\(([^)]*)\))?', l)
                member = not m2 and re.match(r'\s+(?:public\s+|static\s+|async\s+)*(?!if\b|for\b|while\b|switch\b|return\b|catch\b)(method)?(\w+)\s*(\(([^)]*)\))\s*(?::[^{=]*)?\{\s*$', l)
                if member: m2 = member   # a class member: graded for DD-2 / DD-3 only, never DD-1
                if not m2: continue
                j = i - 1
                while j >= 0 and (L[j].strip().startswith('@') and not L[j].strip().startswith('@param')): j -= 1
                doc = ''
                if j >= 0 and L[j].strip().endswith('*/'):
                    k = j
                    while k >= 0 and '/**' not in L[k]: k -= 1
                    doc = '\n'.join(L[k:j + 1]) if k >= 0 else ''
                if re.search(r'@internal|@hidden|@inheritDoc', doc): continue
                if not doc:
                    if not member: out('DD-1', f, i + 1, m2.group(2), pub, 'no doc comment')
                    continue
                params = [re.sub(r'[?:=\s].*$', '', p.strip().lstrip('.')) for p in (m2.group(4) or '').split(',') if p.strip()]
                for dp in re.findall(r'@param\s+(?:\{[^}]*\}\s+)?\[?(\w+)', doc):
                    if m2.group(4) is not None and dp not in params:
                        at = next((k + 1 for k in range(i - 1, -1, -1) if re.search(r'@param\s+(?:\{[^}]*\}\s+)?\[?' + dp + r'\b', L[k])), i + 1)
                        out('DD-2', f, at, '%s @param %s' % (m2.group(2), dp), pub, 'not in the signature (%s)' % ', '.join(params))
                for ln in re.findall(r'\{@link(?:code|plain)?\s+([\w.]+)', doc):
                    if ln.split('.')[0] not in names and not re.search(r'\b(?:class|interface|type|function|const|enum|import)\b[^\n]*\b' + re.escape(ln.split('.')[0]) + r'\b', t):
                        at = next((k + 1 for k in range(i - 1, -1, -1) if '{@link' in L[k] and ln in L[k]), i + 1)
                        out('DD-3', f, at, '{@link %s}' % ln, pub, 'no such symbol in this module or its imports')
    elif os.path.isfile(os.path.join(pk, 'pyproject.toml')):
        pub = 'published' if re.search(r'^\[project\]', open(os.path.join(pk, 'pyproject.toml')).read(), re.M) else 'app'
        defined = {n.name for d, fs in walk(pk) for fn in fs if fn.endswith('.py') for n in ast.walk(ast.parse(open(os.path.join(d, fn), encoding='utf-8', errors='replace').read())) if isinstance(n, (ast.FunctionDef, ast.AsyncFunctionDef, ast.ClassDef))}
        for d, fs in walk(pk):
            for fn in fs:
                if not fn.endswith('.py'): continue
                src = open(os.path.join(d, fn), encoding='utf-8', errors='replace').read().split('\n')
                for k, x in enumerate(src):   # DD-3: mkdocstrings [text][pkg.name] and Sphinx :func:`name` targets
                    for ref in re.findall(r'\]\[([\w.]+)\]|:(?:func|class|meth|obj):`~?([\w.]+)`', x):
                        r = (ref[0] or ref[1]).split('.')[-1]
                        if r and r not in defined: out('DD-3', os.path.join(d, fn), k + 1, r, pub, 'xref target defined nowhere in the package')
        for d, fs in walk(pk):
            for fn in fs:
                if not fn.endswith('.py') or fn.startswith('test'): continue
                f = os.path.join(d, fn); tree = ast.parse(open(f, encoding='utf-8', errors='replace').read())
                allv = next((n.value for n in tree.body if isinstance(n, ast.Assign) and any(getattr(t_, 'id', '') == '__all__' for t_ in n.targets)), None)
                allow = {e.value for e in getattr(allv, 'elts', []) if isinstance(e, ast.Constant)} if allv is not None else None
                for n in tree.body:
                    if not isinstance(n, (ast.FunctionDef, ast.AsyncFunctionDef, ast.ClassDef)) or n.name.startswith('_'): continue
                    if allow is not None and n.name not in allow: continue
                    doc = ast.get_docstring(n)
                    if not doc: out('DD-1', f, n.lineno, n.name, pub, 'no docstring'); continue
                    if isinstance(n, ast.ClassDef): continue
                    sig = [a.arg for a in n.args.args + n.args.kwonlyargs if a.arg not in ('self', 'cls')]
                    m3 = re.search(r'(?ms)^(?:Args|Arguments|Parameters)\s*:?\s*\n(?:-+\n)?(.*?)(?:\n\s*\n|\Z)', doc)
                    named = re.findall(r'(?m)^\s{0,8}(\w+)\s*(?:\([^)]*\))?\s*:', m3.group(1)) if m3 else []
                    raw = n.body[0].value.value.split('\n'); d0 = n.body[0].lineno
                    for p in named:
                        if p not in sig: out('DD-2', f, d0 + next((k for k, x in enumerate(raw) if re.match(r'\s*' + p + r'\s*(?:\([^)]*\))?\s*:', x)), 0), '%s Args %s' % (n.name, p), pub, 'not in the signature (%s)' % ', '.join(sig))
                    for p in (sig if named else []):
                        if p not in named: out('DD-2', f, n.lineno, '%s Args omits %s' % (n.name, p), pub, 'parameter undocumented while others are')
PY
) || echo "NOT-RUN: could not write census.py into $OUT: its rows below are missing, not clean"
python3 -I "$OUT/census.py" "${PKGS:-}" > "$OUT/census.tsv"
echo "census: $(wc -l < "$OUT/census.tsv" | tr -d ' ') rows"; cut -f1,5 "$OUT/census.tsv" | sort | uniq -c
# Tool lanes, scratch copy only (each NOT-RUN when its binary is absent; never npx -y).
mkdir "$OUT/copy" && git archive HEAD | tar -x -C "$OUT/copy"
[ -x node_modules/.bin/typedoc ] && { (cd "$OUT/copy" && "$OLDPWD/node_modules/.bin/typedoc" --validation.notDocumented --validation.invalidLink --treatValidationWarningsAsErrors --out "$OUT/typedoc" > "$OUT/typedoc.txt" 2>&1); echo "typedoc exit $? (non-zero = warnings promoted: read the rows)"; } || echo "typedoc NOT-RUN (not installed)"
PY_BIN=python3; [ -x .venv/bin/python ] && PY_BIN="$PWD/.venv/bin/python"
"$PY_BIN" -m pydoclint --version >/dev/null 2>&1 && { (cd "$OUT/copy" && "$PY_BIN" -m pydoclint --quiet . > "$OUT/pydoclint.txt" 2>&1); echo "pydoclint exit $?"; } || echo "pydoclint NOT-RUN (not installed)"
"$PY_BIN" -m interrogate --version >/dev/null 2>&1 && { (cd "$OUT/copy" && "$PY_BIN" -m interrogate -v --fail-under 0 . > "$OUT/interrogate.txt" 2>&1); echo "interrogate exit $? — $(grep -m1 -i 'actual' "$OUT/interrogate.txt")"; } || echo "interrogate NOT-RUN (not installed)"
command -v cargo >/dev/null && [ -f Cargo.toml ] && { (cd "$OUT/copy" && CARGO_TARGET_DIR="$OUT/target" RUSTFLAGS="-W missing_docs" RUSTDOCFLAGS="-D rustdoc::broken_intra_doc_links" cargo doc --no-deps --offline > "$OUT/rustdoc.txt" 2>&1); echo "rustdoc exit $?"; } || echo "rustdoc N/A or NOT-RUN"
find . -newer "$OUT/stamp" -type f -not -path './node_modules/*' -not -path './.git/*' | head -3; echo "write check done (empty = nothing written)"
echo "== rows: $OUT/census.tsv (first 200)"; head -200 "$OUT/census.tsv"
