#!/usr/bin/env bash
# convention-ratchet-scan.sh: candidates for suppressed convention rules (1), grown baselines or loosened rules (2), package drift (3), half-done migrations (4).
# Usage: convention-ratchet-scan.sh [root] [code-root ...]
# Env: RUN=<run folder outside the repo> BASE=<older ref> BASE_DIR=<copy of the base tree, when there is no history>
#      OLD / NEW / SINCE = one line per declared migration: old shape (pcre2), new shape, date. Group 4 lists what to put there.
# Exit: 0 ran, 2 bad root, 3 no ripgrep with PCRE2. Bash 3.2. A blocked or NOT RUN line means nobody looked. Writes only under $RUN.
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
RUN="${RUN:-$(mktemp -d "${TMPDIR:-/tmp}/align.XXXXXX")}"; mkdir -p "$RUN"; RUN="$(cd "$RUN" && pwd)"; echo "RUN=$RUN"
cd "${1:-.}" || exit 2; [ $# -gt 0 ] && shift
ROOTS=("$@"); [ ${#ROOTS[@]} -eq 0 ] && ROOTS=(.)
export GIT_OPTIONAL_LOCKS=0 DO_NOT_TRACK=1 CI=true
CO="${CO:-$HERE/../../convention-oracle/scripts}"
[ -z "${BASE_DIR:-}" ] && [ -d .refract-fixture/align-base ] && BASE_DIR=.refract-fixture/align-base
BASE="${BASE:-$(git merge-base HEAD origin/HEAD 2>/dev/null || git merge-base HEAD origin/main 2>/dev/null || git rev-parse -q --verify HEAD~1)}"; echo "BASE=${BASE:-none} BASE_DIR=${BASE_DIR:-none}"
NOBASE="no base: history-blind, no BASE_DIR"   # on the default branch the merge-base IS HEAD: every count compares with itself
if [ -n "$BASE" ] && [ -z "${BASE_DIR:-}" ] && [ "$(git rev-parse -q --verify "$BASE^{commit}" 2>/dev/null)" = "$(git rev-parse -q --verify HEAD 2>/dev/null)" ]; then
  echo "AL-30: NOT RUN (BASE == HEAD $(git rev-parse --short HEAD): set BASE=<an older commit or release tag> or BASE_DIR)"; NOBASE="BASE == HEAD"; BASE=; fi
X=(-g '!**/node_modules/**' -g '!**/vendor/**' -g '!**/third_party/**' -g '!**/dist/**' -g '!**/build/**' -g '!**/.next/**'
   -g '!**/.venv/**' -g '!**/__generated__/**' -g '!**/*.gen.*' -g '!**/*.min.*' -g '!**/*.{md,lock,map,snap}')
# The convention rules: naming, layout, imports and wrappers, tokens, i18n literals, design-system rules. Correctness and
# security rules are NOT here: their suppressions belong to code-quality suppression-scan and security sast-scan § 10.
CONV='^(?:no-restricted-(?:imports|syntax|globals|properties)|boundaries/.+|import-x?/no-(?:internal-modules|restricted-paths|relative-packages)|check-file/.+|unicorn/filename-case|@typescript-eslint/naming-convention|camelcase|id-match|react/forbid-(?:elements|component-props|dom-props)|vue/no-restricted-.+|@nx/enforce-module-boundaries|i18next/no-literal-string|lingui/no-unlocalized-strings|tailwindcss/no-(?:arbitrary-value|custom-classname)|better-tailwindcss/.+|scale-unlimited/declaration-strict-value|color-no-hex|color-named|declaration-property-value-(?:allowed|disallowed)-list|unit-(?:allowed|disallowed)-list|custom-property-pattern|selector-class-pattern|function-disallowed-list|declaration-no-important|@atlaskit/design-system/.+|polaris/.+|primer/.+|primer-react/.+|carbon/.+|TID25[1-3]|N8\d\d|N999|ICN00\d|depguard|forbidden:.+)$'

# The oracle map: rules.tsv, exceptions.tsv (every inline disable, its reason kind and cluster), gates.tsv.
[ -s "$RUN/oracle/rules.tsv" ] || { python3 -I "$CO/oracle-map.py" . --out="$RUN/oracle" --age-buckets; echo "oracle-map exit $?"; }

say '1. AL-29: suppressions of a convention rule, with their reason; AL-31 rows are rules switched off in a scope.'
# The count of every inline suppression, then the ones that silence a convention rule or are blanket in a file a
#    convention rule at error covers. exceptions.tsv: site tool rules scope reason_kind resolves in_oracle cluster reason.
rg -n --pcre2 '(?:eslint-disable(?:-next-line|-line)?|stylelint-disable(?:-next-line|-line)?|#\s*noqa|//\s*nolint|ast-grep-ignore|biome-ignore|@SuppressWarnings|#pragma\s+warning\s+disable|rubocop:disable|@phpstan-ignore)\b' "${X[@]}" "${ROOTS[@]}" > "$RUN/supp.txt"; echo "rg 1 exit $? ($(wc -l < "$RUN/supp.txt" | tr -d ' ') directives)"
python3 -I - "$RUN/oracle" "$CONV" <<'PY'
import sys, re, os
d, conv = sys.argv[1], re.compile(sys.argv[2])
rd = lambda n: [dict(zip(ls[0][2:].split('\t'), l.split('\t'))) for ls in [open(os.path.join(d, n)).read().rstrip('\n').split('\n')] for l in ls[1:] if l and not l.startswith('#')]
rules = rd('rules.tsv')
err = [r for r in rules if r['severity'] == 'error' and conv.search(r['rule'])]
for r in rules:   # § 3 input: a convention rule switched off in some scope (AL-31 when the root or a sibling has it at error)
    if r['severity'] == 'off' and conv.search(r['rule']):
        print('AL-31?\toff\t%s\t%s\t%s' % (r['rule'], r['scope'], r['source']))
ex = rd('exceptions.tsv'); n = 0
for e in ex:
    ids = e['rules'].split(',')
    same = [r for r in err if r['tool'] == e['tool']]          # a blanket eslint-disable cannot silence a depcruise rule
    hit = [r for r in ids if conv.search(r)] or (ids == ['*'] and same and ['* (blanket over %d %s convention rules at error)' % (len(same), e['tool'])])
    if not hit:
        continue
    n += 1
    why = 'reasonless' if e['reason_kind'] == 'none' else 'adr unresolved' if e['resolves'] == 'no' else 'cluster %s (P-26)' % e['cluster'] if int(e['cluster'] or 0) > 5 else 'reasoned (%s) - verify' % e['reason_kind']
    print('AL-29\t%s\t%s\t%s\t%s\t%s' % (e['site'], ','.join(hit), e['scope'], why, e['reason'][:60]))
print('AL-29: %d of %d directives silence a convention rule (the rest: suppression-scan / sast-scan)' % (n, len(ex)))
PY

say '2. AL-30: every baseline, ratchet test and severity, base against head.'
# --hidden: some baselines live in dot-directories.
#    BASE_DIR's own copies are the base, never a baseline at head: a BASE_DIR inside the tree is excluded (the last matching
#    rg glob wins, so the exclusion comes after the file-name globs).
BDX="${BASE_DIR:-.no-base-dir}"; BDX="${BDX#./}"; BDX="${BDX%/}"
#    A project's own ratchet files count too (`*-baseline.json`, `*ratchet*.json`: any numeric leaf that rose, or a new key).
rg --files --hidden -g '{eslint-suppressions.json,eslint.seatbelt.tsv,.dependency-cruiser-known-violations.json,package_todo.yml,phpstan-baseline.neon,psalm-baseline.xml,detekt-baseline.xml,baseline.xml,.redocly.lint-ignore.yaml,.importlinter,.eslint-bulk-suppressions.json,.betterer.results}' -g '*{-,.,_}baseline.json' -g '*ratchet*.json' -g 'archunit_store/**' -g '!.git/**' -g '!**/node_modules/**' -g '!**/{fixtures,__fixtures__,testdata}/**' -g "!$BDX/**" . > "$RUN/baselines.txt"; echo "rg 2 exit $? ($(wc -l < "$RUN/baselines.txt" | tr -d ' ') baseline files)"
while read -r f; do f="${f#./}"; mkdir -p "$RUN/base/$(dirname "$f")"
  if [ -n "${BASE_DIR:-}" ]; then cp "$BASE_DIR/$f" "$RUN/base/$f" 2>/dev/null || : > "$RUN/base/$f"
  elif [ -n "$BASE" ]; then git show "$BASE:$f" > "$RUN/base/$f" 2>/dev/null || : > "$RUN/base/$f"; git diff --numstat "$BASE" -- "$f"
  else echo "AL-30 $f: blocked ($NOBASE)"; continue; fi
  python3 -I - "$RUN/base/$f" "$f" <<'PY'
import sys, json, re
def counts(p):
    t = open(p, encoding='utf-8', errors='replace').read()
    if not t.strip(): return {}
    if p.endswith('eslint-suppressions.json') or p.endswith('.eslint-bulk-suppressions.json'):
        j = json.loads(t)
        if isinstance(j, dict) and 'suppressions' in j:   # @rushstack/eslint-bulk: a list of {file, scopeId, rule}
            c = {}
            for s in j['suppressions']: c[(s.get('file'), s.get('rule'))] = c.get((s.get('file'), s.get('rule')), 0) + 1
            return c
        return {(f, r): v.get('count', 0) for f, rs in j.items() for r, v in rs.items()}   # core: {file: {rule: {count}}}
    if p.endswith('known-violations.json'):
        c = {}
        for v in json.loads(t):
            k = (v.get('from'), v.get('rule', {}).get('name')); c[k] = c.get(k, 0) + 1
        return c
    if p.endswith('.tsv'):
        return {tuple(l.split('\t')[:2]): int(l.split('\t')[2]) for l in t.splitlines() if l.count('\t') >= 2 and l.split('\t')[2].strip().isdigit()}
    if p.endswith('.importlinter'):   # ignore_imports entries are `a -> b`; a new contract is coverage, not growth
        return {('ignore_imports', '*'): len([l for l in t.splitlines() if '->' in l and not l.lstrip().startswith(('#', ';'))])}
    if p.endswith('.json'):   # a project's own ratchet: every numeric leaf by its key path; a list of numbers by position
        c = {}
        def walk(v, k):
            if isinstance(v, bool): return
            if isinstance(v, (int, float)): c[(k, '')] = v
            elif isinstance(v, dict): [walk(x, k + '/' + str(n)) for n, x in v.items()]
            elif isinstance(v, list) and all(isinstance(x, (int, float)) for x in v): [walk(x, '%s[%d]' % (k, n)) for n, x in enumerate(v)]
            elif isinstance(v, list): c[(k, 'entries')] = len(v)
        walk(json.loads(t), ''); return c
    return {('lines', '*'): len([l for l in t.splitlines() if l.strip() and not l.lstrip().startswith(('#', ';'))])}
b, h = counts(sys.argv[1]), counts(sys.argv[2])
grew = [(k, b.get(k, 0), v) for k, v in h.items() if v > b.get(k, 0)]
for k, was, now in grew: print('AL-30\t%s\t%s\t%d -> %d' % (sys.argv[2], ' '.join(map(str, k)), was, now))
print('%s: %d keys, %d grew, total %d -> %d' % (sys.argv[2], len(h), len(grew), sum(b.values()), sum(h.values())))
PY
done < "$RUN/baselines.txt"
awk -F'\t' '$1 ~ /^(boundaries-rename|boundaries-major|unicorn-dirs)$/' "$RUN/oracle/gates.tsv"   # a count jump after these bumps is a rebaseline
#    2c. Ratchets that live IN a test: specs.tsv `ratchet` rows, plus the test files a doc's ratchet table lists (CONTRIBUTING
#        `### Ratchets`). Each `CEILING`-style const and each `'a -> b': N` map entry, head vs base (nth occurrence of a key).
{ awk -F'\t' '$2=="ratchet" {print $1}' "$RUN/oracle/specs.tsv" 2>/dev/null
  awk -F'\t' 'tolower($5) ~ /ratchet/ {print $8}' "$RUN/oracle/docs.tsv" | grep -oE '`[^`]+\.(spec|test)\.[cm]?[jt]sx?`' | tr -d '`'; } | sort -u > "$RUN/ratchet-tests.txt"
echo "2c: $(wc -l < "$RUN/ratchet-tests.txt" | tr -d ' ') ratchet tests"
while read -r f; do [ -f "$f" ] || continue; mkdir -p "$RUN/base/$(dirname "$f")"
  if [ -n "${BASE_DIR:-}" ]; then cp "$BASE_DIR/$f" "$RUN/base/$f" 2>/dev/null || : > "$RUN/base/$f"
  elif [ -n "$BASE" ]; then git show "$BASE:$f" > "$RUN/base/$f" 2>/dev/null || : > "$RUN/base/$f"
  else echo "AL-30 $f: blocked ($NOBASE)"; continue; fi
  python3 -I - "$RUN/base/$f" "$f" <<'PY'
import re, sys
CONST = re.compile(r'\b(?:const|let|var|final|static)\s+([A-Z][A-Z0-9_]*(?:CEILING|BASELINE|BUDGET|MAX|LIMIT|ALLOWED)[A-Z0-9_]*)\b[^=\n]*=\s*([\d_]+)\b')
ENTRY = re.compile(r'^\s*[\'"]([^\'"\n]{1,120})[\'"]\s*:\s*([\d_]+)\s*,?\s*(?://.*)?$')
def pts(p):
    out, seen = {}, {}
    for n, l in enumerate(open(p, encoding='utf-8', errors='replace').read().split('\n'), 1):
        for m in [CONST.search(l), ENTRY.match(l)]:
            if m:
                k = m.group(1); seen[k] = seen.get(k, 0) + 1; out[(k, seen[k])] = (int(m.group(2).replace('_', '')), n)
    return out
b, h = pts(sys.argv[1]), pts(sys.argv[2])
grew = [(k, b.get(k, (0, 0))[0], v) for k, v in h.items() if v[0] > b.get(k, (0, 0))[0] and (k in b or not b == {})]
for k, was, (now, ln) in grew: print('AL-30\t%s:%d\t%s\t%d -> %d%s' % (sys.argv[2], ln, k[0], was, now, '' if k in b else ' (new key)'))
print('%s: %d ratchet points, %d grew%s' % (sys.argv[2], len(h), len(grew), ' (absent at base)' if not b else ''))
PY
done < "$RUN/ratchet-tests.txt"
#    2b. A rule loosened since the base: the base revision's config files only, re-mapped, severities compared per (tool, rule, scope).
if [ -n "$BASE" ] && [ -z "${BASE_DIR:-}" ]; then mkdir -p "$RUN/base-tree"
  for p in $(cut -f12 "$RUN/oracle/rules.tsv" | sed 1d | cut -d: -f1 | sort -u) package.json; do   # one archive per file: a file absent at BASE fails only itself
    git archive "$BASE" -- "$p" 2>/dev/null | tar -x -C "$RUN/base-tree" 2>/dev/null; done; echo "base configs: $(find "$RUN/base-tree" -type f | wc -l | tr -d ' ') present at $BASE"; fi
BT="${BASE_DIR:-$RUN/base-tree}"; NB=0
[ -d "$BT" ] && python3 -I "$CO/oracle-map.py" "$BT" --out="$RUN/oracle-base" > /dev/null && NB=$(sed 1d "$RUN/oracle-base/rules.tsv" | wc -l | tr -d ' ')
if [ "$NB" -eq 0 ]; then echo "2b: NOT RUN (the base at ${BASE_DIR:-${BASE:-none}} holds 0 config rules: no loosening can be compared)"; else echo "2b: base holds $NB config rules"
python3 -I - "$RUN/oracle-base/rules.tsv" "$RUN/oracle/rules.tsv" <<'PY'
import sys
rank = {'error': 2, 'warn': 1, 'off': 0}
rd = lambda p: {(r[1], r[2], r[6]): r[3] for r in (l.split('\t') for l in open(p).read().splitlines()[1:]) if len(r) > 6}
b, h = rd(sys.argv[1]), rd(sys.argv[2])
for k, sev in sorted(b.items()):
    if rank.get(h.get(k, 'off'), 0) < rank.get(sev, 0): print('AL-30\tloosened\t%s %s (%s)\t%s -> %s' % (k[0], k[1], k[2], sev, h.get(k, 'removed')))
PY
fi

say '3. AL-31: a package where the shared convention does not apply.'
# Per-package drift — dead or shadowed eslintrc, boundaries v7 option, convention rules turned off, CI coverage,
#    package configs that do not spread the shared one, Ruff ignores of a banned-api or naming code.
awk -F'\t' '$1 ~ /^(eslintrc-dead|eslintrc-shadowed|boundaries-option)$/' "$RUN/oracle/gates.tsv"
awk -F'\t' '$10=="partial" {print "ci="$10"\t"$2"\t"$3"\t"$7"\t"$12}' "$RUN/oracle/rules.tsv"
rg --files -g '**/eslint.config.{js,mjs,cjs,ts,mts}' "${X[@]}" . | rg -v '^\./eslint\.config\.' > "$RUN/pkg-configs.txt"
[ -s "$RUN/pkg-configs.txt" ] && xargs rg --files-without-match --pcre2 'from\s+["\x27](?:(?:\.\./)+eslint\.config|@[\w.-]+/eslint-config|eslint-config-[\w.-]+)|\.\.\.(?:base|root|shared)\w*' < "$RUN/pkg-configs.txt"; echo "package configs: $(wc -l < "$RUN/pkg-configs.txt" | tr -d ' ') (above: ones that import no shared config)"
rg -n --pcre2 '^\s*(?:extend-)?ignore\s*=\s*\[[^\]]*"(?:TID25\d|N8\d\d|N999|ICN\d+)"|^\s*"[^"]+"\s*=\s*\[[^\]]*"(?:TID25\d|N8\d\d)"' -g '{pyproject.toml,ruff.toml,.ruff.toml}' "${X[@]}" .; echo "rg 3e exit $? (1 = no ignore of a convention code)"

say '4. AL-32: directions the project declares (put them in OLD, NEW, SINCE), then the old shape still there.'
# Only the verb migrate counts, never inside a name or path: the noun alone matches every database migration.
M='(^|[^-:./a-z_])migrat(e|es|ed|ing)([^a-z._]|$)|migration (to|from|away|off) '
awk -F'\t' -v M="$M" '($4=="adr-decision" && (tolower($8) ~ /instead of|replace|new code|no longer|deprecat|over |frozen/ || tolower($8) ~ M)) || ($3=="T2" && $4!="adr-decision" && (tolower($8) ~ /retired|instead of|replaced by|no longer|deprecat|being removed|is removed/ || tolower($8) ~ M)) {print $7"\t"$5"\t"substr($8,1,120)}' "$RUN/oracle/docs.tsv"
cut -f1,2,5 "$RUN/oracle/wrappers.tsv" | sed 1d
rg -n --pcre2 '@deprecated\b' -g '*.{ts,tsx,js,mjs,vue,py,kt,java,cs}' -g '!**/*.d.ts' "${X[@]}" "${ROOTS[@]}"; echo "rg 4c exit $?"
#    4d. Per old shape 4a or 4b names: OLD holds one pcre2 per line (one line per declared migration, OLD=$'<adr shape>\n<bullet
#        shape>'); NEW and SINCE, when set, pair with OLD line by line (an empty line skips). Files now, mixed vs uniform, adds after the date.
if [ -z "${OLD:-}" ]; then echo "4d: not run — set OLD=<pcre2 per line, one per old shape 4a / 4b names>"; else i=0
  while IFS= read -r o; do i=$((i+1)); [ -n "$o" ] || continue
    nw=$(printf '%s\n' "${NEW:-}" | sed -n "${i}p"); sn=$(printf '%s\n' "${SINCE:-}" | sed -n "${i}p")
    rg -c --pcre2 "$o" "${X[@]}" "${ROOTS[@]}" > "$RUN/old-$i.txt" < /dev/null; echo "rg 4d[$i] exit $? ($(wc -l < "$RUN/old-$i.txt" | tr -d ' ') files) OLD=$o"
    [ -n "$nw" ] && rg -l --pcre2 "$nw" "${X[@]}" "${ROOTS[@]}" < /dev/null | rg -F -x -f - <(cut -d: -f1 "$RUN/old-$i.txt") | sed "s/^/mixed (P-25 finding) [$i]: /"
    [ -n "$sn" ] && git log --since="$sn" --diff-filter=A --name-only --format= -- . < /dev/null | sort -u | rg -F -x -f - <(cut -d: -f1 "$RUN/old-$i.txt" | sed 's#^\./##') | sed "s/^/added since $sn [$i]: /"
    [ -z "$nw" ] && rg -n --pcre2 "$o" "${X[@]}" "${ROOTS[@]}" < /dev/null | head -50 | sed "s/^/old shape [$i]: /"   # no NEW: every site, to read
  done <<< "$OLD"; fi
exit 0
