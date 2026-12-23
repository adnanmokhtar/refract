#!/usr/bin/env bash
# warehouse-scan-audit.sh: the places this skill's page asks you to read. Every line printed is a candidate, not a finding.
# Usage: warehouse-scan-audit.sh [root]    RUN=<folder outside the repository> keeps the tables · DIRS="a b" searches only those folders
#        HISTORY=<exported jobs CSV>
# Output: "== §<n> <what>" and its lines. Nothing under a header: searched and empty. Exit: 0 all ran, 3 something printed NOT-RUN, 2 bad root.
HERE="$(cd -P "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; LIB="$HERE/../../incremental-load-scan/scripts"
[ -f "$LIB/data-lib.sh" ] || { echo 'NOT-RUN (the incremental-load-scan skill is not installed beside this one): search by hand with the words on the page'; exit 3; }
. "$LIB/data-lib.sh" warehouse-scan-audit "${1:-.}"
HISTORY="${HISTORY:-}"
X=(-g '!**/node_modules/**' -g '!**/vendor/**' -g '!**/{dist,build,out,target,coverage,.venv,venv,dbt_packages,logs}/**'
   -g '!**/{test,tests,__tests__,spec,specs,e2e,fixtures,__fixtures__,mocks,__mocks__,testdata}/**' -g '!**/{docs,ai,.claude}/**' -g '!**/*.{md,mdx,lock}')
NC=(rg -v --pcre2 '^[^:]+:\d+:\s*(?://|/\*|\*(?:\s|/|$)|#|--)')
graph CO 4
# 0 LAYOUT: partitioned / clustered models with their effective require_partition_filter, and view-chain depth, from graph.json (stdlib only)
h '0 partitions, clusters and long view chains'; [ -s "$OUT/graph/graph.json" ] && py layout.py "$OUT/graph/graph.json"
# 1 CO-1 pruning: 1a function-wrapped date/partition columns in model and scheduled SQL · 1b partition_by declared with no require_partition_filter anywhere
h '1 a function around a date column'; rg -n --pcre2 '(?i)\b(?:where|and|on)\b[^;\n]*\b(?:date|cast|to_date|date_trunc|timestamp_trunc|datetime_trunc|extract|format_date|format_timestamp|to_char|trunc)\s*\(\s*(?:\w+\.)?\w*(?:_date|_at|_ts|_time|day|event_time|partition\w*)\b' -g '**/models/**/*.sql' -g '**/{dags,etl,jobs,pipelines,queries,scheduled_queries}/**' "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"; ck 1a ${PIPESTATUS[0]}
h '1 partitions with no required filter'; rg -l --pcre2 '\bpartition_by\s*[=:]' -g '**/models/**' -g '**/dbt_project.yml' "${X[@]}" "${ROOTS[@]}" | tr '\n' '\0' | xargs -0 -r rg --files-without-match --pcre2 'require_partition_filter'
# 2 CO-2 unbounded merges: G rows (merge into a partitioned target with no incremental_predicates); 2a hand MERGE statements with no target-side bound
h '2 MERGE with no bound on the target'; rg -n -U --pcre2 '(?i)\bmerge\s+into\s+[\w."`]+(?:\s+(?:as\s+)?(\w+))?\s+using\b[\s\S]{0,600}?\bon\s+(?![^;]{0,400}?\b(?:\1|dbt_internal_dest|target|t|tgt)\.\w*(?:_date|_at|day|partition\w*)\s*(?:>=|>|between|in)\b)[^;\n]*' -g '**/models/**/*.sql' -g '**/{dags,etl,jobs,pipelines,spark}/**' -g '**/macros/**' "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | head -30; ck 2a ${PIPESTATUS[0]}
# 3 CO-3 full rebuilds: G rows (table-materialized facts); 3a --full-refresh in schedules · 3b schedules tighter than hourly that run dbt (read the freshness need)
h '3 full refresh on a schedule'; rg -n --pcre2 '\bdbt\s+(?:run|build)\b[^\n]*--full-refresh' -g '**/.github/workflows/*.{yml,yaml}' -g '**/.gitlab-ci.yml' -g '**/dags/**' -g '**/Makefile' -g '**/*.sh' -g '**/crontab*' --hidden "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"; ck 3a ${PIPESTATUS[0]}
h '3 schedules under an hour'; rg -n --pcre2 '(?:schedule(?:_interval)?\s*=\s*|cron\s*:\s*|-\s*cron\s*:\s*)["\x27]\*/(?:[1-9]|[1-5]\d)\s' -g '**/dags/**' -g '**/.github/workflows/*.{yml,yaml}' --hidden "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"; ck 3b ${PIPESTATUS[0]}
# 4 CO-4 amplification: view chains (0) and SELECT * on models of a columnar adapter (G header names the adapter)
h '4 SELECT * past staging'; rg -n --pcre2 '(?i)^\s*select\s+(?:distinct\s+)?\*\s*$|\bselect\s+(?:distinct\s+)?\*\s+from\s+(?!final\b|renamed\b)' -g '**/models/marts/**' -g '**/models/intermediate/**' "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"; ck 4 ${PIPESTATUS[0]}
# 5 CO-5 measured top cost: the recorded-history lane (a supplied or committed CSV); live history and dry runs are never run by this block
h '5 top cost from a recorded history file'; HF=("$HISTORY"); [ -n "$HISTORY" ] || { HF=(); while IFS= read -r f; do HF+=("$f"); done < <(rg --files -g '**/*{jobs,JOBS,query_history,QUERY_HISTORY}*.csv' "${X[@]}" "${ROOTS[@]}"); }
[ ${#HF[@]} -gt 0 ] && py history.py "${HF[@]}" || echo '5 N/A (no recorded history; live history and dry runs need the user'"'"'s word)'
exit $RC
