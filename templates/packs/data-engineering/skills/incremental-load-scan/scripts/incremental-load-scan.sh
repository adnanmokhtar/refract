#!/usr/bin/env bash
# incremental-load-scan.sh: the places this skill's page asks you to read. Every line printed is a candidate, not a finding.
# Usage: incremental-load-scan.sh [root]    RUN=<folder outside the repository> keeps the tables · DIRS="a b" searches only those folders
# Output: "== §<n> <what>" and its lines. Nothing under a header: searched and empty. Exit: 0 all ran, 3 something printed NOT-RUN, 2 bad root.
HERE="$(cd -P "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; LIB="$HERE"
[ -f "$LIB/data-lib.sh" ] || { echo 'NOT-RUN (the incremental-load-scan skill is not installed beside this one): search by hand with the words on the page'; exit 3; }
. "$LIB/data-lib.sh" incremental-load-scan "${1:-.}"
X=(-g '!**/node_modules/**' -g '!**/vendor/**' -g '!**/{dist,build,out,target,coverage,.next,.venv,venv,dbt_packages,logs}/**'
   -g '!**/{test,tests,__tests__,spec,specs,e2e,fixtures,__fixtures__,mocks,__mocks__,testdata}/**'
   -g '!**/*.{spec,test,e2e-spec,stories,d}.*' -g '!**/test_*.py' -g '!**/*_test.{py,go}' -g '!**/conftest.py'
   -g '!**/{locales,locale,i18n,translations}/**' -g '!**/{docs,ai,.claude}/**' -g '!**/*.{md,mdx,lock,min.js}')
XM=(-g '!**/{migrations,migration,db/migrate}/**')
CODE=(-g '*.{py,ipynb,scala,sql,ts,mts,js,mjs,rb,php,java,kt,go,cs}')
NC=(rg -v --pcre2 '^[^:]+:\d+:\s*(?://|/\*|\*(?:\s|/|$)|#|--)')
graph IN,CO 8
# 0 THE LOAD SURFACE: 0a dbt/SQLMesh projects · 0b Spark/Python/SQL loaders · 0c CDC configs · 0d backfill entry points · 0e scheduled writers
h '0a dbt and SQLMesh projects'; rg --files -g '**/dbt_project.yml' -g '**/sqlmesh.yaml' "${X[@]}" "${ROOTS[@]}"; ck 0a $?
h '0b loaders (count)'; rg -l -U --pcre2 '\b(?:pyspark|SparkSession|spark\.read|\.write\.mode\(|to_sql\(|read_sql\w*\(|executemany\(|copy_expert\(|(?i:merge\s+into\s+[\w."`]+(?:\s+(?:as\s+)?\w+)?\s+using\b|copy\s+[\w."]+\s*(?:\([^)]*\)\s*)?from\s+(?:stdin|\x27|\$|:)))' "${CODE[@]}" "${X[@]}" "${XM[@]}" "${ROOTS[@]}" | tee "$OUT/ETL.txt" | wc -l; ck 0b ${PIPESTATUS[0]}
h '0c change-data-capture config'; rg -l --pcre2 'io\.debezium|\bdebezium\b|"connector\.class"|^\s*connector\.class\s*[=:]|_fivetran_deleted|_ab_cdc_deleted_at' -g '*.{json,yml,yaml,properties,tf,py,sql}' "${X[@]}" "${ROOTS[@]}" | tee "$OUT/CDC.txt"; ck 0c ${PIPESTATUS[0]}
h '0d backfill and full-refresh entry points'; rg -n --pcre2 '(?:dbt\s+(?:run|build)\b[^\n]*--full-refresh|airflow\s+dags\s+backfill|\bdagster\s+\w*\s*backfill|--event-time-(?:start|end)|\bbackfill\w*\s*[:=(])' -g '*.{yml,yaml,sh,py,toml,json,cfg}' -g '**/Makefile' -g '**/Dockerfile*' -g '**/crontab*' "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"; ck 0d ${PIPESTATUS[0]}
SCH='@(?:Cron|Interval|Timeout|Processor|Scheduled)\b|\bcron\.schedule\(|\bnew\s+CronJob\(|\bschedule\.(?:every|scheduleJob)\b|@(?:shared_task|periodic_task)\b|\bbeat_schedule\b|\bsidekiq_options\b|\bShouldQueue\b|->(?:daily|hourly|everyMinute|cron)\(|\bfrom\s+airflow\b|@(?:dag|asset|flow)\b|\bDAG\('
h '0e scheduled writers (count)'; rg -l --pcre2 "$SCH" "${CODE[@]}" "${X[@]}" "${XM[@]}" "${ROOTS[@]}" | tr '\n' '\0' | xargs -0 -r rg -l -i --pcre2 '\b(?:insert\s+into|upsert\w*|on\s+conflict|merge\s+into|to_sql\(|bulk_create|insert_all|upsert_all|createMany|native(?:Insert|Update|Delete)|persist(?:AndFlush)?\(|executemany|update\s+"?\w+"?\s+set)\b|\.save\(' | sort -u > "$OUT/SW.txt"; wc -l < "$OUT/SW.txt"
cat "$OUT/SW.txt" "$OUT/ETL.txt" | sort -u > "$OUT/LOAD.txt"; F=(); while IFS= read -r f; do F+=("$f"); done < "$OUT/LOAD.txt"; [ ${#F[@]} -gt 0 ] || F=("$OUT/none")
# 1 IN-1 watermark: 1a dbt hand lane (strict > on max()); 1b loaders: a timestamp compared with > to a bound parameter or a max() (read the lookback)
h '1 strict > on max() in SQL'; rg -n --pcre2 '(?i)(?<![<=>-])>\s*\(\s*select\s+(?:coalesce\s*\(\s*)?max\s*\(' -g '*.sql' "${X[@]}" "${ROOTS[@]}"; ck 1a $?
h '1 a timestamp compared with > to a bound value'; rg -n -U --pcre2 '(?i)\b\w*(?:updated|modified|changed|synced|loaded|created|event|ingested)_?at\b["`\]]?\s*>\s*(?:\$\d+|\?|%s|%\(\w+\)s|:\w+|\$\{|\{\w*\}|\(\s*select\s+(?:coalesce\s*\(\s*)?max\()|\b(?:updatedAt|modifiedAt|syncedAt|createdAt)\s*:\s*\{\s*\$?gt\s*:|\b\w+_at__gt\s*=' "${F[@]}" | "${NC[@]}"; ck 1b ${PIPESTATUS[0]}
# 2 IN-2 no merge key: 2a dbt hand lane: incremental models with no unique_key; 2b INSERT…SELECT with no ON CONFLICT / MERGE; 2c append writers
h '2 incremental models with no unique_key'; rg -l --pcre2 'materialized\s*=\s*["\x27]incremental' -g '*.sql' "${X[@]}" "${ROOTS[@]}" | tr '\n' '\0' | xargs -0 -r rg --files-without-match --pcre2 '\bunique_key\b|insert_overwrite|microbatch'
h '2 INSERT ... SELECT with no conflict clause'; rg -n -U --pcre2 '(?i)\binsert\s+into\s+[\w."`]+(?:\s*\([^)]{0,400}\))?\s*select\b(?![^;]{0,1200}?\bon\s+(?:conflict|duplicate\s+key)\b)' "${F[@]}" | "${NC[@]}"; ck 2b ${PIPESTATUS[0]}
h '2 append writers'; rg -n -U --pcre2 '\bto_sql\((?:[^()]|\([^()]*\))*?\bif_exists\s*=\s*["\x27]append|\.write\.mode\(\s*["\x27]append|\binsertInto\(|"?insert\.mode"?\s*[:=]\s*"?insert\b' "${CODE[@]}" -g '*.{json,properties,yml,yaml}' "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"; ck 2c ${PIPESTATUS[0]}
# 3 IN-3 load-time clock: 3a filters on load/processing columns; 3b watermark state written (read whether before the sink commits); 3c naive watermark types
LC='(?:_?loaded_at|_etl_\w+|ingested_at|inserted_at|_fivetran_synced|_airbyte_extracted_at|_sdc_batched_at|_load_ts)'
h '3 filters on a load-time column'; rg -n --pcre2 "(?i)\\b$LC\\b[\"\`]?\\s*>=?\\s*" -g '*.sql' "${X[@]}" "${F[@]}" "${ROOTS[@]}" | "${NC[@]}" | sort -u; ck 3a ${PIPESTATUS[0]}
h '3 where the watermark is written'; rg -n --pcre2 '(?i)\bset_?watermark\w*\(|\bVariable\.set\(|\b(?:state|watermarks?|cursors?|checkpoints?|sync\w*)\.set\(|\.set\(\s*["\x27][\w:-]*(?:sync|watermark|cursor|last|checkpoint)|\b(?:last_?(?:run|sync|synced|loaded)\w*|watermark|high_?water\w*)\s*=\s*(?!=|(?:await\s+)?[\w.]*\.get\w*\()|\bupdate\s+"?\w*(?:state|watermark|cursor|checkpoint|sync)\w*"?\s+set\b' "${F[@]}" | "${NC[@]}"; ck 3b ${PIPESTATUS[0]}
h '3 types with no zone'; rg -n --pcre2 '(?i)\btimestamp_ntz\b|\btimestamp\s+without\s+time\s+zone\b|::timestamp\b(?!tz)|\bDATETIME\b' -g '*.sql' "${X[@]}" "${XM[@]}" "${ROOTS[@]}" | "${NC[@]}" | head -50; ck 3c ${PIPESTATUS[0]}
# 4 IN-4 deletes: 4a snapshots with no hard-delete handling (hand lane); 4b MERGE files with no delete branch (read each)
h '4 snapshots with no delete handling'; rg -l --pcre2 '\{%-?\s*snapshot\s+\w+|^\s*relation:\s' -g '**/snapshots/**' "${X[@]}" "${ROOTS[@]}" | tr '\n' '\0' | xargs -0 -r rg --files-without-match --pcre2 '\bhard_deletes\b|\binvalidate_hard_deletes\b'
h '4 MERGE files with no delete branch'; rg -l -U --pcre2 '(?i)\bmerge\s+into\s+[\w."`]+(?:\s+(?:as\s+)?\w+)?\s+using\b' "${CODE[@]}" "${X[@]}" "${XM[@]}" "${ROOTS[@]}" | tr '\n' '\0' | xargs -0 -r rg --files-without-match --pcre2 '(?i)\bwhen\s+matched\s+and\b[^\n]{0,160}\b(?:op|_op|__op|_change_type|is_deleted|__deleted|_fivetran_deleted|deleted_at|_deleted)\b|whenMatchedDelete|\bthen\s+delete\b'
# 5 IN-5 non-deterministic dedup: one order key in row_number(), dropDuplicates/drop_duplicates, distinct on
h '5 dedup with one order key, or an arbitrary row'; rg -n -U --pcre2 '(?i)\brow_number\s*\(\s*\)\s*over\s*\(\s*partition\s+by\s+[^)]*?\border\s+by\s+[^,()]+(?:\([^()]*\))?\s*(?:asc|desc)?\s*(?:nulls\s+(?:first|last)\s*)?\)|\.(?:dropDuplicates|drop_duplicates)\(|\bdistinct\s+on\s*\(' "${CODE[@]}" "${X[@]}" "${XM[@]}" "${ROOTS[@]}" | "${NC[@]}"; ck 5 ${PIPESTATUS[0]}
# 6 IN-6 schema drift: 6a dbt hand lane (incremental, no on_schema_change); 6b Spark landing reads with no mergeSchema
h '6 incremental models with no on_schema_change'; rg -l --pcre2 'materialized\s*=\s*["\x27]incremental' -g '*.sql' "${X[@]}" "${ROOTS[@]}" | tr '\n' '\0' | xargs -0 -r rg --files-without-match 'on_schema_change'
h '6 Spark reads with no mergeSchema'; rg -l --pcre2 'spark\.read\.(?:parquet|format\(\s*["\x27](?:parquet|json|avro))' "${F[@]}" | tr '\n' '\0' | xargs -0 -r rg --files-without-match 'mergeSchema'
# 7 IN-7 overwrite scope: overwrite writers with no dynamic mode / replaceWhere; truncate-and-reload in loaders
h '7 overwrite with no dynamic mode or replaceWhere'; rg -l --pcre2 '\.mode\(\s*["\x27]overwrite["\x27]\s*\)|\bINSERT\s+OVERWRITE\b' "${F[@]}" | tr '\n' '\0' | xargs -0 -r rg --files-without-match --pcre2 'partitionOverwriteMode["\x27,\s]+(?:["\x27])?dynamic|replaceWhere'
h '7 truncate and replace'; rg -n --pcre2 '(?i)\btruncate\s+(?:table\s+)?[\w."`]+|\bif_exists\s*=\s*["\x27]replace' "${F[@]}" | "${NC[@]}"; ck 7b ${PIPESTATUS[0]}
# 8 IN-8 backfill: 0d entry points above; read each against the target's strategy (append target + range re-run = double count)
# 9 IN-9 microbatch: hand lane: microbatch models (read event_time, begin, batch_size, unique_key / partition_by per adapter)
h '9 microbatch models'; rg -n --pcre2 'incremental_strategy\s*[=:]\s*["\x27]?microbatch' -g '*.{sql,yml,yaml}' "${X[@]}" "${ROOTS[@]}"; ck 9a $?
# 10 IN-10 CDC landing: delete/tombstone handling, TOAST placeholder, sink insert mode, include lists; PK-less tables (migrations IN scope)
h '10 delete, tombstone and sink settings'; [ -s "$OUT/CDC.txt" ] && tr '\n' '\0' < "$OUT/CDC.txt" | xargs -0 rg -H -n --pcre2 'ExtractNewRecordState|delete\.handling\.mode|drop\.tombstones|delete\.tombstone\.handling\.mode|tombstones\.on\.delete["\x27]?\s*[:=]\s*["\x27]?false|unavailable\.value\.placeholder|insert\.mode|table\.include\.list|snapshot\.mode'
h '10 replica identity'; rg -n --pcre2 '(?i)\breplica\s+identity\b' -g '*.{sql,ts,js,py,rb,php}' "${ROOTS[@]}"; ck 10b $?
exit $RC
