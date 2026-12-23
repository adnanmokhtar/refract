#!/usr/bin/env bash
# derived-data-scan.sh: the places this skill's page asks you to read. Every line printed is a candidate, not a finding.
# Usage: derived-data-scan.sh [root]    RUN=<folder outside the repository> keeps the tables · DIRS="a b" searches only those folders
# Output: "== §<n> <what>" and its lines. Nothing under a header: searched and empty. Exit: 0 all ran, 3 something printed NOT-RUN, 2 bad root.
HERE="$(cd -P "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; LIB="$HERE/../../incremental-load-scan/scripts"
[ -f "$LIB/data-lib.sh" ] || { echo 'NOT-RUN (the incremental-load-scan skill is not installed beside this one): search by hand with the words on the page'; exit 3; }
. "$LIB/data-lib.sh" derived-data-scan "${1:-.}"
X=(-g '!**/node_modules/**' -g '!**/vendor/**' -g '!**/{dist,build,out,target,coverage,.next,.venv,venv,dbt_packages,logs}/**'
   -g '!**/{locales,locale,i18n,translations}/**' -g '!**/{docs,ai,.claude}/**' -g '!**/*.{md,mdx,lock,min.js,snap}')
XM=(-g '!**/{migrations,migration,db/migrate}/**')
XT=(-g '!**/{test,tests,__tests__,spec,specs,e2e,fixtures,__fixtures__,mocks,__mocks__,testdata}/**' -g '!**/*.{spec,test,e2e-spec,stories,d}.*' -g '!**/test_*.py' -g '!**/*_test.{py,go}')
CODE=(-g '*.{ts,mts,js,mjs,cjs,py,rb,php,java,kt,go,cs,sql,prisma,ex,exs}')
NC=(rg -v --pcre2 '^[^:]+:\d+:\s*(?://|/\*|\*(?:\s|/|$)|#|--)')
# 0 THE DERIVED SURFACE: 0a scheduled/event writers · 0b insert…select…group by · 0c materialized views · 0d derived table names
SCH='@(?:Cron|Interval|Timeout|Processor|OnEvent|EventPattern|Scheduled)\b|\bcron\.schedule\(|\bnew\s+CronJob\(|\bschedule\.(?:every|scheduleJob)\b|@(?:shared_task|periodic_task)\b|\bbeat_schedule\b|\bsidekiq_options\b|\bShouldQueue\b|->(?:daily|hourly|everyMinute|cron)\(|\bnew\s+Worker\(|\.process\(\s*["\x27]'
h '0a scheduled or event writers (count)'; rg -l --pcre2 "$SCH" "${CODE[@]}" "${X[@]}" "${XT[@]}" "${ROOTS[@]}" | tr '\n' '\0' | xargs -0 -r rg -l -i --pcre2 '\b(?:insert\s+into|upsert\w*|on\s+conflict|on\s+duplicate\s+key|update\s+"?\w+"?\s+set|createMany|bulk_create|insert_all|upsert_all|native(?:Insert|Update|Delete)|persist(?:AndFlush)?\(|increment\(|\$inc\b|update_counters|refresh\s+materialized)\b|\.save\(' | sort -u > "$OUT/SW.txt"; wc -l < "$OUT/SW.txt"
h '0b insert ... select ... group by (count)'; rg -l -U --pcre2 '(?i)\binsert\s+into\s+"?[\w.]+"?[^;]{0,600}?\bselect\b[^;]{0,2000}?\bgroup\s+by\b' "${CODE[@]}" "${X[@]}" "${XT[@]}" "${ROOTS[@]}" | sort -u | tee "$OUT/ROLL.txt" | wc -l; ck 0b ${PIPESTATUS[0]}
h '0c materialized view statements (count)'; rg -n --pcre2 '(?i)\b(?:create|refresh|drop)\s+materialized\s+view\b' "${CODE[@]}" "${X[@]}" "${XT[@]}" "${ROOTS[@]}" | "${NC[@]}" | tee "$OUT/MV.txt" | wc -l; ck 0c ${PIPESTATUS[0]}
DS='(?i)(?:create\s+table\s+(?:if\s+not\s+exists\s+)?|tableName\s*:\s*|@@map\(\s*|db_table\s*=\s*|__tablename__\s*=\s*|table_name\s*=\s*|\$table\s*=\s*)["\x27`]?((?:\w+_)?\w+_(?:daily|hourly|weekly|monthly|summary|summaries|stats|rollups?|agg|aggregates?|totals|facts|snapshots?|usage|counters?|counts)|(?:daily|hourly|weekly|monthly)_\w+)(?!\w)["\x27`]?'
h '0d derived tables by name'; rg -o -I --no-filename --pcre2 -r '$1' "$DS" "${CODE[@]}" "${X[@]}" "${XT[@]}" "${ROOTS[@]}" | sort -u | tee "$OUT/DERIVED.txt" | tr '\n' ' '; echo
# the ORM classes mapped onto those tables (entity files only: migrations excluded: whose mapping line names the table), then every non-migration file naming a table or its class
rg -l --pcre2 "$DS" "${CODE[@]}" "${X[@]}" "${XT[@]}" "${XM[@]}" "${ROOTS[@]}" | tr '\n' '\0' | xargs -0 -r rg -o -I --no-filename --pcre2 -r '$1' '\bclass\s+(\w+)' | sort -u > "$OUT/ENT.txt"
cat "$OUT/DERIVED.txt" "$OUT/ENT.txt" | while IFS= read -r t; do rg -l -w "$t" "${CODE[@]}" "${X[@]}" "${XT[@]}" "${XM[@]}" "${ROOTS[@]}"; done | sort -u > "$OUT/DREF.txt"
cat "$OUT/SW.txt" "$OUT/ROLL.txt" "$OUT/DREF.txt" | sort -u > "$OUT/F.txt"; echo "derived writers+readers: $(wc -l < "$OUT/DREF.txt" | tr -d ' ') · F: $(wc -l < "$OUT/F.txt" | tr -d ' ')"
F=(); while IFS= read -r f; do F+=("$f"); done < "$OUT/F.txt"; [ ${#F[@]} -gt 0 ] || F=("$OUT/none")
# 1 MV-1 non-idempotent rollup writes: SQL self-increments, ORM increments, upsert deltas: in scheduled/event writers only
h '1 increments'; rg -n --pcre2 '(?i)\bset\s+"?(\w+)"?\s*=\s*(?:"?\w+"?\.)?"?\1"?\s*[+-]|\bon\s+conflict\b[^;]{0,200}?\bdo\s+update\s+set\s+"?(\w+)"?\s*=\s*(?:"?\w+"?\.)?"?\2"?\s*\+|\.increment\(|->increment\(|\$inc\b|\bF\(\s*["\x27]\w+["\x27]\s*\)\s*\+|\bupdate_counters\b|\bincrement!\(' "${F[@]}" | "${NC[@]}"; ck 1 ${PIPESTATUS[0]}
# 2 MV-2 recompute windows and point-in-time snapshots: the window, and what changes after it (read)
h '2 recompute windows'; rg -n --pcre2 '(?i)\bsub(?:Days|Hours)\(|\b(?:window|lookback|recompute)_?days\s*[:=]\s*[1-9]\d*|\binterval\s+["\x27]\d+\s+days?["\x27]|\bnow\(\)\s*-\s*interval\b|\btimedelta\(\s*days\s*=|\bDuration\.ofDays\(|\.subtract\(\s*\d+\s*,\s*["\x27]days?' "${F[@]}" | "${NC[@]}"; ck 2a ${PIPESTATUS[0]}
h '2 scheduled snapshots'; rg -l --pcre2 "$SCH" -g '**/*{snapshot,Snapshot,snapshots,history,History,closing,period,Period}*' "${X[@]}" "${XT[@]}" "${ROOTS[@]}"; ck 2b $?
# 3 MV-3 reconciliation: every derived table, and the files (tests included) that name it AND reconcile/recompute/compare
h '3 each derived table and what reconciles it'; while IFS= read -r t; do r=$(rg -l -w "$t" "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | tr '\n' '\0' | xargs -0 -r rg -l -i --pcre2 '\breconcil\w*|\brecompute\w*|\bmark\w*stale\b|\bdrift\b|\bverify\w*(?:Rollup|Total|Sum)' | tr '\n' ' '); def=$(rg -n -m1 -i --pcre2 "create\\s+table\\s+(?:if\\s+not\\s+exists\\s+)?[\"\x27\`]?${t}[\"\x27\`]?\\s*\\(" "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | head -1 | cut -d: -f1,2); echo "$t defined-at=${def:-?} reconcile-files: ${r:-none}"; done < "$OUT/DERIVED.txt"
# 4 MV-4 invalidation: trigger events and column lists (read against the derived row's source columns); bulk paths that bypass row triggers
h '4 triggers with their events and columns'; rg -n -U --pcre2 '(?i)\b(?:after|before)\s+(?:insert|update|delete|truncate)(?:\s+or\s+(?:insert|update|delete|truncate))*(?:\s+of\s+[^\n]*(?:\n[^\n]*){0,3}?)?\s+on\s+"?[\w.]+"?' "${CODE[@]}" "${X[@]}" "${XT[@]}" "${ROOTS[@]}" | "${NC[@]}"; ck 4a ${PIPESTATUS[0]}
h '4 bulk paths'; rg -n --pcre2 '(?i)\btruncate\s+(?:table\s+)?"?\w+|\bnativeDelete\(\s*\w+\s*,\s*\{\s*\}\s*\)|\bdeleteMany\(\s*\)|\.delete\(\)\s*$|\bcopy\s+"?\w+"?\s*(?:\([^)]*\)\s*)?from\b' "${CODE[@]}" "${X[@]}" "${XT[@]}" "${ROOTS[@]}" | "${NC[@]}" | head -40; ck 4b ${PIPESTATUS[0]}
# 5 MV-5 materialized views: 5a refresh without CONCURRENTLY · 5b unique indexes on the views · 5c now()/current_date in a definition · 5d views never refreshed in the repo
h '5 refresh that blocks readers'; rg -n --pcre2 '(?i)\brefresh\s+materialized\s+view\s+(?!concurrently\b)"?[\w.]+' "${CODE[@]}" "${X[@]}" "${XT[@]}" "${ROOTS[@]}" | "${NC[@]}"; ck 5a ${PIPESTATUS[0]}
rg -o -I --no-filename --pcre2 -r '$1' '(?i)\bcreate\s+materialized\s+view\s+(?:if\s+not\s+exists\s+)?"?([\w.]+)' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | sort -u > "$OUT/MVN.txt"
h '5 each view: unique index and refresh'; while IFS= read -r v; do u=$(rg -c -i --pcre2 "create\\s+unique\\s+index\\b[^;]*\\bon\\s+\"?${v}\"?\\s*\\(" "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | wc -l); r=$(rg -c -i --pcre2 "refresh\\s+materialized\\s+view\\s+(?:concurrently\\s+)?\"?${v}\\b" "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | wc -l); echo "$v unique-index-files=$(echo $u) refresh-files=$(echo $r)"; done < "$OUT/MVN.txt"
h '5 now() inside a view'; rg -n -U --pcre2 '(?i)\bcreate\s+materialized\s+view\b[^;]{0,3000}?\b(?:now\(\)|current_date|current_timestamp|localtimestamp)' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | rg -i --pcre2 'now\(\)|current_(?:date|timestamp)|localtimestamp'; ck 5c $?
# 6 MV-6 grain vs zone: UTC-day buckets in derived writers, and tenant-zone readers of the derived tables (read both)
h '6 UTC-day buckets'; rg -n --pcre2 '(?i)at\s+time\s+zone\s+["\x27]UTC["\x27]\s*\)?\s*::\s*date|\bdate_trunc\(\s*["\x27]day["\x27]\s*,\s*[^,)]+\)|\bDATE\(\s*\w+\s*\)|\bTruncDate\(' "${F[@]}" | "${NC[@]}"; ck 6a ${PIPESTATUS[0]}
DR=(); while IFS= read -r f; do DR+=("$f"); done < "$OUT/DREF.txt"; [ ${#DR[@]} -gt 0 ] || DR=("$OUT/none")
h '6 readers that use a zone'; rg -n --pcre2 '(?i)\b(?:time_?zone|tz|zone|iana|tenant_?zone|process_?zone|zone_?name)\b' "${DR[@]}" | "${NC[@]}" | rg -v --pcre2 '^[^:]+:\d+:\s*(?:import|from)\b' | head -30; ck 6b ${PIPESTATUS[0]}
# 7 TB-1 naive columns (7a) × queries with exactly one AT TIME ZONE on a line (7b); ORM truncation with no zone (7c): the join is the read
h '7 columns with no zone'; rg -n --pcre2 '(?i)\btimestamp(?:\(\d\))?\s+without\s+time\s+zone\b|"?\w+_at"?\s+timestamp(?:\(\d\))?\s*(?:not\s+null|null|default|,|$)|\btype\s*:\s*["\x27]timestamp["\x27]|\bcolumnType\s*:\s*["\x27]timestamp(?:\(\d\))?["\x27]|(?-i:^\s*\w+\s+DateTime\b(?![^\n]*@db\.Timestamptz))|(?-i:\bDATETIME\b)' "${CODE[@]}" "${X[@]}" "${XT[@]}" "${ROOTS[@]}" | "${NC[@]}" | head -60; ck 7a ${PIPESTATUS[0]}
h '7 exactly one AT TIME ZONE'; rg -n --pcre2 '(?i)^(?!.*\bat\s+time\s+zone\b.*\bat\s+time\s+zone\b).*\bat\s+time\s+zone\b' "${CODE[@]}" "${X[@]}" "${XT[@]}" "${ROOTS[@]}" | "${NC[@]}"; ck 7b ${PIPESTATUS[0]}
h '7 truncation with no zone'; rg -n --pcre2 '\bTrunc(?:Date|Day|Hour|Week|Month)\((?![^)\n]*tzinfo)|\bgroup_by_(?:day|week|month|hour_of_day)\b(?![^\n]*time_zone)|\bdate_trunc\(\s*["\x27](?:day|week|month)["\x27]\s*,\s*"?\w+"?\s*\)' "${CODE[@]}" "${X[@]}" "${XT[@]}" "${ROOTS[@]}" | "${NC[@]}" | head -40; ck 7c ${PIPESTATUS[0]}
# 8 TB-2 BETWEEN on instants: SQL, Laravel, Django, Rails inclusive ranges, TypeORM
h '8 BETWEEN on instants'; rg -n --pcre2 '(?i)\b\w*(?:_at|_time|timestamp|_ts)"?\s+between\b|\bwhereBetween\(\s*["\x27]\w*(?:_at|_time)["\x27]|\b\w+_at__range\s*=|\b\w+_at:\s*[\w.()]+\s*\.\.(?!\.)\s*[\w.()]+|\b\w+(?:At|Time)\s*:\s*Between\(' "${CODE[@]}" "${X[@]}" "${XT[@]}" "${ROOTS[@]}" | "${NC[@]}"; ck 8 ${PIPESTATUS[0]}
# 9 TB-3 CONVERT_TZ with a named zone, and whether zone tables are loaded anywhere (Dockerfile, CI, infra, scripts)
h '9 CONVERT_TZ with a named zone'; rg -n --pcre2 '(?i)\bconvert_tz\s*\([^)]*["\x27][A-Za-z]+/[A-Za-z_]+' "${CODE[@]}" "${X[@]}" "${XT[@]}" "${ROOTS[@]}" | "${NC[@]}"; ck 9a ${PIPESTATUS[0]}
h '9 zone tables loaded'; rg -l 'mysql_tzinfo_to_sql|time_zone_name' --hidden "${X[@]}" "${ROOTS[@]}"; ck 9b $?
# 10 TB-4 DST-unsafe shifts: numeric offsets as zones, hour intervals as zone shifts, UTC day series for local days
h '10 offsets that ignore clock changes'; rg -n --pcre2 '(?i)\bat\s+time\s+zone\s+["\x27][+-]?\d{1,2}(?::\d\d)?["\x27]|\bconvert_tz\s*\([^)]*["\x27][+-]\d\d:\d\d["\x27]\s*\)|^(?=[^\n]*(?:date_trunc|::date|\bdate\s*\(|to_char|at\s+time\s+zone))[^\n]*[+-]\s*interval\s+["\x27]\d+\s+hours?["\x27]|\bgenerate_series\([^)]*["\x27]1\s+day["\x27]' "${CODE[@]}" "${X[@]}" "${XT[@]}" "${ROOTS[@]}" | "${NC[@]}"; ck 10 ${PIPESTATUS[0]}
exit $RC
