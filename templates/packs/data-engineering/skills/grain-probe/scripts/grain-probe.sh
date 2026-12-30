#!/usr/bin/env bash
# grain-probe.sh: the places this skill's page asks you to read. Every line printed is a candidate, not a finding.
# Usage: grain-probe.sh [root]    RUN=<folder outside the repository> keeps the tables · DIRS="a b" searches only those folders
# Output: "== §<n> <what>" and its lines. Nothing under a header: searched and empty. Exit: 0 all ran, 3 something printed NOT-RUN, 2 bad root.
# Windows (Git Bash): Python ends its lines with CRLF, and `python3` is often the shop's empty stub beside a real `python`.
[[ ! ${OSTYPE:-} =~ ^(msys|cygwin) ]] || python3() {
  local p; p=$(type -P python3) || p=""
  case "$p" in "" | */WindowsApps/*) p=python ;; esac
  PYTHONUTF8=1 "$p" "$@" | tr -d '\r'; return "${PIPESTATUS[0]}"
}
HERE="$(cd -P "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; LIB="$HERE/../../incremental-load-scan/scripts"
[ -f "$LIB/data-lib.sh" ] || { echo 'NOT-RUN (the incremental-load-scan skill is not installed beside this one): search by hand with the words on the page'; exit 3; }
. "$LIB/data-lib.sh" grain-probe "${1:-.}"
X=(-g '!**/node_modules/**' -g '!**/{dist,build,out,target,coverage,.venv,venv,dbt_packages,logs}/**' -g '!**/{docs,ai,.claude}/**' -g '!**/*.{md,mdx,lock}')
NC=(rg -v --pcre2 '^[^:]+:\d+:\s*(?://|/\*|\*(?:\s|/|$)|#|--)')
graph DQ-1,GR 6
# 0 THE OFFLINE LANE: seeds, a duckdb profile or adapter pin, dbt and duckdb availability (nothing is installed by this block)
h '0 seeds and the local engine'; rg --files -g '**/seeds/**/*.csv' -g '**/data/**/*.csv' "${X[@]}" "${ROOTS[@]}" | wc -l; rg -n --pcre2 '\bdbt-duckdb\b|\btype\s*:\s*duckdb\b' -g '**/requirements*.txt' -g '**/pyproject.toml' -g '**/profiles.yml' --hidden "${X[@]}" "${ROOTS[@]}"; command -v dbt >/dev/null 2>&1 && echo 'dbt on PATH' || echo 'dbt absent (compiled-SQL lane only)'; python3 -I -c 'import duckdb' 2>/dev/null && echo 'duckdb importable' || echo 'duckdb absent: offline probes NOT-RUN'
# 1 GR-1 grain declared?: per model entry in properties YAML: no description sentence naming the grain and no meta.grain (stdlib, no YAML library)
h '1 models with no grain sentence'; rg -l --pcre2 '^\s*models\s*:' -g '**/models/**/*.{yml,yaml}' "${X[@]}" "${ROOTS[@]}" > "$OUT/MODELYML.txt"; [ -s "$OUT/MODELYML.txt" ] && py grain-declared.py "$OUT/MODELYML.txt"
# 2 GR-2 join cardinality: every join to a ref()/source() with its ON predicate (read: is the right side's column its key?) · implicit and cross joins
h '2 joins to a ref or source'; rg -n --pcre2 '(?i)\b(?:left\s+|inner\s+|right\s+|full\s+)?(?:outer\s+)?join\s+\{\{\s*(?:ref|source)\s*\([^)]*\)\s*\}\}\s*(?:as\s+)?\w*\s*(?:on\s+[^\n]+)?$' -g '**/models/**/*.sql' "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | head -60; ck 2a ${PIPESTATUS[0]}
h '2 cross joins'; rg -n --pcre2 '(?i)\bcross\s+join\b|\bfrom\s+\{\{[^}]+\}\}\s*(?:as\s+)?\w*\s*,\s*\{\{' -g '**/models/**/*.sql' "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"; ck 2b ${PIPESTATUS[0]}
# 3 GR-3 Type 2 range integrity: snapshots and dimensions with validity columns (the three probes run on each)
h '3 validity ranges'; rg -l --pcre2 '(?i)\bdbt_valid_(?:from|to)\b|\bvalid_(?:from|to)\b|\beffective_(?:from|to|date)\b|\bis_current\b|\{%-?\s*snapshot\b' -g '**/models/**' -g '**/snapshots/**' "${X[@]}" "${ROOTS[@]}"; ck 3 $?
# 4 GR-4 composite keys: identifier||identifier and concat(a, b) with no literal separator; unique_key expressions built by concatenation
h '4 keys glued with no separator'; rg -n --pcre2 '(?i)\b[a-z_]\w*(?:\.\w+)?\s*\|\|\s*(?:cast\s*\(\s*)?[a-z_]\w*\b(?!\s*\|\|\s*["\x27])|\bconcat\s*\(\s*(?:[a-z_][\w.]*\s*,\s*)+[a-z_][\w.]*\s*\)|\bunique_key\s*=\s*["\x27][^"\x27]*\|\|' -g '**/models/**/*.sql' -g '**/snapshots/**/*.sql' "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"; ck 4 ${PIPESTATUS[0]}
exit $RC
