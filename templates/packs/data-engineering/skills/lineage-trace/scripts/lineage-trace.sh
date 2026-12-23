#!/usr/bin/env bash
# lineage-trace.sh: the places this skill's page asks you to read. Every line printed is a candidate, not a finding.
# Usage: lineage-trace.sh [root]    RUN=<folder outside the repository> keeps the tables · DIRS="a b" searches only those folders
#        NODE=model.<name> traces one model up and down
# Output: "== §<n> <what>" and its lines. Nothing under a header: searched and empty. Exit: 0 all ran, 3 something printed NOT-RUN, 2 bad root.
HERE="$(cd -P "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; LIB="$HERE/../../incremental-load-scan/scripts"
[ -f "$LIB/data-lib.sh" ] || { echo 'NOT-RUN (the incremental-load-scan skill is not installed beside this one): search by hand with the words on the page'; exit 3; }
. "$LIB/data-lib.sh" lineage-trace "${1:-.}"
NODE="${NODE:-}"
X=(-g '!**/node_modules/**' -g '!**/vendor/**' -g '!**/{dist,build,out,target,coverage,.venv,venv,dbt_packages,logs}/**'
   -g '!**/{test,tests,__tests__,spec,specs,e2e,fixtures,__fixtures__,mocks,__mocks__,testdata}/**' -g '!**/*.{spec,test}.*' -g '!**/{docs,ai,.claude}/**' -g '!**/*.{md,mdx,lock}')
NC=(rg -v --pcre2 '^[^:]+:\d+:\s*(?://|/\*|\*(?:\s|/|$)|#|--)')
graph LN 10
# 1 LN-1 hard-coded relations: the hand lane over model SQL (G's LN-1 rows are the same class with CTEs removed)
h '1 relations written by hand'; rg -n --pcre2 '(?i)\b(?:from|join)\s+(?!\{\{|information_schema\b|lateral\b|unnest\b)["`]?[a-z_]\w*["`]?\.["`]?[a-z_]\w*["`]?(?:\.["`]?[a-z_]\w*["`]?)?(?!\s*\()' -g '**/models/**/*.sql' -g '**/snapshots/**/*.sql' "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"; ck 1 ${PIPESTATUS[0]}
# 2 LN-2 layer direction: G rows (marts/intermediate reading source(); staging joining sources); 2a source() calls outside staging by path
h '2 source() past staging'; rg -n --pcre2 '\{\{\s*source\s*\(' -g '**/models/marts/**' -g '**/models/intermediate/**' -g '**/models/mart/**' "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"; ck 2a ${PIPESTATUS[0]}
# 3 LN-3 readers outside the graph: 3a exposures declared · 3b marts' physical names named outside the dbt project · 3c runtime lineage present
h '3 exposures'; rg -c --pcre2 '^\s*exposures\s*:' -g '*.{yml,yaml}' "${X[@]}" "${ROOTS[@]}"; ck 3a $?
[ -s "$OUT/graph/models.tsv" ] && awk -F'\t' 'NR>1 && $5=="marts" {sub(/^model\./,"",$2); print $2}' "$OUT/graph/models.tsv" | sort -u > "$OUT/MARTS.txt"
h '3 each mart and its readers outside dbt'; [ -s "$OUT/MARTS.txt" ] && while IFS= read -r m; do r=$(rg -l -w "$m" -g '!**/models/**' -g '!**/snapshots/**' -g '!**/target/**' -g '!**/dbt_project.yml' "${X[@]}" "${ROOTS[@]}" | tr '\n' ' '); echo "$m → ${r:-no reader outside dbt}"; done < "$OUT/MARTS.txt"
h '3 runtime lineage'; rg -l --pcre2 '\bopenlineage\b|\bdbt-ol\b|OPENLINEAGE_URL' -i "${X[@]}" "${ROOTS[@]}"; ck 3c $?
# 4 LN-4 orphans: G rows (unread non-mart models; declared sources never read); 4a schedules that select by name (read whether a 'dead' model is selected)
h '4 schedules that select by name'; rg -n --pcre2 '\bdbt\s+(?:run|build)\b[^\n]*(?:--select|-s)\s+[^\n]+' -g '**/.github/workflows/*.{yml,yaml}' -g '**/.gitlab-ci.yml' -g '**/dags/**' -g '**/Makefile' -g '**/*.sh' --hidden "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"; ck 4a ${PIPESTATUS[0]}
# IN-APP lane: which application files name each derived/analytical table in raw SQL (the reader list for rollups and views)
h 'app tables read by raw SQL (count)'; rg -o -I --no-filename --pcre2 -r '$1' '(?i)\b(?:from|join)\s+"?((?:\w+_)?\w+_(?:daily|hourly|weekly|monthly|summary|stats|rollups?|agg|totals|facts|snapshots?|mv)|(?:mv|analytics|reporting|rpt)_\w+)"?\b' -g '*.{ts,js,py,rb,php,java,kt,go,sql}' -g '!**/{migrations,migration}/**' "${X[@]}" "${ROOTS[@]}" | sort | uniq -c | sort -rn | head -30
# TRACE (on demand): NODE's downstream and upstream closure from edges.tsv
[ -n "$NODE" ] && [ -s "$OUT/graph/edges.tsv" ] && py trace.py "$OUT/graph/edges.tsv" "$NODE"
exit $RC
