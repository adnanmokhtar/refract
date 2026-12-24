#!/usr/bin/env bash
# contract-diff.sh: the places this skill's page asks you to read. Every line printed is a candidate, not a finding.
# Usage: contract-diff.sh [root]    RUN=<folder outside the repository> keeps the tables · DIRS="a b" searches only those folders
#        BASE=<branch or sha> for a diff · SNAP_A, SNAP_B=<two CSV files of one table>
# Output: "== §<n> <what>" and its lines. Nothing under a header: searched and empty. Exit: 0 all ran, 3 something printed NOT-RUN, 2 bad root.
HERE="$(cd -P "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; LIB="$HERE/../../incremental-load-scan/scripts"
[ -f "$LIB/data-lib.sh" ] || { echo 'NOT-RUN (the incremental-load-scan skill is not installed beside this one): search by hand with the words on the page'; exit 3; }
. "$LIB/data-lib.sh" contract-diff "${1:-.}"
BASE="${BASE:-}"
X=(-g '!**/node_modules/**' -g '!**/vendor/**' -g '!**/{dist,build,out,target,coverage,.venv,venv,dbt_packages,logs}/**'
   -g '!**/{test,tests,__tests__,spec,specs,e2e,fixtures,__fixtures__,mocks,__mocks__,testdata}/**' -g '!**/*.{spec,test}.*' -g '!**/{docs,ai,.claude}/**')
NC=(rg -v --pcre2 '^[^:]+:\d+:\s*(?://|/\*|\*(?:\s|/|$)|#|--)')
graph SC 4
# 0 THE PUBLISHED SURFACE: 0a published or contracted models · 0b data-contract files
h '0a published or contracted models'; rg -n --pcre2 '^\s*(?:\+?access\s*:\s*["\x27]?public|\+?contract\s*:|enforced\s*:\s*true|latest_version\s*:|deprecation_date\s*:|-\s*v\s*:\s*\d+)' -g '*.{yml,yaml}' "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"; ck 0a ${PIPESTATUS[0]}
h '0b data-contract files'; rg -l --pcre2 '^\s*(?:dataContractSpecification|apiVersion\s*:\s*["\x27]?v3|kind\s*:\s*DataContract)\b' -g '*.{yml,yaml}' "${X[@]}" "${ROOTS[@]}"; ck 0b $?
# 1 SC-1 unenforced or unenforceable contracts: G rows (published with no contract; PK/unique/FK metadata-only on the adapter; contract + incremental on_schema_change; unsupported materializations) + 1a warn_unenforced off
h '1 constraints and warn_unenforced'; rg -n --pcre2 '\bwarn_unenforced\s*:\s*false\b|^\s*-?\s*type\s*:\s*(?:primary_key|unique|foreign_key)\b' -g '*.{yml,yaml}' "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"; ck 1a ${PIPESTATUS[0]}
# 2 SC-2 breaking change with no version: the git lane (removed columns, changed data_type, dropped versions) against BASE
h '2 removed or changed columns against BASE'; if [ -n "$BASE" ] && GIT_OPTIONAL_LOCKS=0 git rev-parse --verify -q "$BASE" >/dev/null 2>&1; then GIT_OPTIONAL_LOCKS=0 git diff --no-color -U0 "$BASE"...HEAD -- '*.yml' '*.yaml' '*.sql' | rg --pcre2 '^(?:\+\+\+ b/|-\s*-\s*name\s*:|[-+]\s*data_type\s*:|[-+]\s*(?:latest_version|deprecation_date|versions)\s*:|-\s*-\s*v\s*:)'; else echo "2 NOT-RUN (no BASE, or BASE not in this clone): whole-repo runs read §2 from versions:/deprecation_date in 0a only"; fi
# 3 SC-3 SELECT * past staging: G rows (final select *) + the hand lane over marts and intermediate SQL
h '3 SELECT * past staging'; rg -n --pcre2 '(?i)\bselect\s+(?:distinct\s+)?\*\s+from\s+(?!final\b|renamed\b|joined\b)|\bselect\s+(?:distinct\s+)?\w+\.\*\s' -g '**/models/marts/**' -g '**/models/intermediate/**' -g '**/models/mart/**' "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"; ck 3 ${PIPESTATUS[0]}
# 4 SC-4 an app migration drops/renames/narrows a column an analytical reader still names: 4a the DDL · 4b each column's readers (dbt YAML, CDC configs, export/sync files, raw SQL)
h '4 columns dropped, renamed or changed'; rg -n --pcre2 '(?i)\b(?:drop\s+column\s+(?:if\s+exists\s+)?|rename\s+column\s+)"?\w+"?|\balter\s+column\s+"?\w+"?\s+(?:type|set\s+data\s+type|set\s+not\s+null)\b|\.(?:dropColumn|renameColumn|dropColumns)\(\s*["\x27]\w+|\b(?:remove_column|rename_column|change_column)\s+:\w+\s*,\s*:\w+|\b(?:RemoveField|RenameField|AlterField)\(|->(?:dropColumn|renameColumn)\(\s*["\x27]\w+' -g '**/{migrations,migration,db/migrate,alembic/versions,Migrations}/**' -g '**/prisma/migrations/**' "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | tee "$OUT/DDL.txt" | head -60; ck 4a ${PIPESTATUS[0]}
rg -o -I --no-filename --pcre2 -r '$1$2$3$4$5' '(?i)\b(?:drop\s+column\s+(?:if\s+exists\s+)?|rename\s+column\s+)"?(\w{4,})"?|\balter\s+column\s+"?(\w{4,})"?\s+(?:type|set)|\.(?:dropColumn|renameColumn)\(\s*["\x27](\w{4,})|\b(?:remove_column|rename_column|change_column)\s+:\w+\s*,\s*:(\w{4,})|\bname\s*=\s*["\x27](\w{4,})["\x27]' "$OUT/DDL.txt" 2>/dev/null | sort -u > "$OUT/COLS.txt"
rg -l --pcre2 '"connector\.class"|^\s*connector\.class\s*[=:]|io\.debezium' -g '*.{json,properties,yml,yaml}' "${X[@]}" "${ROOTS[@]}" > "$OUT/CDC.txt"; RD=(); while IFS= read -r f; do RD+=("$f"); done < "$OUT/CDC.txt"
h '4 each such column and who reads it'; while IFS= read -r c; do r=$(rg -l -w "$c" -g '**/models/**/*.{yml,yaml,sql}' -g '**/snapshots/**' -g '**/{dags,etl,jobs,pipelines,loaders,spark}/**' "${X[@]}" "${ROOTS[@]}" "${RD[@]}" | sort -u | tr '\n' ' '); [ -n "$r" ] && echo "$c → $r"; done < "$OUT/COLS.txt"
# 5 SC-5 semantic break: the data lane only: two snapshots of the same table (SNAP_A, SNAP_B: absolute CSV paths) compared by distribution
h '5 two snapshots of one table compared'; SN=(); if [ -n "${SNAP_A:-}" ] && [ -n "${SNAP_B:-}" ]; then SN=(--pair "$SNAP_A" "$SNAP_B"); else while IFS= read -r f; do SN+=("$f"); done < <(rg --files -g '**/snapshots/**/*.csv' -g '**/data_snapshots/**/*.csv' "${X[@]}" "${ROOTS[@]}" | sort); fi
[ ${#SN[@]} -ge 2 ] && py snapshot-diff.py "${SN[@]}" || { if [ "${SN[0]:-}" = --pair ]; then echo '5 NOT-RUN (SNAP_A or SNAP_B is not a CSV this can read: give absolute paths)'; RC=3; else echo '5 N/A (data lane only: no two snapshots of one table in the repo, and none supplied as SNAP_A/SNAP_B)'; fi; }
# 6 SC-6 timestamp type mixing on load: casts and DDL in models and loaders; the dbt profile's session zone
h '6 timestamp casts'; rg -n --pcre2 '(?i)\btimestamp_(?:ntz|ltz|tz)\b|::timestamp\b(?!tz|_)|\bcast\s*\([^)]*\bas\s+(?:timestamp|datetime)\s*\)|\b(?:safe_)?cast\s*\([^)]*\bas\s+datetime\b|\bto_timestamp_(?:ntz|ltz)\s*\(|(?-i:\bDATETIME\b)' -g '**/models/**' -g '**/snapshots/**' -g '**/{etl,loaders,pipelines,jobs,dags,spark}/**' "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | head -40; ck 6a ${PIPESTATUS[0]}
h '6 session zone'; rg -n --pcre2 '(?i)^\s*(?:timezone|time_zone|session_parameters|query_tag)\s*:' -g '**/profiles.yml' -g '**/dbt_project.yml' --hidden "${X[@]}" "${ROOTS[@]}"; ck 6b $?
exit $RC
