#!/usr/bin/env bash
# job-lifecycle-scan.sh — background job and schedule search lanes (read-only)
# Usage: bash job-lifecycle-scan.sh [root ...]      run from the repository root; default root: .
# Output: one labelled line per hit, then which labels had none. A hit is a candidate, not a finding.
# Env:    SCAN=<dir> scratch and full output · DT=<path> dto-types.py · CAP=<n> lines printed per label (40)
# Exit:   0 ran · 1 a search failed (named; that lane did not run) · 3 nothing ran.  bash 3.2, ripgrep with PCRE2.
# Windows (Git Bash): Python ends its lines with CRLF, and `python3` is often the shop's empty stub beside a real `python`.
[[ ! ${OSTYPE:-} =~ ^(msys|cygwin) ]] || python3() {
  local p; p=$(type -P python3) || p=""
  case "$p" in "" | */WindowsApps/*) p=python ;; esac
  PYTHONUTF8=1 "$p" "$@" | tr -d '\r'; return "${PIPESTATUS[0]}"
}
if [ $# -gt 0 ]; then ROOTS=("$@"); else ROOTS=(.); fi
for r in "${ROOTS[@]}"; do [ -e "$r" ] || { echo "NOT-RUN: no such root: $r"; exit 3; }; done
command -v rg >/dev/null 2>&1 || { echo 'NOT-RUN: ripgrep (rg) is absent. No lane ran; search by hand.'; exit 3; }
rg --pcre2-version >/dev/null 2>&1 || { echo 'NOT-RUN: this ripgrep has no PCRE2. No lane ran; search by hand.'; exit 3; }
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SCAN="${SCAN:-$(mktemp -d "${TMPDIR:-/tmp}/job-lifecycle-scan.XXXXXX")}"; mkdir -p "$SCAN"
scan() {
BASE="${BASE:-}"   # §3 diff lane: BASE=<base-branch> runs it; empty → N/A (the 3w whole-repo lane always runs)
CODE=(-g '*.{ts,mts,cts,js,mjs,cjs,py,java,kt,cs,go,php,rb}')
X=(-g '!**/node_modules/**' -g '!**/vendor/**' -g '!**/{dist,build,out,target,coverage,.next,.venv,venv,generated,__generated__}/**'
   -g '!**/{test,tests,__tests__,spec,specs,e2e,fixtures,__fixtures__,mocks,__mocks__,testdata}/**'
   -g '!**/*.{spec,test,e2e-spec,stories}.*' -g '!**/test_*.py' -g '!**/*_test.go' -g '!**/*.d.ts' -g '!**/*.min.*'
   -g '!**/{migrations,migration,db/migrate,seeders,seeds}/**' -g '!**/{locales,locale,i18n,translations}/**' -g '!**/{docs,ai,.claude}/**')
NC=(rg -v --pcre2 '^[^:]+:\d+:\s*(?://|/\*|\*(?:\s|/|$)|#(?!\[))')   # drops comment-only lines
# F1 queue, scheduler and workflow libraries — ranges from manifests; exact versions from the lockfile (gate 3; V357)
rg -n --no-heading --pcre2 '"(bullmq|bull|bee-queue|@nestjs/bullmq|@nestjs/bull|@nestjs/schedule|cron|node-cron|node-schedule|toad-scheduler|agenda|bree|pg-boss|graphile-worker|@temporalio/\w+)"\s*:\s*"[^"]+"' -g '**/package.json' -g '!**/node_modules/**' . | L F1
rg -n --no-heading --pcre2 '"node_modules/(?:bullmq|bull|@nestjs/schedule|cron|node-cron|agenda|pg-boss)":\s*\{|^\s*["\x27]?/?(?:bullmq|bull|@nestjs/bullmq|@nestjs/schedule|cron|node-cron|agenda|pg-boss)@\d[\w.-]*' -g '**/{package-lock.json,pnpm-lock.yaml,yarn.lock}' -g '!**/node_modules/**' . | L F1
rg -n --no-heading -i --pcre2 '^\s*["\x27]?(celery|apscheduler|rq|dramatiq|huey|arq|django-q2?|django-celery-beat|fastapi|temporalio)\b\s*[=<>~!^]|gem\s+["\x27](?:sidekiq|sidekiq-cron|good_job|solid_queue|resque|delayed_job|whenever|rails)["\x27]|"laravel/(?:framework|horizon)"\s*:|github\.com/(?:robfig/cron/v3|go-co-op/gocron\S*|hibiken/asynq|riverqueue/river)\s+v|go\.temporal\.io/sdk\s+v|spring-boot-starter-quartz|<artifactId>quartz</artifactId>|<PackageReference Include="(?:Hangfire|Quartz)[\w.]*"' -g '**/{pyproject.toml,requirements*.txt,Pipfile,Gemfile,composer.json,go.mod,pom.xml,build.gradle*,*.csproj}' -g '!**/node_modules/**' . | L F1
# F2 the zone a zone-less schedule runs in (process TZ, framework zone settings) and the Spring virtual-thread switch (§4, §6)
rg -n --no-heading --pcre2 '^\s*ENV\s+TZ[\s=]|^\s*-?\s*TZ\s*[:=]|name:\s*["\x27]?TZ["\x27]?\s*$|-Duser\.timezone=|process\.env\.TZ\s*=|^\s*TIME_ZONE\s*=|^\s*(?:CELERY_)?(?:timezone|TIMEZONE|CELERY_TIMEZONE)\s*=|\benable_utc\s*=|\bconf\.timezone\s*=|["\x27]timezone["\x27]\s*=>|\bschedule_timezone\b|spring\.threads\.virtual\.enabled|^\s*virtual:\s*$' -g '**/{Dockerfile*,*.dockerfile,*.yaml,*.yml,.env*,*.env,*.properties,settings*.py,celery*.py,celeryconfig.py,config/app.php}' "${X[@]}" . | L F2
# 0 THE INVENTORY — schedule entries, processors, producers, guards. Every § reads it first (P5: a base processor or scheduler wrapper is one row)
SCHED='@(?:Cron|Interval|Timeout)\s*\(|\bnew\s+CronJob\s*\(|\bCronJob\.from\s*\(|\b\w+\.schedule\s*\(\s*["\x27\x60][\d*/,?LW# -]+["\x27\x60]|\bscheduleJob\s*\(|\.add_job\s*\(|@\w+\.scheduled_job\s*\(|\bbeat_schedule\b|\bCELERYBEAT_SCHEDULE\b|\bSchedule::(?:command|job|call|exec)\s*\(|\$schedule->(?:command|job|call|exec)\s*\(|@Scheduled\s*\(|\.AddFunc\s*\(|\.AddJob\s*\(|\bRecurringJob\.AddOrUpdate\b|\bupsertJobScheduler\s*\(|\brepeat\s*:\s*\{'
PROC='@Processor\s*\(|\bextends\s+WorkerHost\b|\bnew\s+Worker\s*\(|@(?:shared_task|job)\b|@\w+\.(?:task|actor)\b|<\s*(?:ApplicationJob|ActiveJob::Base)\b|include\s+Sidekiq::(?:Job|Worker)\b|implements\s+ShouldQueue\b|implements\s+(?:org\.quartz\.)?Job\b|extends\s+QuartzJobBean\b|\basynq\.NewServeMux\b'
PROD='\b\w*(?:[Qq]ueue|[Pp]roducer|[Jj]obs|dlq)\w*\s*\.\s*(?:add|addBulk|enqueue\w*)\s*\(|\.(?:delay|apply_async|send_task|enqueue_call)\s*\(|\.perform_(?:later|async|in|at)\b|\b[A-Z]\w+::dispatch(?:Sync|AfterResponse)?\s*\(|\bdispatch\s*\(\s*new\s+\w+|BackgroundJob\.(?:Enqueue|Schedule)\b|\bclient\.Enqueue\s*\('
GUARD='\b(?:withLeaderLock|underLease|withLock|acquireLock|tryLock|tryAcquire|[Rr]edlock|pg_try_advisory(?:_xact)?_lock|pg_advisory(?:_xact)?_lock|SchedulerLock|withoutOverlapping|onOneServer|DisallowConcurrentExecution|SkipIfStillRunning|DelayIfStillRunning)\b|\bSKIP\s+LOCKED\b|(?i:\bon\s+conflict\b[^\n]*\bdo\s+nothing\b)|["\x27]NX["\x27]|\bthis\.(?:is)?(?:[Rr]unning|[Bb]usy|[Ii]nFlight|[Ll]ocked)\b|\bself\.(?:is_)?(?:running|busy|locked)\b'
rg -l --null --pcre2 "$SCHED" "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" > "$SCAN/sched"
rg -l --null --pcre2 "$PROC" "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" > "$SCAN/proc"
rg -l --null --pcre2 "$PROD" "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" > "$SCAN/prod"
xargs -0 -r rg -l --pcre2 "$GUARD" < "$SCAN/sched" | sort > "$SCAN/guarded"
n() { tr -cd '\0' < "$1" | wc -c | tr -d ' '; }
echo "0 schedule files: $(n "$SCAN/sched") (guarded: $(wc -l < "$SCAN/guarded" | tr -d ' ')) · processor files: $(n "$SCAN/proc") · producer files: $(n "$SCAN/prod")"
echo "0 schedule entries: $(xargs -0 -r rg -c --no-heading --pcre2 "$SCHED" < "$SCAN/sched" | awk -F: '{s+=$NF} END {print s+0}') · processors: $(xargs -0 -r rg -c --no-heading --pcre2 "$PROC" < "$SCAN/proc" | awk -F: '{s+=$NF} END {print s+0}') · producer calls: $(xargs -0 -r rg -c --no-heading --pcre2 "$PROD" < "$SCAN/prod" | awk -F: '{s+=$NF} END {print s+0}')"
rg -n --no-heading --pcre2 'class\s+\w+\s+extends\s+(?!WorkerHost\b)\w*(?:WorkerHost|Processor|Job|Worker)\b|\bfunction\s+\w*(?:[Ll]ease|[Ll]eader|[Ll]ock)\w*\s*\(' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | head -20 | L 0
# every entry, so each one is asked every question
xargs -0 -r rg -H -n --no-heading --pcre2 "$SCHED" < "$SCAN/sched" | "${NC[@]}" | L JLsched
xargs -0 -r rg -H -n --no-heading --pcre2 "$PROC" < "$SCAN/proc" | "${NC[@]}" | L JLproc
xargs -0 -r rg -H -n --no-heading --pcre2 "$PROD" < "$SCAN/prod" | "${NC[@]}" | L JLprod
# 1 the payload carries a model: pickle (1a); an identifier, not an id or a literal, handed to a producer (1b, read whether it is an entity); Quartz JobDataMap (1c)
rg -n --no-heading --pcre2 '\btask_serializer\s*=\s*["\x27]pickle|\baccept_content\s*=[^\n]*pickle|CELERY_(?:TASK_)?SERIALIZER\s*=\s*["\x27]pickle|\bserializer\s*=\s*["\x27]pickle' -g '*.py' "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | L 1a
xargs -0 -r rg -n --no-heading --pcre2 '(?:\.(?:delay|perform_later|perform_async)\s*\(|\.apply_async\s*\(\s*[\[(]|\b\w*(?:[Qq]ueue|[Pp]roducer|[Jj]obs)\w*\s*\.\s*(?:add|enqueue\w*)\s*\(\s*(?:["\x27\x60][^"\x27\x60]+["\x27\x60]|[\w.]+)\s*,|\bdispatch\s*\(\s*new\s+\w+\s*\(|::dispatch\s*\()\s*(?:this\.|self\.|@)?(?![\w.]*(?:_id|_ids|_pk|Id|Ids|ID|Key|_key|uuid|Uuid|\.id|\.pk|\.uuid|\.key)\b)(?!(?:true|false|null|None|nil|undefined)\b)[a-z_][\w.]*\s*[,)\]]' < "$SCAN/prod" | "${NC[@]}" | L 1b
rg -n --no-heading --pcre2 '\bJobDataMap\b[^\n]*\.put\s*\(|\.usingJobData\s*\(\s*["\x27]\w+["\x27]\s*,\s*(?!["\x27\d])[a-z]\w*\s*\)' -g '*.{java,kt}' "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | L 1c
# 2 a record deleted between enqueue and perform: Rails jobs and the base class without discard_on (2a); Laravel SerializesModels without $deleteWhenMissingModels (2b);
#   throw-on-missing loads inside processor files (2c — a not-found branch, a discard or a typed non-retryable error clears the row on read)
echo "2a rails jobs: $(rg -l --pcre2 '<\s*(?:ApplicationJob|ActiveJob::Base)\b' -g '*.rb' "${X[@]}" "${ROOTS[@]}" | wc -l | tr -d ' ') · with discard_on/retry_on DeserializationError: $(rg -l --pcre2 '(?:discard_on|retry_on|rescue_from)\s*\(?\s*ActiveJob::DeserializationError' -g '*.rb' "${X[@]}" "${ROOTS[@]}" | wc -l | tr -d ' ') (a hit in application_job.rb covers every job)"
rg -l --null --pcre2 '\bSerializesModels\b' -g '*.php' "${X[@]}" "${ROOTS[@]}" | xargs -0 -r rg --files-without-match --pcre2 '\$deleteWhenMissingModels\s*=\s*true|#\[DeleteWhenMissingModels\]' | sed 's/^/2b SerializesModels, no deleteWhenMissingModels: /'
xargs -0 -r rg -n --no-heading --pcre2 '\.(?:findOneOrFail|findOrFail|findOneByOrFail|findUniqueOrThrow|findFirstOrThrow|firstOrFail|getReferenceById|orElseThrow)\s*\(|::findOrFail\s*\(|\.objects\.get\s*\(|\b\w+\.find\s*\(\s*\w*_?id\b|\.(?:one|scalar_one)\s*\(\s*\)' < "$SCAN/proc" | "${NC[@]}" | L 2c
# 3 payload or signature drift across deploys — 3w whole repo: job.data reads no literal producer payload of the same queue sets; Celery tasks whose required
#   positional args outnumber what a .delay / apply_async / send_task caller passes. Candidates — V351 settles them. Then the diff lane: changed signatures and job.data reads
if command -v python3 >/dev/null 2>&1; then python3 -I "$HERE/payload-drift.py" "$SCAN/proc" "$SCAN/prod"
else echo "3w NOT-RUN (python3 absent): read each processor's job.data reads against its producers"; fi
if [ -n "$BASE" ]; then
  git diff --name-only "$BASE"...HEAD -- "${ROOTS[@]}" | sed 's|^\./||' | sort -u > "$SCAN/changed"
  cat "$SCAN/proc" "$SCAN/prod" | tr '\0' '\n' | sed 's|^\./||' | sort -u > "$SCAN/jobfiles"
  comm -12 "$SCAN/changed" "$SCAN/jobfiles" | while IFS= read -r f; do
    git diff -U0 "$BASE"...HEAD -- "$f" | rg -n --no-heading --pcre2 '^[-+](?![-+])[^\n]*(?:\bdef\s+\w+\s*\(|\bperform\s*\(|\bhandle\s*\(|\bjob\.data\b|\b(?:interface|type)\s+\w*(?:Job|Payload|Data|Message)\w*\b|\bpublic\s+function\s+__construct\s*\(|\bdata\s+class\b|\brecord\s+\w+\s*\(|\bversion\s*[:=])' | sed "s|^|3 $f |"
  done
else echo "3 diff lane N/A (run with BASE=<base-branch>; 3w above is the whole-repo lane)"; fi
# 4 a schedule that overlaps itself on one process: Nest @Cron / npm cron without waitForCompletion (4a) and @Interval = setInterval (4b);
#   node-cron without noOverlap (4c); Laravel without withoutOverlapping (4d); Spring fixedRate under virtual threads (4e); Quartz (4f); robfig (4g);
#   APScheduler max_instances raised (4h); BullMQ schedulers (4i, read). Each hit is tagged with the file's guard words (a lock or flag clears it on read)
tag() { while IFS= read -r l; do f=${l%%:*}; f=${f#./}; if grep -qxF "./$f" "$SCAN/guarded" || grep -qxF "$f" "$SCAN/guarded"; then echo "$l   [guard in file: read]"; else echo "$l"; fi; done; }
U='(?:[^()]|\((?:[^()]|\((?:[^()]|\([^()]*\))*\))*\))'; B="$U*"   # one balanced unit; a lookahead (?:(?!word)$U)* proves the call never says <word>
rg -U -n --no-heading --pcre2 "@Cron\s*\((?=(?:(?!waitForCompletion)$U)*\))|\bCronJob\.from\s*\((?=(?:(?!waitForCompletion)$U)*\))|\bnew\s+CronJob\s*\((?=(?:(?!waitForCompletion)$U)*\))" -g '*.{ts,mts,cts,js,mjs,cjs}' "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | tag | sed 's/^/4a /'
rg -n --no-heading --pcre2 '@Interval\s*\(' -g '*.{ts,mts,cts,js,mjs,cjs}' "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | tag | sed 's/^/4b /'
rg -U -n --no-heading --pcre2 "\b\w+\.schedule\s*\(\s*[\"'\x60][\d*/,?LW# -]+[\"'\x60](?=(?:(?!noOverlap)$U)*\))" -g '*.{ts,mts,cts,js,mjs,cjs}' "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | tag | sed 's/^/4c /'
rg -U -n --no-heading --pcre2 '(?:\bSchedule::|\$schedule->)(?:command|job|call|exec)\s*\((?=(?:(?!withoutOverlapping)[^;])*;)' -g '*.php' "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | tag | sed 's/^/4d /'
rg -q --pcre2 'spring\.threads\.virtual\.enabled\s*[=:]\s*true|virtual:\s*\n\s*enabled:\s*true' -U -g '**/application*.{properties,yml,yaml}' "${X[@]}" . && rg -n --no-heading --pcre2 '@Scheduled\s*\([^)]*\bfixedRate' -g '*.{java,kt}' "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | sed 's/^/4e virtual threads on: /'
rg -l --null --pcre2 'implements\s+(?:org\.quartz\.)?Job\b|extends\s+QuartzJobBean\b' -g '*.{java,kt}' "${X[@]}" "${ROOTS[@]}" | xargs -0 -r rg --files-without-match --pcre2 '@DisallowConcurrentExecution\b' | sed 's/^/4f quartz job, no @DisallowConcurrentExecution: /'
rg -l --null --pcre2 '\bcron\.New\s*\(' -g '*.go' "${X[@]}" "${ROOTS[@]}" | xargs -0 -r rg --files-without-match --pcre2 '\b(?:SkipIfStillRunning|DelayIfStillRunning)\b' | sed 's/^/4g robfig cron, no SkipIfStillRunning: /'
rg -n --no-heading --pcre2 '\bmax_instances\s*[=:]\s*(?:[2-9]|\d{2,})\b' -g '*.py' "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | sed 's/^/4h /'
rg -n --no-heading --pcre2 '\bupsertJobScheduler\s*\(|\brepeat\s*:\s*\{' -g '*.{ts,mts,cts,js,mjs,cjs}' "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | sed 's/^/4i /'
# 5 misfire / catch-up: must-run schedule entries by handler name (5a) or path (5b) — in-process schedulers never catch up (5b and 7g match the file NAME, never a directory); APScheduler entries without
#   misfire_grace_time or coalesce (5c, scheduler-level job_defaults is the control); Quartz triggers vs misfire instructions (5d)
MUST='\w*(?i:bill|invoic|settl|payout|charge|renew|subscri|month|statement|ledger|accru|interest|reconcil|payroll|dunning|rollup|snapshot|close|cutoff|usage)\w*'
rg -U -n --no-heading --pcre2 "@(?:Cron|Scheduled|Interval)\s*\((?=$B\)[^\n]*\n(?:[ \t]*(?:@[^\n]*|//[^\n]*)?\n){0,4}?[ \t]*(?:(?:public|private|protected|async|static|void|def|fun)\s+)*$MUST\s*\()" "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | sed 's/^/5a /'
tr '\0' '\n' < "$SCAN/sched" | rg --pcre2 "(?i)(?:^|/)[^/]*(?:bill|invoic|settl|payout|charge|renew|subscri|month|statement|ledger|accru|interest|reconcil|payroll|dunning|rollup|snapshot|cutoff|usage)[^/]*$" | sed 's/^/5b /'
rg -U -n --no-heading --pcre2 "\.add_job\s*\((?=(?:(?!misfire_grace_time|coalesce)$U)*\))|@\w+\.scheduled_job\s*\((?=(?:(?!misfire_grace_time|coalesce)$U)*\))" -g '*.py' "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | sed 's/^/5c /'
echo "5c apscheduler job_defaults: $(rg -l --pcre2 '\bjob_defaults\b' -g '*.py' "${X[@]}" "${ROOTS[@]}" | wc -l | tr -d ' ') · 5d quartz triggers: $(rg -c --no-heading --pcre2 '\bnewTrigger\s*\(|\bTriggerBuilder\b' -g '*.{java,kt}' "${X[@]}" "${ROOTS[@]}" | awk -F: '{s+=$NF} END {print s+0}') misfire instructions: $(rg -c --no-heading --pcre2 'withMisfireHandlingInstruction\w*|MISFIRE_INSTRUCTION_\w+' -g '*.{java,kt}' "${X[@]}" "${ROOTS[@]}" | awk -F: '{s+=$NF} END {print s+0}')"
# 6 schedule zone: entries with no zone (6a Nest/npm cron, 6b node-cron, 6c Spring, 6d Laravel, 6e robfig, 6f APScheduler); 6g fire hours in 00:00–03:59
rg -U -n --no-heading --pcre2 "@Cron\s*\((?=(?:(?!timeZone|utcOffset)$U)*\))|\bCronJob\.from\s*\((?=(?:(?!timeZone|utcOffset)$U)*\))" -g '*.{ts,mts,cts,js,mjs,cjs}' "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | tag | sed 's/^/6a /'
rg -U -n --no-heading --pcre2 "\b\w+\.schedule\s*\(\s*[\"'\x60][\d*/,?LW# -]+[\"'\x60](?=(?:(?!timezone)$U)*\))" -g '*.{ts,mts,cts,js,mjs,cjs}' "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | sed 's/^/6b /'
rg -n --no-heading --pcre2 '@Scheduled\s*\((?=[^)]*\bcron\s*=)(?![^)]*\bzone\s*=)' -g '*.{java,kt}' "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | sed 's/^/6c /'
rg -q --pcre2 '\bschedule_timezone\b' -g '**/config/app.php' "${X[@]}" . || rg -U -n --no-heading --pcre2 '(?:\bSchedule::|\$schedule->)(?:command|job|call|exec)\s*\((?=(?:(?!->timezone\s*\()[^;])*;)' -g '*.php' "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | sed 's/^/6d /'
rg -l --null --pcre2 '\bcron\.New\s*\(' -g '*.go' "${X[@]}" "${ROOTS[@]}" | xargs -0 -r rg --files-without-match --null --pcre2 '\bWithLocation\s*\(' | xargs -0 -r rg -H -n --no-heading --pcre2 '\.AddFunc\s*\(\s*"(?!(?:CRON_)?TZ=)' | sed 's/^/6e /'
rg -U -n --no-heading --pcre2 "\.add_job\s*\([^)]*[\"']cron[\"'](?=(?:(?!timezone)$U)*\))|\bCronTrigger\s*\((?=(?:(?!timezone)$U)*\))" -g '*.py' "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | sed 's/^/6f /'
{ rg -n --no-heading --pcre2 "[\"'\x60](?:CRON_)?(?:TZ=\S+\s+)?(?:[\d*/,?LW#-]+\s+){4,5}[\d*/,?LW#A-Za-z-]+[\"'\x60]" "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
  rg -n --no-heading --pcre2 '^\s*schedule:\s*["\x27]?(?:[\d*/,?-]+\s+){4}[\d*/,?A-Za-z-]+' -g '*.{yaml,yml}' "${X[@]}" .; } |
  awk '/(timeZone|[^a-z]zone|timezone|TZ=)[^,)]*(UTC|Etc\/UTC|GMT)/ { next }
    { if (!match($0, /[\042\047\140 ](CRON_)?(TZ=[^ ]+ +)?[0-9*\/,?LW#-]+( +[0-9*\/,?LW#A-Za-z-]+){4,5}/)) next
      e=substr($0, RSTART+1, RLENGTH-1); n=split(e, f, / +/); o=(f[1] ~ /TZ=/) ? 1 : 0; h=((n-o)==6 ? f[o+3] : f[o+2]); m=split(h, t, ","); hit=0
      for (i=1;i<=m;i++) { split(t[i], r, "-"); if (r[1] ~ /^0?[0-3]$/) hit=1 }
      if (hit && h !~ /\*/) print "6g hour " h ": " $0 }'
rg -n --no-heading --pcre2 'CronExpression\.EVERY_DAY_AT_(?:MIDNIGHT|1AM|2AM|3AM)\b|CronExpression\.EVERY_(?:WEEK|1ST_DAY_OF_MONTH_AT_MIDNIGHT|QUARTER|6_MONTHS|YEAR)\b|->(?:dailyAt|at|twiceDaily|monthlyOn|weeklyOn)\s*\([^)]*["\x27]0?[0-3]:\d\d["\x27]|\b(?:crontab|add_job|CronTrigger)\s*\([^)]*\bhour\s*=\s*["\x27]?0?[0-3]\b' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | sed 's/^/6g /'
# 7 job result or failure discarded: BullMQ workers with no failed listener (7a); removeOnFail (7b → messaging-scan §3); Celery ignore_result + a result read (7c);
#   Spring @Async void (7d); FastAPI BackgroundTasks (7e); Laravel jobs with no failed() (7f); schedule files that record no failure (7g); status rows never set failed (7h)
rg -l --null --pcre2 '\bnew\s+Worker\s*\(|@Processor\s*\(' -g '*.{ts,mts,cts,js,mjs,cjs}' "${X[@]}" "${ROOTS[@]}" | xargs -0 -r rg --files-without-match --pcre2 '\.on\s*\(\s*["\x27]failed["\x27]|@OnWorkerEvent\s*\(\s*["\x27]failed["\x27]|\bQueueEvents\b' | sed 's/^/7a no failed listener: /'
rg -n --no-heading --pcre2 '\bremoveOnFail\s*:\s*(?:true|0)\b' -g '*.{ts,mts,cts,js,mjs,cjs}' "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | sed 's/^/7b /'
echo "7c ignore_result=True: $(rg -c --no-heading --pcre2 '\bignore_result\s*=\s*True\b|\btask_ignore_result\s*=\s*True\b' -g '*.py' "${X[@]}" "${ROOTS[@]}" | awk -F: '{s+=$NF} END {print s+0}') · result reads: $(rg -c --no-heading --pcre2 '\bAsyncResult\s*\(|\.get\s*\(\s*timeout\s*=' -g '*.py' "${X[@]}" "${ROOTS[@]}" | awk -F: '{s+=$NF} END {print s+0}')"
rg -U -n --no-heading --pcre2 '@Async\b(?=[^\n]*\n(?:[ \t]*@[^\n]*\n){0,3}[ \t]*(?:public|protected|private)?\s*void\b)' -g '*.{java,kt}' "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | sed 's/^/7d /'
rg -n --no-heading --pcre2 '\b\w+\.add_task\s*\(' -g '*.py' "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | sed 's/^/7e /'
rg -l --null --pcre2 'implements\s+ShouldQueue\b' -g '*.php' "${X[@]}" "${ROOTS[@]}" | xargs -0 -r rg --files-without-match --pcre2 'function\s+failed\s*\(' | sed 's/^/7f no failed(): /'
tr '\0' '\n' < "$SCAN/sched" | rg --pcre2 "(?i)(?:^|/)[^/]*(?:bill|invoic|settl|payout|charge|renew|subscri|month|statement|ledger|accru|interest|reconcil|payroll|dunning|rollup|snapshot|cutoff|usage)[^/]*$" | tr '\n' '\0' | xargs -0 -r rg --files-without-match --pcre2 '(?i)record\w*fail|\bfailed\b|failure|\.inc\s*\(|capture(?:Exception|IfExhausted)|status\s*[:=]\s*["\x27]failed|\brun(?:Log|Record|History)\b' | sed 's/^/7g must-run schedule file (5b), no failure record: /'
xargs -0 -r rg -l --null --pcre2 "status\s*[:=]\s*[\"'](?:running|processing|in_progress|started)[\"']|\bstate\s*[:=]\s*[\"'](?:running|processing)[\"']" < "$SCAN/proc" | xargs -0 -r rg --files-without-match --pcre2 "[\"']failed[\"']|\bFAILED\b|\.fail\s*\(" | sed 's/^/7h running status, no failed write: /'
# R routed rows — counted here, graded by their owners (§ Boundaries)
TXO='\.transaction(?:al)?\s*\(|\btransaction\.atomic\b|\bDB::transaction\s*\(|\.transaction\s+do\b|\$transaction\s*\(|@Transactional\b|\bBeginTx\s*\(|\btx\.run\s*\('
echo "R → database transaction-scan §1: $(xargs -0 -r rg -l --pcre2 "$TXO" < "$SCAN/prod" | wc -l | tr -d ' ') files hold a transaction opener and a producer call"
echo "R → distributed-systems messaging-scan §2/§3/§6: $(n "$SCAN/proc") processor files (consumer idempotency, poison, lock vs run time) · §3 removeOnFail: $(rg -c --no-heading --pcre2 '\bremoveOnFail\s*:\s*(?:true|0)\b' -g '*.{ts,js,mjs,cjs}' "${X[@]}" "${ROOTS[@]}" | awk -F: '{s+=$NF} END {print s+0}')"
echo "R → distributed-systems retry-deadline-scan §1/§6: $(rg -c --no-heading --pcre2 '\battempts\s*:|\bautoretry_for\b|\bretry_on\b|\bsidekiq_options\b[^\n]*\bretry\b|\bmax_retries\s*=|\$tries\b|\bbackoff\s*:' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | awk -F: '{s+=$NF} END {print s+0}') retry settings"
echo "R → distributed-systems coordination-scan §1–§4: $(wc -l < "$SCAN/guarded" | tr -d ' ') guarded schedule files (lock mechanics) · §11: the 6a/6g rows tagged [guard in file] above (a coordinated schedule's DST day)"
echo "R → distributed-systems dual-write-scan §1: $(xargs -0 -r rg -l --pcre2 '\bon_commit\s*\(|\bafterTransactionCommit\b|\bafter_(?:create_|update_)?commit\b|->afterCommit\s*\(|@TransactionalEventListener\b' < "$SCAN/prod" | wc -l | tr -d ' ') producer files enqueue after a commit · workflow-scan §2: $(rg -l --pcre2 '@temporalio/workflow|go\.temporal\.io/sdk/workflow|from\s+temporalio\s+import\s+workflow' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | wc -l | tr -d ' ') workflow files"
echo "R → performance request-path-scan §20: $(( $(n "$SCAN/sched") - $(wc -l < "$SCAN/guarded" | tr -d ' ') )) unguarded schedule files (every replica runs them) · §22: $(rg -c --no-heading --pcre2 '\b\w+\.add_task\s*\(|@Async\b|^\s*void\s+this\.\w+\(' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | awk -F: '{s+=$NF} END {print s+0}') in-process work sites"
echo "R → infrastructure k8s-wiring-scan §5: $(rg -l --pcre2 '^\s*kind:\s*CronJob\b' -g '*.{yaml,yml}' "${X[@]}" . | wc -l | tr -d ' ') CronJob manifests (timeZone, concurrencyPolicy, startingDeadlineSeconds)"
}
L() { sed "s/^/$1 /"; }
scan 2> "$SCAN/job-lifecycle-scan.err" | sed -E 's/^([0-9][0-9a-z]*|[FR]|F[0-9]) /JL\1 /' > "$SCAN/job-lifecycle-scan.txt"
awk -v cap="${CAP:-40}" -v full="$SCAN/job-lifecycle-scan.txt" '
  { n[$1]++; if (n[$1] <= cap) print; else more[$1]++ }
  END { for (k in more) print k " ... " more[k] " more: grep \"^" k " \" " full }' "$SCAN/job-lifecycle-scan.txt"
none=''; for l in JLsched JLproc JLprod JL1a JL1b JL1c JL2b JL2c JL3w JL4a JL4b JL4c JL4d JL4e JL4f JL4g JL4h JL4i JL5a JL5b JL5c JL6a JL6b JL6c JL6d JL6e JL6f JL6g JL7a JL7b JL7d JL7e JL7f JL7g JL7h; do grep -q "^$l" "$SCAN/job-lifecycle-scan.txt" || none="$none $l"; done
echo "searched, no hit:${none:- none}"
if [ -s "$SCAN/job-lifecycle-scan.err" ]; then echo 'NOT-RUN: a search failed; treat its label as not looked at:'; head -5 "$SCAN/job-lifecycle-scan.err"; exit 1; fi
exit 0
