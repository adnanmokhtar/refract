#!/usr/bin/env bash
# orchestration-scan.sh: the places this skill's page asks you to read. Every line printed is a candidate, not a finding.
# Usage: orchestration-scan.sh [root]    RUN=<folder outside the repository> keeps the tables · DIRS="a b" searches only those folders
# Output: "== §<n> <what>" and its lines. Nothing under a header: searched and empty. Exit: 0 all ran, 3 something printed NOT-RUN, 2 bad root.
HERE="$(cd -P "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; LIB="$HERE/../../incremental-load-scan/scripts"
[ -f "$LIB/data-lib.sh" ] || { echo 'NOT-RUN (the incremental-load-scan skill is not installed beside this one): search by hand with the words on the page'; exit 3; }
. "$LIB/data-lib.sh" orchestration-scan "${1:-.}"
X=(-g '!**/node_modules/**' -g '!**/vendor/**' -g '!**/{dist,build,out,target,coverage,.venv,venv,dbt_packages,logs}/**'
   -g '!**/{test,tests,__tests__,spec,e2e,fixtures,__fixtures__,mocks,testdata,example_dags,examples}/**'
   -g '!**/test_*.py' -g '!**/*_test.py' -g '!**/conftest.py' -g '!**/{docs,ai,.claude}/**')
NC=(rg -v --pcre2 '^[^:]+:\d+:\s*#')
LOGL=(rg -v --pcre2 '\b(?:log(?:ger|ging)?|LOG|print)\b\s*[.(]|\.(?:info|debug|warning|error|exception)\(')
# 0 THE SURFACE: 0a Airflow, 0b Dagster, 0c Prefect files; 0d versions; 0e Airflow config that restores old defaults
h '0a Airflow files (count)'; rg -l --pcre2 '^\s*(?:from|import)\s+airflow\b|\bDAG\s*\(|@dag\b' -g '*.py' "${X[@]}" "${ROOTS[@]}" | tee "$OUT/AF.txt" | wc -l; ck 0a ${PIPESTATUS[0]}
h '0b Dagster files (count)'; rg -l --pcre2 '^\s*(?:from|import)\s+dagster\b' -g '*.py' "${X[@]}" "${ROOTS[@]}" | tee "$OUT/DG.txt" | wc -l; ck 0b ${PIPESTATUS[0]}
h '0c Prefect files (count)'; rg -l --pcre2 '^\s*(?:from|import)\s+prefect\b' -g '*.py' "${X[@]}" "${ROOTS[@]}" | tee "$OUT/PF.txt" | wc -l; ck 0c ${PIPESTATUS[0]}
cat "$OUT/AF.txt" "$OUT/DG.txt" "$OUT/PF.txt" | sort -u > "$OUT/ORCH.txt"
O=(); while IFS= read -r f; do O+=("$f"); done < "$OUT/ORCH.txt"; [ ${#O[@]} -gt 0 ] || O=("$OUT/none")
A=(); while IFS= read -r f; do A+=("$f"); done < "$OUT/AF.txt"; [ ${#A[@]} -gt 0 ] || A=("$OUT/none")
h '0d versions pinned'; rg -n --pcre2 '(?i)\b(?:apache-airflow|dagster|prefect)(?:\[[^\]]*\])?["\x27]?\s*(?:==|>=|~=|<=|=|\^|:)\s*["\x27]?\d+[\d.]*|apache/airflow:\d[\w.-]*|constraints-\d+\.\d+\.\d+' -g '*.{txt,in,toml,cfg,lock,yaml,yml}' -g '**/Dockerfile*' -g '!**/node_modules/**' "${ROOTS[@]}"; ck 0d $?
h '0e settings that restore an old default'; rg -n --pcre2 '(?i)\bcreate_cron_data_intervals\b|\bcatchup_by_default\b|AIRFLOW__SCHEDULER__(?:CREATE_CRON_DATA_INTERVALS|CATCHUP_BY_DEFAULT)' -g '*.{cfg,ini,env,yaml,yml,toml,py,sh}' -g '**/Dockerfile*' -g '!**/node_modules/**' "${ROOTS[@]}"; ck 0e $?
# 1 OR-1 wall-clock windows: clock reads in orchestrator code and operator SQL, logging lines dropped (read: does it select data or name a partition?)
h '1 clock reads'; rg -n --pcre2 '\b(?:datetime\.(?:now|utcnow|today)|pendulum\.(?:now|today)|date\.today|timezone\.utcnow|time\.time)\s*\(|(?i:\bcurrent_date\b|\bcurrent_timestamp\b|\bnow\(\)|\bgetdate\(\)|\bsysdate\b)' "${O[@]}" | "${NC[@]}" | "${LOGL[@]}" | rg -v --pcre2 '\bstart_date\s*='; ck 1 ${PIPESTATUS[0]}
# 2 OR-2 parse-time work: 2a module-level calls that do I/O (AST: outside any def/lambda/class); 2b dynamic start_date or DAG arguments
h '2 work done while the file is parsed'; [ -s "$OUT/ORCH.txt" ] && py parse-time.py "$OUT/ORCH.txt"
h '2 start_date or DAG arguments from the clock'; rg -n --pcre2 '\bstart_date\s*=\s*(?:datetime\.(?:now|utcnow|today)|pendulum\.(?:now|today)|days_ago|timezone\.utcnow|datetime\.combine\(\s*(?:date\.today|datetime\.now))|\b(?:dag_id|tags|description)\s*=\s*f["\x27][^"\x27\n]*\{(?:datetime|pendulum|time)\.' "${O[@]}" | "${NC[@]}"; ck 2b ${PIPESTATUS[0]}
# 3 OR-3 overlap and catchup: 3a concurrency > 1, catchup on, depends_on_past; 3b DAG files that never state catchup (read with the version)
h '3 parallel runs, catchup on, depends_on_past'; rg -n --pcre2 '\bmax_active_runs\s*[=:]\s*(?:[2-9]|\d{2,})\b|\bcatchup\s*=\s*True\b|\bdepends_on_past\b["\x27]?\s*[=:]\s*True\b' "${A[@]}" | "${NC[@]}"; ck 3a ${PIPESTATUS[0]}
h '3 DAG files that never state catchup'; [ -s "$OUT/AF.txt" ] && tr '\n' '\0' < "$OUT/AF.txt" | xargs -0 rg -l --pcre2 '\bDAG\s*\(|@dag\b' | tr '\n' '\0' | xargs -0 -r rg --files-without-match '\bcatchup\b'
# 4 OR-4 publish regardless of upstream: trigger rules that run after a failure
h '4 trigger rules that run after a failure'; rg -n --pcre2 '\btrigger_rule\s*=\s*(?:["\x27](?:all_done|none_failed\w*|always|one_success|one_done|all_skipped)["\x27]|TriggerRule\.(?:ALL_DONE|ALWAYS|NONE_FAILED\w*|ONE_SUCCESS|ONE_DONE|ALL_SKIPPED))' "${A[@]}" | "${NC[@]}"; ck 4 ${PIPESTATUS[0]}
# 5 OR-5 retries around writes: 5a retries > 0 (task, default_args, Prefect); 5b Prefect caching without persisted results
h '5 retries'; rg -n --pcre2 '\bretries\b["\x27]?\s*[=:]\s*[1-9]' "${O[@]}" | "${NC[@]}"; ck 5a ${PIPESTATUS[0]}
h '5 Prefect caching with no stored result'; [ -s "$OUT/PF.txt" ] && tr '\n' '\0' < "$OUT/PF.txt" | xargs -0 rg -l --pcre2 '\bcache_policy\s*=|\bcache_key_fn\s*=' | tr '\n' '\0' | xargs -0 -r rg --files-without-match --pcre2 '\bpersist_result\s*=\s*True|PREFECT_RESULTS_PERSIST_BY_DEFAULT'
# 6 OR-6 sensors with no timeout (one nesting level of parentheses read), poke mode, clock-offset dependencies
h '6 sensors with no timeout, poke mode'; rg -n -U --pcre2 '\b\w+Sensor(?:Async)?\s*\((?:(?!\btimeout\s*=)[^()]|\((?:[^()]|\([^()]*\))*\))*\)|@task\.sensor\((?:(?!\btimeout\s*=)[^()])*\)|\bmode\s*=\s*["\x27]poke["\x27]' "${A[@]}" | "${NC[@]}"; ck 6 ${PIPESTATUS[0]}
# 7 OR-7 Airflow 3 removals (finding only when 0d pins Airflow >= 3); ruff AIR3 when installed (--no-cache: nothing written)
h '7 names Airflow 3 removed'; rg -n --pcre2 '\{\{\s*(?:execution_date|next_execution_date|prev_execution_date(?:_success)?|tomorrow_ds\w*|yesterday_ds\w*|prev_ds\w*|next_ds\w*)\b|\bexecution_date\b|\bschedule_interval\s*=|from\s+airflow\.(?:operators\.(?:subdag|dummy\w*)|datasets|utils\.dates)\b|\b(?:SubDagOperator|DummyOperator|days_ago)\b|\bprovide_session\b|\bcreate_session\s*\(|\bsettings\.Session\b' "${A[@]}" | "${NC[@]}"; ck 7a ${PIPESTATUS[0]}
h '7 ruff AIR3'; if command -v ruff >/dev/null 2>&1 && [ -s "$OUT/AF.txt" ]; then tr '\n' '\0' < "$OUT/AF.txt" | xargs -0 ruff check --no-cache --select AIR3 --output-format concise; else echo '7b NOT-RUN (ruff absent or no Airflow file)'; fi
# 8 OR-8 zero-width interval: cron or preset schedule ∩ data_interval use ∩ no explicit interval timetable (0e can restore the AF2 default)
h '8 cron schedule with a data interval'; [ -s "$OUT/AF.txt" ] && tr '\n' '\0' < "$OUT/AF.txt" | xargs -0 rg -l --pcre2 '\bschedule\s*=\s*["\x27](?:@(?:hourly|daily|weekly|monthly|quarterly|yearly|annually)|[0-9*/,\- ]{9,})["\x27]' | tr '\n' '\0' | xargs -0 -r rg -l --pcre2 '\bdata_interval_(?:start|end)\b' | tr '\n' '\0' | xargs -0 -r rg --files-without-match --pcre2 'CronDataIntervalTimetable|create_cron_data_intervals'
# 9 OR-9 Dagster: 9a single-run backfill ∩ partition_key; 9b asset checks with no blocking=True (read: does the asset have dependants?)
h '9 single-run backfill that reads one partition key'; [ -s "$OUT/DG.txt" ] && tr '\n' '\0' < "$OUT/DG.txt" | xargs -0 rg -l 'BackfillPolicy\.single_run' | tr '\n' '\0' | xargs -0 -r rg -H -n --pcre2 '\bcontext\.(?:partition_key|asset_partition_key_for_output)\b'
h '9 asset checks that do not block'; rg -n -U --pcre2 '@(?:multi_)?asset_check\((?:(?!\bblocking\s*=\s*True)[^()]|\([^()]*\))*\)' -g '*.py' "${X[@]}" "${ROOTS[@]}"; ck 9b $?
exit $RC
