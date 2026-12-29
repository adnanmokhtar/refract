#!/usr/bin/env bash
# convention-oracle.sh: builds the oracle map, then candidates for invented (1), split (2), unenforced (3) and stale (4) conventions.
# Usage: convention-oracle.sh [root] [code-root ...]     Config and docs are always read from root; name the code roots in a monorepo.
# Env: RUN=<run folder outside the repo>. Reads $RUN/candidates.tsv (id, site, oracle) for group 1 and $RUN/wa/ for group 2, when present.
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
CO="${CO:-$HERE}"; NL="${NL:-$HERE/../../naming-layout-scan/scripts}"
X=(-g '!**/node_modules/**' -g '!**/vendor/**' -g '!**/third_party/**' -g '!**/dist/**' -g '!**/build/**' -g '!**/.next/**'
   -g '!**/.venv/**' -g '!**/__generated__/**' -g '!**/*.gen.*' -g '!**/*.min.*' -g '!**/*.{lock,map,snap}')
T=(-g '!**/{test,tests,__tests__,spec,e2e,__mocks__,mocks,fixtures,__fixtures__,testdata,migrations,locales,i18n}/**'
   -g '!**/*.{spec,test,stories,story,test-data,fixture,fixtures,doc}.*' -g '!**/*.md' -g '!ai/**' -g '!docs/**')

say '0. The oracle map in $RUN/oracle: rules, docs, wrappers, exports, versions, gates, ci, exceptions, ages.'
python3 -I "$CO/oracle-map.py" . --out="$RUN/oracle" --age-buckets; echo "oracle-map exit $? (0 ran, 2 usage)"
#    0b. CI lint steps, read with --hidden: rg skips dot-directories, so .github/ is invisible without it.
rg --hidden -n --pcre2 '\b(?:eslint|stylelint|ls-lint|lint-imports|depcruise|ruff|golangci-lint|spectral|biome|oxlint)\b|\b(?:npm|pnpm|yarn|bun)\s+(?:run\s+)?lint\b' -g '.github/workflows/*.{yml,yaml}' -g '.gitlab-ci.yml' -g '.circleci/*.yml' -g 'azure-pipelines.yml' -g 'bitbucket-pipelines.yml' -g '!.git/**' .; echo "rg 0b exit $? (1 = no CI lint step)"
#    0c. The resolved ESLint config, one sample file per rule scope, with the project's own binary (never npx).
if [ -x node_modules/.bin/eslint ]; then
  awk -F'\t' '$2=="eslint" && $9+0>0 {print $7}' "$RUN/oracle/rules.tsv" | sort -u | while read -r g; do
    f=$(rg --files -g "$g" "${X[@]}" . 2>/dev/null | head -1); [ -n "$f" ] || continue
    node_modules/.bin/eslint --print-config "$f" > "$RUN/resolved.$(printf '%s' "$f" | tr '/.' '__').json"; echo "print-config $f exit $?"
  done
else echo "0c: blocked (eslint not installed) — rules.tsv is the static parse; every static!=resolved gate stays open"; fi

say '1. AL-01: does the oracle of each row in $RUN/candidates.tsv resolve.'
[ -s "$RUN/candidates.tsv" ] && { python3 -I "$CO/oracle-map.py" . quotes --candidates="$RUN/candidates.tsv" --oracle="$RUN/oracle" > "$RUN/quotes.tsv"; echo "quotes exit $? (1 = rows dropped, 2 usage)"; tail -1 "$RUN/quotes.tsv"; } || echo "1: no candidates.tsv yet: run this group again once the detectors have rows"

say '2. AL-02: contested rows, then a census of shapes per concern and the floor test. 0 ledger rows either way.'
awk -F'\t' '$2=="contested"' "$RUN/oracle/docs.tsv"
rg --files "${ROOTS[@]}" "${X[@]}" | python3 -I "$NL/name-check.py" . --census --files=- > "$RUN/census.tsv"; echo "census exit ${PIPESTATUS[1]}"
#    2b. One rg per code-shape concern; `-o -r '$1'` prints the shape. Example: props declared as interface vs type.
rg -n -o -r '$1' --pcre2 '^\s*(?:export\s+)?(interface|type)\s+\w*Props\b' -g '*.{ts,tsx,vue}' "${X[@]}" "${T[@]}" "${ROOTS[@]}" | awk -F: '{print "props-declaration\t"$3"\t"$1":"$2}' >> "$RUN/census.tsv"; echo "rg 2b exit ${PIPESTATUS[0]}"
#    2c. Two call shapes for one job. Example: user-facing error feedback, a toast library's `.error()` vs the design system's
#        notify call with an error kind. The wrapper's own implementation prints too (it calls the library): drop it at the read.
rg -n --pcre2 '\b(?:toast|message|notification|snackbar)\.error\s*\(' -g '*.{ts,tsx,js,jsx,vue,svelte}' "${X[@]}" "${T[@]}" "${ROOTS[@]}" | awk -F: '{print "error-feedback\tlibrary .error()\t"$1":"$2}' >> "$RUN/census.tsv"; echo "rg 2c exit ${PIPESTATUS[0]}"
rg -n --pcre2 '\b(?:notify|showToast|addToast|showNotification|enqueueSnackbar)\s*\(\s*\{[^}\n]*\b(?:kind|type|variant|severity)\s*:\s*["\x27]error["\x27]' -g '*.{ts,tsx,js,jsx,vue,svelte}' "${X[@]}" "${T[@]}" "${ROOTS[@]}" | awk -F: '{print "error-feedback\tnotify({kind: error})\t"$1":"$2}' >> "$RUN/census.tsv"; echo "rg 2c' exit ${PIPESTATUS[0]}"
#    2c''. The project's own error helper, from wrapper-adoption-scan's tables when filled; without it the census sees only the library.
WN=$(python3 -I - "$RUN/wa" <<'PY'
import os, re, sys
wa, names = sys.argv[1], set()
rows = lambda n: [l.rstrip('\n').split('\t') for l in open(os.path.join(wa, n), encoding='utf-8')] if os.path.exists(os.path.join(wa, n)) else []
for c in rows('wrappers-t2.tsv'):
    if len(c) > 1 and not c[0].startswith('#') and re.search(r'toast|sonner|notif|snack|message|alert', c[0], re.I) and os.path.isfile(c[1]):
        names |= set(re.findall(r'export\s+(?:async\s+)?(?:function\s*\*?\s*|const\s+|let\s+)(\w*(?:Error|Fail)\w*)', open(c[1], encoding='utf-8', errors='replace').read()))
for c in rows('helpers.tsv'):
    if c and not c[0].startswith('#') and re.search(r'(?:notif|toast|snack|alert)\w*(?:error|fail)', c[0], re.I): names.add(c[0])
print('|'.join(sorted(names)))
PY
)
if [ -n "$WN" ]; then rg -n --pcre2 '\b(?:'"$WN"')\s*\(' -g '*.{ts,tsx,js,jsx,vue,svelte}' "${X[@]}" "${T[@]}" "${ROOTS[@]}" | rg -v --pcre2 '^[^:]+:\d+:\s*(?:export\b|//|/?\*)' | awk -F: -v w="$WN" '{print "error-feedback\tproject helper ("w")\t"$1":"$2}' >> "$RUN/census.tsv"; echo "rg 2c'' exit ${PIPESTATUS[0]} (wrapper: $WN)"
else echo "2c'': no project error helper read (fill \$RUN/wa/wrappers-t2.tsv or helpers.tsv first: wrapper-adoption-scan)"; fi
python3 -I "$CO/oracle-map.py" . propose --sites="$RUN/census.tsv" --oracle="$RUN/oracle" < /dev/null

say '3. AL-03: rules at warn or in a scope CI never lints, then the written doc rules to match against them.'
awk -F'\t' '$6=="T1-warn" || $6=="T1-noci" {print $1"\t"$6"\t"$2"\t"$3"\t"$7"\tci="$10"\t"$12}' "$RUN/oracle/rules.tsv" > "$RUN/al03.tsv"; cat "$RUN/al03.tsv"
awk -F'\t' '$2=="written" && $3=="T2" {print $1"\t"$4"\t"$7"\t"substr($8,1,110)}' "$RUN/oracle/docs.tsv"
#    3b. V390 where the tool is installed: the rule at error over its declared scope, counted. Never --fix, never a cache.
while IFS=$'\t' read -r id tier tool rule scope ci src; do
  case "$tool" in
    eslint) [ -x node_modules/.bin/eslint ] || { echo "V390 $id: blocked (eslint not installed)"; continue; }
      node_modules/.bin/eslint -f json --rule "{\"$rule\": \"error\"}" "${ROOTS[@]}" > "$RUN/v390.$id.json"; echo "V390 $id eslint exit $? (2 = config error, not a count)"
      python3 -I -c 'import json,sys; print(sum(1 for f in json.load(open(sys.argv[1])) for m in f["messages"] if m.get("ruleId")==sys.argv[2]), "violations at error")' "$RUN/v390.$id.json" "$rule" ;;
    depcruise) [ -x node_modules/.bin/depcruise ] || { echo "V390 $id: blocked (depcruise not installed)"; continue; }
      cfg="${src%%:*}"; (cd "$(dirname "$cfg")" && "$OLDPWD/node_modules/.bin/depcruise" . --config "$(basename "$cfg")" --output-type json) > "$RUN/v390.$id.json"; echo "V390 $id depcruise exit $?" ;;
    ruff) RUFF=$(command -v .venv/bin/ruff || command -v ruff) || { echo "V390 $id: blocked (ruff not installed)"; continue; }
      "$RUFF" check --no-cache --select "$rule" --output-format concise "${scope%%/\*\*}"; echo "V390 $id ruff exit $? (1 = violations)" ;;
    *) echo "V390 $id: $tool — run it at error by hand from a scratch config under \$RUN that extends the project's" ;;
  esac
done < "$RUN/al03.tsv"

say '4. AL-04: per declared rule, the share of its scope that follows the other shape; doc literals the code contradicts.'
rg --files "${ROOTS[@]}" "${X[@]}" | python3 -I "$NL/name-check.py" . --files=- --oracle="$RUN/oracle" > "$RUN/names.tsv" 2> "$RUN/names.ledger"; echo "name-check exit ${PIPESTATUS[1]} (1 = candidates)"
#    the ratio is DISTINCT FILES over matched files (one file can carry two rows: its case and its export name)
sed -nE 's/^ *rule (N[0-9]+) \(([^,]+),.*matched ([0-9]+) files · [0-9]+ candidates in ([0-9]+) files.*/\1 \2 \3 \4/p' "$RUN/names.ledger" | awk '$3>0 {printf "%s %s %d/%d files = %.2f%s\n", $1, $2, $4, $3, $4/$3, ($4/$3>=0.8 ? "  AL-04 candidate: read the newest files" : "")}'
#    4b. A doc literal the code contradicts: each backticked literal with a number in a T2 doc row (`/api/v1`, `node 20`) is
#        generalised (each digit run -> \d+) and counted in code per concrete value. The doc's value in under 20% of >= 3 files,
#        with another value holding the rest, prints an AL-04 candidate. Read the code (a route prefix, a base URL) before a row.
#    Skipped as noise: an 8+ digit run, a literal the sentence contrasts, a ratchet-table row, a hex colour, ai/patterns/ and CLAUDE.md examples.
awk -F'\t' '$2=="written" && $3=="T2" {print $7"\t"$5"\t"$8}' "$RUN/oracle/docs.tsv" > "$RUN/doc-literals.tsv"
python3 -I - "$RUN/doc-literals.tsv" "${X[@]}" "${T[@]}" -- "${ROOTS[@]}" <<'PY'
import re, subprocess, sys
rest = sys.argv[2:]; i = rest.index('--'); globs, roots = rest[:i], rest[i + 1:]; seen, n, skip = set(), 0, 0
CONTRA = re.compile(r'(?i)\b(?:against|instead of|rather than|not|never|no longer|vs\.?|versus|was|were|replaced?|replaces|old|legacy|formerly|deprecated)\b[^.;`]{0,24}$')
for l in open(sys.argv[1], encoding='utf-8'):
    where, sec, quote = (l.rstrip('\n').split('\t', 2) + ['', ''])[:3]
    if re.search(r'(?i)ratchet', sec) or re.match(r'(?:ai/patterns/|CLAUDE\.md)', where): continue   # pattern docs show examples
    for mm in re.finditer(r'`([^`\s]{2,40})`', quote):
        lit = mm.group(1)
        if not re.search(r'\d', lit) or re.fullmatch(r'[\d.:/-]+', lit) or lit in seen: continue   # a bare number or date is no literal
        if re.search(r'\d{8,}', lit) or re.fullmatch(r'#[0-9a-fA-F]{3,8}', lit) or CONTRA.search(quote[max(0, mm.start() - 40):mm.start()]): skip += 1; continue
        seen.add(lit); n += 1
        rx = ''.join(r'\d+' if s.isdigit() else re.escape(s) for s in re.split(r'(\d+)', lit))
        rx = ('(?<![\w])' if re.match(r'\w', lit) else '') + rx + '(?!\d)'
        p = subprocess.run(['rg', '-o', '-n', '--no-heading', '--pcre2', rx] + globs + roots, capture_output=True, text=True)
        if p.returncode == 2: print('4b %s `%s`: blocked (rg exit 2)' % (where, lit)); continue
        vals = {}
        for h in p.stdout.splitlines(): vals.setdefault(h.split(':', 2)[2], set()).add(h.split(':', 1)[0])
        tot = sum(len(v) for v in vals.values()); mine = len(vals.get(lit, ()))
        if tot >= 3 and mine < 0.2 * tot and len(vals) > (lit in vals):
            print('AL-04 candidate\t%s `%s`\tcode: %s' % (where, lit, ' · '.join('%s in %d files' % (k, len(v)) for k, v in sorted(vals.items(), key=lambda kv: -len(kv[1])))))
print('4b: %d doc literals compared with the code (%d skipped: timestamps, contrasted, ratchet tables)' % (n, skip))
PY
