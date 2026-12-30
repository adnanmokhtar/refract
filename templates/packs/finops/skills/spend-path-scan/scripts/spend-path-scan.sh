#!/usr/bin/env bash
# spend-path-scan.sh: the places this skill's page asks you to read. Every line printed is a candidate, not a finding.
# Usage: spend-path-scan.sh [root]    RUN=<folder outside the repository> keeps the tables · DIRS="a b" searches only those folders
# Output: "== §<n> <what>" and its lines. Nothing under a header: searched and empty. Exit: 0 all ran, 3 something printed NOT-RUN, 2 bad root.
# Windows (Git Bash): Python ends its lines with CRLF, and `python3` is often the shop's empty stub beside a real `python`.
[[ ! ${OSTYPE:-} =~ ^(msys|cygwin) ]] || python3() {
  local p; p=$(type -P python3) || p=""
  case "$p" in "" | */WindowsApps/*) p=python ;; esac
  PYTHONUTF8=1 "$p" "$@" | tr -d '\r'; return "${PIPESTATUS[0]}"
}
HERE="$(cd -P "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; LIB="$HERE/../../unit-cost-probe/scripts"
[ -f "$LIB/cost-lib.sh" ] || { echo 'NOT-RUN (the unit-cost-probe skill is not installed beside this one): search by hand with the words on the page'; exit 3; }
. "$LIB/cost-lib.sh" spend-path-scan "${1:-.}"
X=(-g '!**/node_modules/**' -g '!**/vendor/**' -g '!**/{dist,build,out,target,coverage,.next,.turbo,.venv,venv}/**'
   -g '!**/{test,tests,__tests__,spec,e2e,fixtures,__fixtures__,mocks,__mocks__,testdata,examples,scripts,seeds}/**'
   -g '!**/*.{spec,test,e2e-spec,stories}.*' -g '!**/*.test-data.*' -g '!**/{migrations,locales,i18n,translations}/**' -g '!**/{.git,.claude}/**' -g '!**/ai/audits/**')
CODE=(-g '*.{ts,mts,cts,js,mjs,cjs,py,go,java,kt,rb,php,cs}' "${X[@]}")
CFG=(-g '*.{yaml,yml,env,toml,ini,properties}' -g '*.env.*' -g '**/env.schema.*' -g '**/{config,configuration,settings}.{ts,js,py}' "${X[@]}")
# 0 the paid-dependency inventory: 0a SDK imports, 0b provider hosts, 0c configured base URLs (a gateway reached by URL
#   has no SDK and no host literal); 0d, when the ai-engineering pack is installed, its call-site inventory instead of an LLM grep
h '0a paid SDKs'; rg -n --pcre2 '(from\s+|require\(\s*|import\s+)["\x27](openai|@anthropic-ai/sdk|@ai-sdk/\w+|ai|@google/genai|@google/generative-ai|cohere-ai|@mistralai/mistralai|twilio|@sendgrid/mail|@mailchimp/\w+|postmark|mailgun\.js|@vonage/\w+|messagebird|@googlemaps/\w+|@mapbox/\w+|stripe)["\x27]|^\s*(import|from)\s+(openai|anthropic|cohere|mistralai|twilio|sendgrid|googlemaps|vonage|postmarker|stripe)\b|"github\.com/(sashabaranov/go-openai|openai/openai-go|anthropics/anthropic-sdk-go|twilio/twilio-go)' "${CODE[@]}" "${ROOTS[@]}"; ck 0a $?
h '0b paid hosts'; rg -n --pcre2 '\b(api\.openai\.com|api\.anthropic\.com|openrouter\.ai|generativelanguage\.googleapis\.com|api\.mistral\.ai|api\.cohere\.(ai|com)|api\.twilio\.com|api\.sendgrid\.com|api\.mailgun\.net|api\.postmarkapp\.com|maps\.googleapis\.com|api\.mapbox\.com|graph\.facebook\.com|rest\.nexmo\.com|api\.vonage\.com)\b' "${CODE[@]}" "${CFG[@]}" "${ROOTS[@]}"; ck 0b $?
h '0c configured base URLs, counted'; rg -o --no-filename -N --pcre2 '\b[A-Z][A-Z0-9]*(_[A-Z0-9]+)*_(BASE_URL|API_URL|GATEWAY_URL|API_BASE|ENDPOINT_URL|API_HOST)\b' "${CODE[@]}" "${CFG[@]}" "${ROOTS[@]}" | sort | uniq -c | sort -rn; ck 0c ${PIPESTATUS[0]}
LS="$HERE/../../llm-gateway-audit/scripts/llm-sites.py"
h '0d model call sites (count)'; if [ -f "$LS" ] && command -v python3 >/dev/null 2>&1; then python3 -I -B "$LS" "${ROOTS[@]}" --out="$OUT/llm" >/dev/null && wc -l < "$OUT/llm/sites.tsv" && echo "   table: $OUT/llm/sites.tsv"; else echo '   ai-engineering pack not installed: model calls come from 0a to 0c'; fi
# 1 PS-1 aggregate caps and kill switches: env-style names too (SMS_MONTHLY_CAP: `_` is a word character, so the
#   left edge is a look-behind, not \b) · 2 PS-2 billed-unit counters (read beside the 0 clients)
h '1 caps and kill switches'; rg -n -i --pcre2 '(?<![a-z0-9])(monthly|daily|org|workspace|global|account|total)[_-]?(spend|budget|cost|token|credit|usage|call|request|message|sms|lookup|unit)s?[_-]?(cap|limit|budget|ceiling|quota)s?\b|(?<![a-z0-9])monthly[_-]?(cap|ceiling)s?\b|\bspend[_-]?(cap|limit)\b|\bkill[_-]?switch\b|\b(cost|spend|budget)[_-]?(guard|breaker)\b' "${CODE[@]}" "${CFG[@]}" "${ROOTS[@]}"; ck 1 $?
h '2 counters'; rg -n --pcre2 '\bnew\s+(client\.|prom\.|promClient\.)?(Counter|Histogram)\s*\(|\.create(Counter|Histogram|UpDownCounter)\s*\(|\b(Counter|Histogram)\(\s*["\x27]\w+|@(Counted|Timed)\b|\bmeter\.(counter|histogram)\(' "${CODE[@]}" "${ROOTS[@]}"; ck 2 $?
# 3 PS-3 the provider-side limit written down (runbooks, ADRs, docs: ai/runbooks included)
h '3 provider limits written down'; rg -n -i --pcre2 '\b(spend(ing)?|usage|monthly|hard)\s+(limit|cap)s?\b|\benforced_spend_limit_reached\b|\bproject_spend_limit_exceeded\b|\b(rate|usage)\s+tier\b|\bspend\s+alerts?\b' -g '*.{md,mdx}' "${X[@]}" -g '!**/CHANGELOG.md' "${ROOTS[@]}"; ck 3 $?
# 4 FQ-1 schedules of every style (4a code, 4b manifests) and the replica counts that multiply them (4c)
h '4 schedules in code'; rg -n --pcre2 '@(Cron|Interval)\s*\(|\bsetInterval\s*\(|\b(cron|nodeCron)\.schedule\s*\(|\bnew\s+CronJob\s*\(|\brepeat\s*:\s*\{\s*(every|pattern|cron)\b|\bupsertJobScheduler\s*\(|@Scheduled\s*\(|@periodic_task\b|\bbeat_schedule\b|\bschedule\.every\(|\bcrontab\s*\(|\badd_job\s*\(|\.AddFunc\s*\(|\bcron\.New\s*\(|\bscheduleAtFixedRate\b|\btime\.NewTicker\s*\(' "${CODE[@]}" "${ROOTS[@]}"; ck 4a $?
h '4 schedules in manifests'; rg -n --pcre2 '^\s*schedule:\s*["\x27]?[\d*/,@\- a-z]+["\x27]?\s*$|^\s*pollingInterval:\s*\d+' -g '*.{yaml,yml}' "${X[@]}" "${ROOTS[@]}"; ck 4b $?
h '4 replica counts'; rg -n --pcre2 '^\s*(replicas|minReplicas|maxReplicas|minReplicaCount|maxReplicaCount)\s*:\s*\d+|\b(WEB_CONCURRENCY|WORKER_CONCURRENCY|CELERYD_CONCURRENCY)\b' -g '*.{yaml,yml}' -g '*.env*' "${X[@]}" "${ROOTS[@]}"; ck 4c $?
# 5 FQ-2 queue receives (5a) vs long-poll settings (5b) per file; IaC queues (5c) vs receive_wait_time_seconds (5d)
h '5 queue receives per file'; rg -c --pcre2 '\b(ReceiveMessageCommand|receiveMessage|receive_message|ReceiveMessageInput|ReceiveMessage)\b' "${CODE[@]}" "${ROOTS[@]}"; ck 5a $?
h '5 receives that wait, per file'; rg -c --pcre2 '\b(WaitTimeSeconds|wait_time_seconds)\b\s*[:=(]\s*(aws\.Int(32|64)\()?\s*[1-9]' "${CODE[@]}" "${ROOTS[@]}"; ck 5b $?
h '5 queues in code, per file'; rg -c --pcre2 '^\s*resource\s+"aws_sqs_queue"|Type:\s*["\x27]?AWS::SQS::Queue' -g '*.{tf,tofu,yaml,yml,json}' "${X[@]}" "${ROOTS[@]}"; ck 5c $?
h '5 queues that wait, per file'; rg -c --pcre2 '^\s*(receive_wait_time_seconds\s*=\s*[1-9]|ReceiveMessageWaitTimeSeconds:\s*["\x27]?[1-9])' -g '*.{tf,tofu,yaml,yml,json}' "${X[@]}" "${ROOTS[@]}"; ck 5d $?
# 6 FQ-3 unbounded loops (read whether a sleep, backoff or blocking receive sits inside)
h '6 endless loops'; rg -n --pcre2 '\bwhile\s*\(\s*(true|1|!this\.\w*stop\w*)\s*\)|\bwhile\s+(True|1)\s*:|^\s*for\s*\{\s*$|\bfor\s*\(\s*;\s*;\s*\)|\bloop\s*\{' "${CODE[@]}" "${ROOTS[@]}"; ck 6 $?
exit $RC
