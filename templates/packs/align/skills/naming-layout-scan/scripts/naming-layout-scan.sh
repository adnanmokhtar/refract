#!/usr/bin/env bash
# naming-layout-scan.sh: candidates for file and folder names (1), identifiers (2), glossary synonyms (3) and placement (4) against declared rules.
# Usage: naming-layout-scan.sh [root] [code-root ...]     Env: RUN=<run folder outside the repo>; reads $RUN/oracle, built here if absent.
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
CO="${CO:-$HERE/../../convention-oracle/scripts}"; NL="${NL:-$HERE}"
# Generated, vendored and build trees only (§ 16). W also drops tests and docs, for the identifier and synonym greps.
X=(-g '!**/node_modules/**' -g '!**/vendor/**' -g '!**/third_party/**' -g '!**/dist/**' -g '!**/build/**' -g '!**/.next/**'
   -g '!**/.venv/**' -g '!**/__generated__/**' -g '!**/*.gen.*' -g '!**/*.min.*')
W=(-g '!**/*.{spec,test,stories,story}.*' -g '!**/{test,tests,__tests__,e2e,__mocks__,fixtures,migrations}/**' -g '!**/*.md' -g '!ai/**' -g '!docs/**')

say '0. The gates that change what a lane can see.'
[ -s "$RUN/oracle/rules.tsv" ] || { python3 -I "$CO/oracle-map.py" . --out="$RUN/oracle" --age-buckets; echo "oracle-map exit $?"; }
awk -F'\t' '$1 ~ /^(ts7-no-api|unicorn-dirs|eslint-major|peer<=9)$/' "$RUN/oracle/gates.tsv"

say '1, 2 and 4. Names and the declared skeleton: one ledger line per rule, then the rows.'
rg --files "${ROOTS[@]}" "${X[@]}" > "$RUN/files.txt"; echo "rg files exit $? ($(wc -l < "$RUN/files.txt" | tr -d ' ') files)"
python3 -I "$NL/name-check.py" . --files="$RUN/files.txt" --oracle="$RUN/oracle" --skeleton > "$RUN/names.tsv" 2> "$RUN/names.ledger"
echo "name-check exit $? (0 none · 1 candidates · 2 usage or an empty list)"; cat "$RUN/names.ledger"; cut -f1,2,4,5,6,8,9 "$RUN/names.tsv"
#    1b + 2b. Tool lanes, project-local binaries only; a missing binary is `blocked` and the script rows stand.
if [ -x node_modules/.bin/ls-lint ]; then node_modules/.bin/ls-lint > "$RUN/ls-lint.txt" 2>&1; echo "ls-lint exit $?"; else echo "ls-lint: blocked (not installed)"; fi
if [ -x node_modules/.bin/eslint ]; then
  node_modules/.bin/eslint -f json "${ROOTS[@]}" > "$RUN/eslint.json"; echo "eslint exit $? (2 = config error or crash, not findings)"
  [ -s "$RUN/eslint.json" ] || echo "eslint lane: blocked (no result: read the error above; name the code roots as arguments when another folder holds its own config)"
  [ -s "$RUN/eslint.json" ] && python3 -I -c 'import json,sys,re; n=re.compile(r"naming-convention|check-file/|filename-case|^camelcase$|^id-match$")
for f in json.load(open(sys.argv[1])):
    for m in f["messages"]:
        if m.get("ruleId") and n.search(m["ruleId"]): print("%s:%s\t%s\t%s" % (f["filePath"], m.get("line"), m["ruleId"], m["message"][:90]))' "$RUN/eslint.json"
else echo "eslint lane: blocked (not installed)"; fi
RUFF=$(command -v .venv/bin/ruff || command -v ruff)
if [ -n "$RUFF" ] && rg -q --pcre2 '"N\d*"|\bN8\d\d\b' -g '{pyproject.toml,ruff.toml,.ruff.toml}' "${X[@]}" .; then "$RUFF" check --no-cache --select N --output-format concise "${ROOTS[@]}"; echo "ruff N exit $? (1 = violations)"; else echo "ruff N: N/A or blocked"; fi
#    2c. Grep fallback for a DECLARED identifier rule no tool ran. Example rule: booleans start with is/has/should/can.
rg -n --pcre2 '\b(?:const|let|var)\s+(?!(?:is|has|should|can|was|did|will)[A-Z])([a-z]\w*)\s*(?::\s*boolean\b|=\s*(?:true|false)\b)|^\s*(?!(?:is|has|should|can)[A-Z])([a-z]\w*)\??\s*:\s*boolean\b' -g '*.{ts,tsx,vue,svelte}' "${X[@]}" "${W[@]}" "${ROOTS[@]}" > "$RUN/bool.txt"; echo "rg 2c exit $? ($(wc -l < "$RUN/bool.txt" | tr -d ' ') lines; read only under a declared rule)"

say '3. AL-18: avoided glossary terms in code and route strings, then in i18n keys.'
#    Each avoided term becomes a camel-aware pattern
#    (`client`, `clientId`, `ClientCard`, `fetch_clients`; not `clientele`), searched in code and route strings, then i18n KEYS.
#    A table row is read in the column its header names (Not, Avoid, Synonyms, ...); a wider table that names none prints a line to read by hand.
awk -F'\t' '$4=="glossary"' "$RUN/oracle/docs.tsv" > "$RUN/glossary.tsv"
python3 -I -c 'import re,sys
terms=set(); AV=re.compile(r"(?:not|avoid(?:ed)?|synonyms?|aliases?|aka|deprecated|forbidden|banned|do not use|never|instead of)\b",re.I)
cells=lambda s: [x.strip(" `") for x in s.strip().strip("|").split("|")]
def col(src, width):
    p, _, n = src.rpartition(":")
    try: L = open(p, encoding="utf-8", errors="replace").read().split("\n")[:int(n)]
    except (OSError, ValueError): L = []
    for k in range(len(L) - 1, 0, -1):
        if not L[k].lstrip().startswith("|"): break
        if re.fullmatch(r"\s*\|?(?:\s*:?-+:?\s*\|)+\s*:?-*:?\s*\|?\s*", L[k]):
            m = [i for i, h in enumerate(cells(L[k - 1])) if AV.match(h)]
            return m[0] if m else (1 if width == 2 else None)
    return 1 if width == 2 else None
for l in open(sys.argv[1]):
    f=l.rstrip("\n").split("\t"); q=f[-1]; src=f[-2] if len(f)>1 else ""
    if not q.lstrip().startswith("|"):
        terms.update(m.group(1).lower() for m in re.finditer(r"\b(?:not|never|avoid|instead of|synonyms?:?|aka)\s+(?:(?:say|use|write|call)\s+)?[`\x27\"]?([A-Za-z]{3,})", q, re.I)); continue
    c=cells(q); k=col(src, len(c))
    if k is None or k>=len(c): print("3: %s: no avoid column named in the table header; read it by hand" % src, file=sys.stderr); continue
    terms.update(t.strip(" `\x27\"").lower() for t in re.split(r"[,;/]", re.sub(r"\([^)]*\)", "", c[k])) if re.fullmatch(r"\s*[`\x27\"]?[A-Za-z]{3,}[`\x27\"]?\s*", t))
for t in sorted(terms): print("(?<![A-Za-z])%ss?(?![a-z])|%ss?(?![a-z])" % (t, t[0].upper()+t[1:]))' "$RUN/glossary.tsv" > "$RUN/synonyms.txt"; echo "3: $(wc -l < "$RUN/synonyms.txt" | tr -d ' ') avoided terms from $(wc -l < "$RUN/glossary.tsv" | tr -d ' ') glossary rows"
if [ -s "$RUN/synonyms.txt" ]; then
  rg -n --pcre2 -f "$RUN/synonyms.txt" "${X[@]}" "${W[@]}" -g '!**/{locales,i18n,translations}/**' "${ROOTS[@]}" > "$RUN/syn-code.txt"; echo "rg 3a exit $? ($(wc -l < "$RUN/syn-code.txt" | tr -d ' ') lines)"
  rg -n --pcre2 '^\s*"[^"]*(?:'"$(paste -sd'|' "$RUN/synonyms.txt")"')[^"]*"\s*:' -g '**/{locales,i18n,translations}/**/*.json' "${X[@]}" "${ROOTS[@]}"; echo "rg 3b exit $? (keys only)"
elif [ -s "$RUN/glossary.tsv" ]; then echo "3: blocked (glossary rows found, no avoided term read: see the lines above)"
else echo "3: N/A (no glossary declared)"; fi
