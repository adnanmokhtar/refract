#!/usr/bin/env bash
# parity-proof-scan.sh: candidates for weakened parity evidence (classes 1 to 5). Read-only; prints groups of file:line, never a finding.
# Usage: parity-proof-scan.sh [v2-root] [v1-root] [migration-dir]     Leave v1-root out for solo mode (recorded V1 inventory).
# Env: BASE=<ref> TI=<test-integrity.py> GATES_TSV=<gated-suites.tsv> EVID=<dir of CI logs>. The same names V2, V1 and MIG work as variables too.
# Exit: 0 ran, 2 bad root, 3 ripgrep missing or built without PCRE2. Bash 3.2. A BLOCKED or NOT-RUN line means nobody looked at that class.
# Windows (Git Bash): Python ends its lines with CRLF, and `python3` is often the shop's empty stub beside a real `python`.
[[ ! ${OSTYPE:-} =~ ^(msys|cygwin) ]] || python3() {
  local p; p=$(type -P python3) || p=""
  case "$p" in "" | */WindowsApps/*) p=python ;; esac
  PYTHONUTF8=1 "$p" "$@" | tr -d '\r'; return "${PIPESTATUS[0]}"
}
HERE="$(cd "$(dirname "$0")" && pwd)"
rg --pcre2-version >/dev/null 2>&1 || { echo "NOT-RUN: every group (ripgrep with PCRE2 is not installed). Search by hand with the page's class list."; exit 3; }
rg() { command rg --sort path "$@"; }   # stable order, so two runs compare
say() { printf '\n== %s\n' "$1"; }
V2="${1:-${V2:-.}}"; V1="${2:-${V1:-}}"; MIG="${3:-${MIG:-$V2/ai/migration}}"; TI="${TI:-$V2/.claude/scripts/test-integrity.py}"; EVID="${EVID:-}"
abs() { (cd "$(dirname "$1")" 2>/dev/null && printf '%s/%s\n' "$(pwd)" "$(basename "$1")") || printf '%s\n' "$1"; }
MIG=$(abs "$MIG"); TI=$(abs "$TI"); [ -n "$V1" ] && V1=$(abs "$V1"); [ -n "$EVID" ] && EVID=$(abs "$EVID"); [ -n "$GATES_TSV" ] && GATES_TSV=$(abs "$GATES_TSV"); cd "$V2" || exit 2
OUT="$(mktemp -d "${TMPDIR:-/tmp}/parity-proof.XXXXXX")"; export GIT_OPTIONAL_LOCKS=0; mkdir "$OUT/none"; : > "$OUT/stamp"
ck() { [ "$2" -lt 2 ] || echo "$1 BLOCKED (rg exit $2): the class is blocked, never 0 hits"; }
TOP=$(git rev-parse --show-toplevel 2>/dev/null); BASE="${BASE:-$(git merge-base HEAD origin/HEAD 2>/dev/null || git merge-base HEAD origin/main 2>/dev/null || git merge-base HEAD main 2>/dev/null)}"
[ -n "$BASE" ] && [ "$(git rev-parse "$BASE" 2>/dev/null)" = "$(git rev-parse HEAD 2>/dev/null)" ] && BASEHEAD=1   # the merge-base of a checkout of main is HEAD
echo "git: ${TOP:-none} · base: ${BASE:-none (PF1 blocked: pass BASE=<ref>)}${BASEHEAD:+ (= HEAD)} · V1: ${V1:-none (solo)} · evidence: ${EVID:-none} · TI: $TI"
# Test trees ARE the subject here: no test/spec exclusion; dependencies and build output only.
X=(-g '!**/{node_modules,vendor,dist,build,coverage,.git}/**')
say '0. The V1-pinned set: test-map.tsv rows, files that drive V1 (describeV1, V1_REPO_PATH, "V1-pinned"), goldens recorded from V1.'
rg -l --pcre2 '\bdescribeV1\b|\bV1_REPO_PATH\b|\bHAS_V1\b|V1-pinned|"recorded_from"\s*:' -g '*.{ts,tsx,js,mjs,py,rb,php,go,java,kt,json}' "${X[@]}" . > "$OUT/pinned.txt"; ck PF0 $?
: > "$OUT/mapped.txt"; [ -f "$MIG/test-map.tsv" ] && awk -F'\t' 'NR>1 && $3 != "-" {sub(/::.*/, "", $3); print $3}' "$MIG/test-map.tsv" | while read -r p; do [ -n "$TOP" ] && [ -f "$TOP/$p" ] && (cd "$TOP" && printf '%s\n' "$p"); done > "$OUT/mapped.txt"
echo "V1-pinned files: $(wc -l < "$OUT/pinned.txt") by marker, $(wc -l < "$OUT/mapped.txt" 2>/dev/null || echo 0) by test-map.tsv"
say '1. The port diff against the pinned set: test-integrity.py rows, every changed line, build-config skips, coverage evidence.'
PRE=$(git rev-parse --show-prefix 2>/dev/null); { sed "s#^\./#$PRE#" "$OUT/pinned.txt"; cat "$OUT/mapped.txt" 2>/dev/null; } | sort -u > "$OUT/pinned.rel"
if [ -z "$TOP" ] || [ -z "$BASE" ]; then echo "PF1 blocked (no git base: pass BASE=<ref>)"
elif [ -n "$BASEHEAD" ]; then echo "PF1 N/A (BASE = HEAD: no port diff to read: pass BASE=<the port PR's base>)"
elif [ ! -f "$TI" ]; then echo "PF1 blocked (test-integrity.py not found at $TI: pass TI=<path>)"
elif [ ! -s "$OUT/pinned.rel" ]; then echo "PF1 N/A (no V1-pinned test or golden found)"
else
  python3 -I "$TI" --base="$BASE" --repo="$TOP" > "$OUT/ti.txt"; echo "test-integrity exit $? (0 none · 1 rows · 2 error); rows on the V1-pinned set:"
  rg -F -f "$OUT/pinned.rel" "$OUT/ti.txt"; ck PF1a $?
  (cd "$TOP" && git diff -U0 "$BASE" -- $(cat "$OUT/pinned.rel")) | awk '/^\+\+\+ /{f=substr($2,3)} /^@@/{split($3,a,/[+,]/); n=a[2]} /^\+[^+]/{print "PF1 " f ":" n ": " substr($0,1,110); n++}'
  (cd "$TOP" && git diff -U0 "$BASE" -- '*vitest.config*' '*jest.config*' '*playwright.config*' 'pom.xml' '*build.gradle*' 'pytest.ini' 'pyproject.toml' 'phpunit.xml*' '*package.json' '.github/workflows/*') | rg -n --pcre2 '^\+.*(?:exclude|testPathIgnore|--passWithNoTests|skipTests|maven\.test\.skip|-k\s+["\x27]not|--deselect|\|\|\s*true|continue-on-error)' -; ck PF1c $?
fi
for E in "$EVID" coverage; do [ -d "$E" ] && rg -n -H -i --pcre2 'line coverage|coverage[^\n]{0,40}(?:→|->|drop)|\b\d+\s+skipped\b|executed|new skip' "$E"; done
say '2. Corpus reach: each corpus that names its V1 entry, the V1 conditions in that function, and whether any case takes each branch.'
rg --files -g '**/corpus/**/*.json' -g '*.corpus.json' "${X[@]}" . > "$OUT/corpus.txt"; ck PF2 $?
say '3. Recorded V1 bugs: contracts whose Known V1 bugs say none; V1 quirk shapes on those features; V2 shapes that "fix" them.'
if [ -d "$MIG" ]; then rg -n -H -A2 --pcre2 '^#+\s*Known V1 bugs' -g '*.md' "$MIG"; ck PF3a $?; else echo "PF3 N/A (no $MIG: no contracts to read)"; fi
P3V1=none; [ -n "$V1" ] && { [ -f "$V1/composer.json" ] && P3V1=laravel; [ -d "$V1/supabase/migrations" ] && P3V1=supabase; }   # V1 quirk shapes by V1 stack, never 0 files silently
case "$P3V1" in
  laravel) rg -n -H --pcre2 'array_filter\((?![^;\n]*array_values)|[\x27"]like[\x27"]\s*,\s*[\x27"]%[\x27"]\s*\.\s*\$|\bjson_encode\(\s*\$\w+\s*\)(?![^;\n]*JSON_)|==\s*(?:null|0|[\x27"]{2})\b' -g '*.php' -g '!**/{vendor,tests,database,lang,docs}/**' "$V1"; ck PF3b $?;;
  supabase) rg -n -H -i --pcre2 '\bi?like\s+\x27%\x27\s*\|\||\.i?like\(\s*[\x27"][\w.]+[\x27"]\s*,\s*`%\$\{|\bnullif\(\s*\w+\s*,\s*\x27\x27\s*\)|\bjsonb?_strip_nulls\(' -g '*.{sql,ts}' -g '!**/{node_modules,tests,docs}/**' "$V1/supabase"; ck PF3b $?;;
  *) echo "PF3b N/A (V1 stack $P3V1: reads Laravel PHP or Supabase SQL and edge functions; a Rails, Django or Spring V1 prints N/A)";;
esac
rg -n -H --pcre2 '\bescape_?[Ll]ike\b|replace\(\s*/\[[^\]]*%[^\]]*\]/' -g '*.{ts,js}' -g '!**/{node_modules,test,tests,__tests__}/**' .; ck PF3c $?
say '4. V1-gated suites (testing suite-execution-scan §2c gated-suites.tsv when that pack ran; else the built-in helper grep).'
if [ -n "$GATES_TSV" ] && [ -f "$GATES_TSV" ]; then awk -F'\t' '$1=="v1"' "$GATES_TSV" > "$OUT/gates.tsv"; echo "gates from $GATES_TSV: $(wc -l < "$OUT/gates.tsv") v1 rows"
else rg -n -H --pcre2 '(?:const|let|var)\s+(\w+)\s*(?::[^=\n]+)?=\s*[^;\n?]*V1[^;\n?]*\?\s*(?:describe|it|test)\s*:\s*(?:describe|it|test)\.skip\b|\b(?:describe|it|test)\.skipIf\([^)\n]*V1|skipif\([^)\n]*V1' -g '*.{ts,tsx,js,mjs,py}' "${X[@]}" . > "$OUT/gates.txt"; ck PF4 $?; cat "$OUT/gates.txt"; fi
rg --files -g '.github/workflows/*.y*ml' -g '.gitlab-ci*.yml' -g '.circleci/*.yml' -g 'azure-pipelines*.yml' -g 'bitbucket-pipelines.yml' --hidden . > "$OUT/ci.txt"; ck PF4ci $?
say '5. Comparator: tolerance files and comparator code (both-raise, status-only); committed loosening since the base.'
rg --files -g '*tolerance*.{json,yaml,yml}' "${X[@]}" . > "$OUT/tol.txt"; ck PF5 $?
rg --files -g 'package.json' "${X[@]}" . > "$OUT/pkg.txt"; ck PF4pkg $?
rg -n -H --pcre2 'control[- ]vs[- ]control|calibrat\w*|primary\W+secondary|v1\W+vs\W+v1' -i -g '*.{ts,js,py,json,md}' "${X[@]}" . > "$OUT/cal.txt"; ck PF5cal $?; head -5 "$OUT/cal.txt"; [ -s "$OUT/cal.txt" ] || echo "PF5 no control-vs-control (V1-vs-V1) run found: every ignore key is uncalibrated"
[ -n "$BASE" ] && [ -s "$OUT/tol.txt" ] && git log --format='%h %s' "$BASE"..HEAD -- $(sed 's#^\./##' "$OUT/tol.txt") | sed 's/^/PF5 committed tolerance change: /'
cat > "$OUT/pf.py" <<'PY'
import json, os, re, sys
out, v1, gtsv = sys.argv[1], sys.argv[2], sys.argv[3]
rd = lambda p: open(p, errors='replace').read() if p and os.path.exists(p) else ''
ls = lambda f: [l.strip() for l in rd(os.path.join(out, f)).splitlines() if l.strip()]
floor = (re.findall(r'(?i)v1_?[Bb]ranch_?[Ff]loor\W+([\d.]+)', ' '.join(rd(p) for p in ls('corpus.txt') + [os.path.join(os.path.dirname(os.path.dirname(c)), 'parity.config.ts') for c in ls('corpus.txt')])) or ['undeclared'])[0]
snake = lambda n: re.sub(r'(?<!^)([A-Z])', r'_\1', n).lower()
for c in ls('corpus.txt'):                                         # 2. V1 branches the corpus never takes
    try: d = json.loads(rd(c))
    except ValueError: continue
    ent, cases = d.get('v1_entry', ''), d.get('cases', [])
    ln = next((i for i, l in enumerate(rd(c).splitlines(), 1) if '"cases"' in l), 1)
    if '::' not in ent: print('PF2 %s:%d %d cases, no v1_entry: V1 branch reach unknown (floor %s)' % (c, ln, len(cases), floor)); continue
    if not v1: print('PF2 %s:%d %s: V1 tree absent — Unconfirmed-solo' % (c, ln, ent)); continue
    f, fn = ent.split('::'); src = rd(os.path.join(v1, f))
    m = re.search(r'function\s+%s\s*\([^)]*\)[^{]*\{' % re.escape(fn), src)
    if not m: print('PF2 %s:%d %s: function not found in V1' % (c, ln, ent)); continue
    body, depth, i = '', 1, m.end()
    while depth and i < len(src): depth += {'{': 1, '}': -1}.get(src[i], 0); body += src[i]; i += 1
    for var, op, num in re.findall(r'if\s*\(\s*\$(\w+)\s*(<=|>=|<|>|===|==|!==|!=)\s*(-?\d+(?:\.\d+)?)\s*\)', body):
        key = next((k for k in (cases[0] if cases else {}) if k in (var, snake(var))), None)
        if key is None: print('PF2 %s:%d %s if ($%s %s %s): no corpus field maps to $%s' % (c, ln, ent, var, op, num, var)); continue
        test = lambda x: eval('%r %s %s' % (float(x), {'===': '==', '!==': '!='}.get(op, op), num))
        vals = [k[key] for k in cases if isinstance(k.get(key), (int, float))]
        t, fl = sum(map(test, vals)), len(vals) - sum(map(test, vals))
        miss = [b for b, n in (('true', t), ('false', fl)) if not n]
        print('PF2 %s:%d %s if ($%s %s %s): %d cases take true, %d false%s · floor %s' % (c, ln, ent, var, op, num, t, fl, ('  ← branch never reached: ' + ', '.join(miss)) if miss else '', floor))
gates = []                                                       # 4. which CI job runs each gated suite, and does it set the variable
if gtsv:
    for l in ls('gates.tsv'):
        f = l.split('\t'); env = [e for e in f[4].split(',') if e != '-']
        env = env or sorted(set(re.findall(r'process\.env\.(\w*V1\w*)', rd(f[1].rsplit(':', 1)[0])))) or ['V1_REPO_PATH']
        gates.append((f[1], f[2], sorted(set(env)), f[7].split(',')))
else:
    for l in ls('gates.txt'):
        m = re.match(r'(.+?):(\d+):(.*)', l); hm = re.search(r'(?:const|let|var)\s+(\w+)', m.group(3))
        src = rd(m.group(1)); env = sorted(set(re.findall(r'process\.env\.(\w*V1\w*)|environ(?:\.get)?\(?\[?\s*[\'"](\w*V1\w*)', src)) - {''}) or ['V1_REPO_PATH']
        env = sorted({e for t in env for e in (t if isinstance(t, tuple) else (t,)) if e})
        h = hm.group(1) if hm else 'inline'
        users = [u for u in ls('pinned.txt') if h != 'inline' and re.search(r'\b%s\b' % h, rd(u)) and u != m.group(1)]
        gates.append(('%s:%s' % (m.group(1), m.group(2)), h, env, users))
pk = {}
for p in ls('pkg.txt'):
    try: [pk.setdefault(k, []).append((os.path.dirname(p), v)) for k, v in json.loads(rd(p)).get('scripts', {}).items()]
    except ValueError: pass
for ci in ls('ci.txt'):
    s = rd(ci).splitlines(); jobs = []
    for i, l in enumerate(s, 1):
        m = re.match(r'^  ([\w-]+):\s*$', l)
        if m and any(re.match(r'^jobs:', x) for x in s[:i]): jobs.append([m.group(1), i, []])
        elif jobs: jobs[-1][2].append((i, l))
    for at, h, env, users in gates:
        dirs = sorted({os.path.dirname(u) for u in users}) or [os.path.dirname(at.split(':')[0])]
        for name, ln, body in jobs:
            runs = [(i, l.split('run:', 1)[1].strip()) for i, l in body if 'run:' in l]
            hit = []
            for i, cmd in runs:
                for tok in re.findall(r'[\w:.-]+', cmd):
                    paths = [os.path.normpath(os.path.join(b, x)) for b, sc in pk.get(tok, []) for x in re.findall(r'[\w.-]*/[\w./-]+', sc)] + re.findall(r'[\w.-]+/[\w./-]+', cmd)
                    if any(os.path.normpath(d).startswith(os.path.normpath(x)) for d in dirs for x in paths if x): hit.append(i)
            if not hit: continue
            sets = [e for e in env if any(re.search(r'\b%s\s*[:=]' % e, l) for _, l in body)]
            state = 'RUN (%s set by the job)' % ','.join(sets) if sets else 'NOT-RUN'
            print('PF4 %s:%d job %s runs the suite gated at %s (%s, %d specs) at %s:%d — %s%s' % (ci, ln, name, at, h, len(users), ci, hit[0], state, '' if sets else ': %s never set in this job; every parity claim on these specs is NOT-RUN' % '/'.join(env)))
        for name, ln, body in jobs:
            if any(re.search(r'\b%s\s*:' % e, l) for e in env for _, l in body): print('PF4 %s:%d job %s sets %s (for the suites it runs)' % (ci, ln, name, '/'.join(env)))
NOISE = r'(?i)(?:request_?id|trace_?id|correlation|_at$|timestamp|date|etag|nonce|host)$'
for t in ls('tol.txt'):                                          # 5. tolerance keys: what each one hides
    s = rd(t); lines = s.splitlines()
    at = lambda x: next((i for i, l in enumerate(lines, 1) if x in l), 1)
    try: d = json.loads(s)
    except ValueError: d = None
    if not isinstance(d, dict): print('PF5 %s: not JSON — read its ignore / structural / compare keys by hand' % t); continue
    flat = lambda v: [x for k in (v.values() if isinstance(v, dict) else v if isinstance(v, list) else [v]) for x in (flat(k) if isinstance(k, (dict, list)) else [k])]
    for path in flat(d.get('ignore', [])):
        leaf = re.split(r'[.\[\]]+', str(path).strip('$.'))[-1]
        print('PF5 %s:%d ignore %s — %s' % (t, at('"%s"' % path), path, 'noise only if a V1-vs-V1 run shows it (precedent 10)' if re.search(NOISE, leaf) else 'a business field: no calibration can make it noise'))
    for path in flat(d.get('structural', [])): print('PF5 %s:%d structural %s — presence (null vs absent vs []) is hidden (precedent 8)' % (t, at('"%s"' % path), path))
    for k, v in (d.get('compare') or {}).items():
        if str(v).lower() in ('status', 'status-only', 'code'): print('PF5 %s:%d %s compares %s only — body, presence and values are never compared' % (t, at('"%s"' % k), k, v))
PY
say 'Joins: each line starts with its class (PF1 is class 1); an arrow, NONE or MISSING is the part to read'
python3 -I "$OUT/pf.py" "$OUT" "$V1" "${GATES_TSV:+1}"
for R in "$V1" .; do [ -n "$R" ] && find "$R" -newer "$OUT/stamp" -type f -not -path '*/node_modules/*' | head -3; done; echo "write check done (empty = nothing written)"
echo "run folder: $OUT"
