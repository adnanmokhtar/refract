#!/usr/bin/env bash
# report-scan.sh: candidate lines for fan-out totals, metrics computed twice, missing exclusions, currency sums, ratios, recognition and business days.
# Usage: OUT=<run folder outside the repo> bash report-scan.sh [server-root ...]
#   Run from the repo root. Roots hold the server code (default: .), one argument each.
#   Manifests, migrations and CI files are always searched from the repo root.
# Output: "## <group>" then its hits, path:line:text. Group N feeds class N of SKILL.md. A hit is a candidate, not a finding.
# Exit: 0 every group ran; 2 a root is missing or a group is BLOCKED; 3 NOT-RUN (rg with PCRE2 is absent).
set -u
if [ $# -gt 0 ]; then ROOTS=("$@"); else ROOTS=(.); fi
for r in "${ROOTS[@]}"; do [ -e "$r" ] || { echo "BLOCKED: no such root: $r (nothing was searched)"; exit 2; }; done
rg --pcre2-version >/dev/null 2>&1 || { echo "NOT-RUN: rg with PCRE2 is absent. No class was searched: read the files by hand."; exit 3; }
OUT="${OUT:-$(mktemp -d "${TMPDIR:-/tmp}/report.XXXXXX")}"; mkdir -p "$OUT/none"; BLOCKED=0; echo "run folder: $OUT"
h() { printf '## %s\n' "$1"; }
ck() { [ "$2" -lt 2 ] || { BLOCKED=$((BLOCKED + 1)); echo "$1 BLOCKED (rg exit $2): this group was not searched, never 0 hits"; }; }
CODE=(-g '*.{ts,mts,cts,js,mjs,cjs,py,rb,php,java,kt,go,cs,sql}')
X=(-g '!**/node_modules/**' -g '!**/vendor/**' -g '!**/{dist,build,out,target,coverage,.next,.venv,generated,__generated__}/**'
   -g '!**/{test,tests,__tests__,spec,specs,e2e,fixtures,__fixtures__,mocks,__mocks__,testdata,seeds,seeders}/**'
   -g '!**/*.{spec,test,e2e-spec,stories,d}.*' -g '!**/*.test-data.*' -g '!**/*.fixture*.*' -g '!**/test_*.py' -g '!**/*_test.go'
   -g '!**/{migrations,migration,db/migrate}/**' -g '!**/{locales,locale,i18n,translations}/**' -g '!**/{docs,ai,.claude}/**' -g '!**/*.min.*')
NC=(rg -v --pcre2 '^[^:]+:\d+:\s*(?://|/\*|\*(?:\s|/|$)|#(?!\[)|--)')   # drops comment-only lines (SQL -- included)
AGG='(?i)\b(sum|count|avg|min|max)\s*\(|\.(aggregate|annotate)\s*\(|\b(Sum|Count|Avg)\s*\(|\bfunc\.(sum|count|avg)\s*\(|\.(sum|count|average)\s*\(\s*[:"\x27]|\b(groupBy|group_by|GROUP\s+BY)\b'
# 0 THE REPORT SURFACE — raw SQL that aggregates (0a, anywhere) plus aggregating code under report / analytics / dashboard paths; metric names (0b)
{ rg -l -U --pcre2 '(?i)\bselect\b[\s\S]{0,2000}?\b(sum|count|avg)\s*\(' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}"; ck 0a-sql $? >&2
  rg -l -U --pcre2 "$AGG" -g '**/*{report,analytic,dashboard,stat,metric,kpi,insight,summary,rollup,board,export,fact,leaderboard}*' -g '**/*{report,analytic,dashboard,stat,metric,kpi,insight}*/**' "${X[@]}" "${ROOTS[@]}"; ck 0a-path $? >&2
} | grep -E '\.(ts|mts|cts|js|mjs|cjs|py|rb|php|java|kt|go|cs|sql)$' | sort -u > "$OUT/AGG.txt"; h 0a; wc -l < "$OUT/AGG.txt"
F=(); while IFS= read -r f; do F+=("$f"); done < "$OUT/AGG.txt"; [ ${#F[@]} -gt 0 ] || F=("$OUT/none")
h 0b; rg -o -N --no-filename -i --pcre2 '\b(net_?revenue|gross_?revenue|revenue|gmv|net_?sales|gross_?sales|mrr|arr|aov|average_?order_?value|refund_?rate|return_?rate|conversion_?rate|churn_?rate|ltv|clv|take_?rate|delivery_?rate|success_?rate|cancel\w*_?rate)\b' "${F[@]}" | tr 'A-Z' 'a-z' | tr -d '_' | sort | uniq -c | sort -rn; ck 0b ${PIPESTATUS[0]}
h 0c; rg -n -i --pcre2 '^\s*(-\s+)?(name|metric)\s*:\s*\w+|\b(unique|not_null|relationships|equal_rowcount|unique_combination_of_columns|expression_is_true)\b' -g '**/models/**/*.{yml,yaml}' -g '**/metrics/**/*.{yml,yaml}' -g '!**/node_modules/**' -g '!**/target/**' . | wc -l; ck 0c ${PIPESTATUS[0]}
# 1 RP-1 fan-out — an aggregate within 400 chars before a JOIN (1a, files: read the grain); ORM aggregates over a to-many join (1b)
h 1a; rg -l -U --pcre2 '(?i)\b(sum|count|avg)\s*\([\s\S]{0,400}?\bjoin\b' "${F[@]}"; ck 1a $?
h 1b; rg -n --pcre2 '\.joins\(\s*:\w+\s*\)[^\n]*\.(sum|count|average)\(|\.annotate\([^\n]*\b(Sum|Count|Avg)\(\s*["\x27]\w+__\w+|leftJoin(AndSelect)?\([^\n]*\)[^\n]*\.(select|addSelect)\([^\n]*\b(SUM|COUNT)\(' "${F[@]}" | "${NC[@]}"; ck 1b ${PIPESTATUS[0]}
# 2 RP-2 one metric two ways — for each metric name in 0b, the files that compute it (two or more: compare their filters)
h 2; for n in revenue net_revenue gross_revenue gmv net_sales aov average_order_value mrr arr refund_rate conversion_rate churn_rate delivery_rate; do c=$(rg -l -i --pcre2 "\\b${n}\\b" "${F[@]}" 2>/dev/null | wc -l | tr -d ' '); [ "$c" -gt 1 ] && echo "$n $c"; done
# 3 RP-3 exclusions — aggregate files that never name a status, test, deleted or livemode filter (the work list)
h 3; rg --files-without-match -i --pcre2 '\b(status|state|deleted_?at|is_?deleted|is_?test|test_?mode|livemode|archived|voided|cancell?ed|refunded)\b' "${F[@]}"; ck 3 $?
# 4 RP-4 currency sums — SUM of an amount with no currency within the next 300 chars; a Django sum already grouped by currency
#   (`.values(…, "currency").annotate(Sum(…))` — the GROUP BY comes BEFORE the aggregate) is skipped ((*SKIP)(*F))
h 4; rg -n -U --pcre2 '(?i)\.values\([^)]*currency[^)]*\)\s*\.annotate\([^\n]*?\bsum\([^)\n]*\)(*SKIP)(*F)|\bsum\(\s*[\w".]*(amount|total|price|value|revenue|fee|cost|net|gross|payout|balance)\w*"?\s*\)(?![\s\S]{0,300}?currency)' "${F[@]}" | "${NC[@]}"; ck 4 ${PIPESTATUS[0]}
# 5 RP-5 ratio math in SQL — division of aggregates (5a: read the cast and the zero guard); an average of an average (5b)
h 5a; rg -n -U --pcre2 '(?i)\b(count|sum)\s*\([^()]*(\([^()]*\))?[^()]*\)\s*(::\w+\s*)?/\s*(nullif\s*\(\s*)?(count|sum)\s*\(' "${F[@]}" | "${NC[@]}"; ck 5a ${PIPESTATUS[0]}
h 5b; rg -n -U --pcre2 '(?i)\bavg\s*\(\s*(avg\s*\(|"?\w*(avg|average|rate|ratio|pct|percent|mean)\w*"?\s*\))' "${F[@]}" | "${NC[@]}"; ck 5b ${PIPESTATUS[0]}
# 6 RP-6 books reconciliation — tests or jobs that compare a report figure with the ledger, invoices or the provider (tests IN scope)
h 6; rg -l -i --pcre2 '\breconcil\w*' "${CODE[@]}" -g '!**/node_modules/**' -g '!**/vendor/**' -g '!**/{dist,build}/**' "${ROOTS[@]}" | grep -iE '(report|dashboard|revenue|ledger|invoice|payout|settlement|statement|books)'; ck 6 ${PIPESTATUS[0]}
# 7 RP-7 recognition — aggregate files that filter on the current status (7a) vs the event stamps the schema already has (7b)
h 7a; rg -l -i --pcre2 '\b(status|state)\b"?\s*(=|in\b|<>|!=|not\s+in)\s*[(\x27]' "${F[@]}"; ck 7a $?
h 7b; rg -o -N --no-filename -i --pcre2 '\b(paid|confirmed|delivered|shipped|completed|cancell?ed|refunded|captured|settled|recogni[sz]ed|fulfilled|returned)_at\b' "${F[@]}" | sort | uniq -c | sort -rn; ck 7b ${PIPESTATUS[0]}
# 8 BT-1 business day — day / week / month buckets with no zone (8a); the zone policies the report surface uses (8b)
h 8a; rg -n -U --pcre2 '(?i)\bdate_trunc\(\s*\x27(day|week|month|quarter|year)\x27\s*,\s*(?![^)]*\bat\s+time\s+zone\b)[^)]*\)|\bto_char\(\s*(?![^,]*\bat\s+time\s+zone\b)[^,]*_(at|on)\b"?\s*,\s*\x27(YYYY|IYYY|MM|DD)|"?\w+_at"?\s*::\s*date\b|\b(DATE|DATE_FORMAT)\(\s*`?\w*_at`?\s*[,)]|\bTrunc(Date|Day|Week|Month)\(\s*["\x27]\w+["\x27]\s*\)|\bfunc\.date(_trunc)?\(|\bstartOf(Day|Week|Month)\(\s*new\s+Date\(\s*\)\s*\)|\bdate\.today\(\)|\bLocalDate\.now\(\s*\)|\bDate\.today\b' "${F[@]}" | "${NC[@]}"; ck 8a ${PIPESTATUS[0]}
h 8b; rg -o -N --no-filename -i --pcre2 '\bat\s+time\s+zone\s+(\x27[\w/+-]+\x27|\$\{?\w+\}?|\$\d+|:\w+|\?|\w+)' "${F[@]}" | tr 'A-Z' 'a-z' | sed -E 's/[[:space:]]+/ /g' | sort | uniq -c | sort -rn; ck 8b ${PIPESTATUS[0]}
# 9 BT-2 business days — weekday arithmetic and holiday lists (a SQL column alias `as business_day` is a name, not arithmetic)
h 9; rg -n --pcre2 '(?i)\b(?<!\bas\s)(?<!\bas\s")(business_?days?|working_?days?|add_?business\w*|workdays?|bank_?holidays?|public_?holidays?)\b|\bget(UTC)?Day\(\)\s*(===?|!==?|==|<|>)\s*[06]\b|\.weekday\(\)\s*(<|>=|in)\s*|\bisoWeekday\(\)\s*[<>=]|\bDayOfWeek\.(Saturday|Sunday|Friday|SATURDAY|SUNDAY|FRIDAY)\b|\bCalendar\.(SATURDAY|SUNDAY)\b|\bholidays?\s*[:=]\s*\[' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"; ck 9 ${PIPESTATUS[0]}
if [ "$BLOCKED" -gt 0 ]; then echo "done: $BLOCKED group(s) BLOCKED"; exit 2; fi
echo "done: every group ran"
