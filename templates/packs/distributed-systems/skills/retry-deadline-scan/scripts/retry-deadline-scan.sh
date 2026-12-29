#!/usr/bin/env bash
# retry-deadline-scan.sh: retries that multiply, never stop or repeat a write, and deadlines nobody passes on (candidates by class)
# Usage: bash retry-deadline-scan.sh [root ...]   from the repository root; default root "."
# Prints hits under one heading per class, then the classes with no hit. A hit is a candidate, not a finding.
# CAP=<n> lines printed per heading (default 40). Exit: 0 ran, 1 a search failed (named), 3 nothing ran.
# Windows (Git Bash): Python ends its lines with CRLF, and `python3` is often the shop's empty stub beside a real `python`.
[[ ! ${OSTYPE:-} =~ ^(msys|cygwin) ]] || python3() {
  local p; p=$(type -P python3) || p=""
  case "$p" in "" | */WindowsApps/*) p=python ;; esac
  PYTHONUTF8=1 "$p" "$@" | tr -d '\r'; return "${PIPESTATUS[0]}"
}
if [ $# -gt 0 ]; then ROOTS=("$@"); else ROOTS=(.); fi
for r in "${ROOTS[@]}"; do [ -e "$r" ] || { echo "NOT-RUN: no such root: $r"; exit 3; }; done
command -v rg >/dev/null 2>&1 || { echo 'NOT-RUN: ripgrep (rg) is absent. Nothing was searched; search by hand.'; exit 3; }
rg --pcre2-version >/dev/null 2>&1 || { echo 'NOT-RUN: this ripgrep has no PCRE2. Nothing was searched; search by hand.'; exit 3; }
O="$(mktemp -d "${TMPDIR:-/tmp}/retry-deadline-scan.XXXXXX")"
g() { echo "## $1"; echo "## $1" >&2; }
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
scan() {
export LC_ALL=C   # the roots given hold the server-side code: in a monorepo name the apps (apps/api apps/worker services); config greps always search .
CODE=(-g '*.{ts,mts,cts,js,mjs,cjs,py,go,java,kt,cs,rb,php}')
X=(-g '!**/node_modules/**' -g '!**/vendor/**' -g '!**/{dist,build,out,bin,obj,target,coverage,.next,.nuxt,.output,generated,__generated__}/**'
   -g '!**/{test,tests,__tests__,spec,specs,e2e,fixtures,__fixtures__,mocks,__mocks__,testdata}/**'
   -g '!**/*.{spec,test,e2e-spec,fuzz,stories}.*' -g '!**/*_test.go' -g '!**/test_*.py' -g '!**/*Tests.cs' -g '!**/*Test.java' -g '!**/*.d.ts' -g '!**/*.min.*'
   -g '!**/{migrations,migration,seeders,seeds}/**' -g '!**/{locales,locale,i18n,translations}/**' -g '!**/{docs,ai,.claude}/**')
MAN=(-g '**/{package.json,requirements*.txt,pyproject.toml,Pipfile,go.mod,pom.xml,build.gradle,build.gradle.kts,*.csproj,Directory.Packages.props,Gemfile,composer.json}' -g '!**/node_modules/**' -g '!**/vendor/**')
NC=(rg -v --pcre2 '^[^:]+:\d+:\s*(?://|/\*|\*(?:\s|/|$)|#)')
CONS='@Processor\(|\bextends\s+\w*WorkerHost\b|\bnew\s+Worker\(|\beachMessage\b|\beachBatch\b|@(?:EventPattern|MessagePattern|RabbitSubscribe|SqsMessageHandler)\(|@(?:shared_task|app\.task|celery\.task)\b|@(?:KafkaListener|RabbitListener|SqsListener|JmsListener)\b|\bIConsumer<|\bsidekiq_options\b|\bimplements\s+ShouldQueue\b|\bworkflow\.ExecuteActivity\(|\bproxyActivities\b'
RLIB='\baxiosRetry\(|\bpRetry\(|\bfrom\s+["\x27](?:async-retry|cockatiel|p-retry|exponential-backoff)["\x27]|@retry\b|\b(?:Async)?Retrying\(|\bstamina\.retry\b|\bbackoff\.on_exception\b|\bHTTPAdapter\(\s*max_retries\b|\bRetryStrategyOptions\b|\.AddRetry\(|\bAdd(?:Standard)?ResilienceHandler\(|\.AddPolicyHandler\(|\.AddTransientHttpErrorPolicy\(|\bWaitAndRetry\w*\(|\bRetryForever\w*\(|@Retryable\b|@RetryableTopic\b|\bRetryTemplate\b|\bRetry\.of\(|\bRetryConfig\.|@Retry\(|\bretryablehttp\.NewClient\(|\bbackoff\.Retry(?:Notify)?\(|\bretry\.Do\(|\bUseMessageRetry\(|\bautoretry_for\b|\bself\.retry\(|\bretry_on\b|\bRetriable\.retriable\b'
ROPT='\bretry\??\s*:\s*(?:\{|[A-Z][A-Z0-9_]{2,}\b)|\b(?:maxRetries|max_retries|maxAttempts|max_attempts|MaxRetryAttempts|RetryMax|retryCount|retry_count|maximumAttempts)\s*[:=]\s*[\w.$-]+'
# F1 retry, HTTP and SDK libraries with their versions (gate 3: RY1-RY12 are read at these); F1b the AWS retry environment (RY10: AWS_NEW_RETRIES_2026 is opt-in); F1L the locked versions (pnpm, npm, yarn); the lockfile wins over the range
g 'F1 retry, HTTP and SDK libraries'
rg -n --no-heading --pcre2 '["\x27]?(?:axios|axios-retry|p-retry|async-retry|exponential-backoff|got|ky|undici|cockatiel|opossum|@nestjs/axios|@grpc/grpc-js|@temporalio/\w+|bullmq|@aws-sdk/[\w-]+|tenacity|backoff|stamina|urllib3|requests|httpx|celery|Polly|Polly\.Core|Microsoft\.Extensions\.Http\.Resilience|Microsoft\.Extensions\.Http\.Polly|resilience4j[\w-]*|spring-retry|spring-kafka|spring-core|hashicorp/go-retryablehttp|cenkalti/backoff\S*|avast/retry-go\S*|google\.golang\.org/grpc|faraday-retry|retriable)["\x27]?(?:\s*[:=<>~^!]=?\s*|\s+v|\s*\(|"\s+Version=")["\x27]?v?\d' "${MAN[@]}" .
g 'F1L locked versions'
rg -n --no-heading -U --pcre2 '^[ \t]*["\x27]?/?(?:axios|axios-retry|p-retry|async-retry|exponential-backoff|got|ky|undici|cockatiel|opossum|@nestjs/axios|@grpc/grpc-js|@temporalio/[\w-]+|bullmq|@aws-sdk/client-[\w-]+)@\d[\w.-]*|"node_modules/(?:axios|axios-retry|p-retry|async-retry|exponential-backoff|got|ky|undici|cockatiel|opossum|@nestjs/axios|@grpc/grpc-js|@temporalio/[\w-]+|bullmq|@aws-sdk/client-[\w-]+)":\s*\{\s*\n\s*"version":\s*"[^"]+"|^"?(?:axios|axios-retry|p-retry|async-retry|exponential-backoff|got|ky|undici|cockatiel|opossum|@nestjs/axios|@grpc/grpc-js|@temporalio/[\w-]+|bullmq|@aws-sdk/client-[\w-]+)@[^\n]*:\s*\n\s+version:?\s+"?[\d.]+' -g '**/{pnpm-lock.yaml,package-lock.json,yarn.lock}' -g '!**/node_modules/**' .
g 'F1b AWS retry environment'
rg -n --no-heading --pcre2 '\bAWS_(?:NEW_RETRIES_2026|MAX_ATTEMPTS|RETRY_MODE)\b|\bretry_mode\s*=|\bmax_attempts\s*=' --hidden -g '*.{env,yml,yaml,json,tf,toml,ini,cfg}' -g '**/.env*' -g '**/Dockerfile*' -g '**/config' -g '!.git/**' -g '!**/node_modules/**' -g '!**/package-lock.json' .
# F2 the outer layers: every job, consumer and task with its resolved attempts and backoff (messaging-scan's ds-inventory.py); F2c is its fallback
g 'F2 outer layers: every job, consumer and task with its attempts and backoff'
DSI="$HERE/../../messaging-scan/scripts/ds-inventory.py"; if command -v python3 >/dev/null 2>&1 && [ -f "$DSI" ]; then python3 -B "$DSI" .; else echo 'NOT-RUN: python3 or messaging-scan is absent: read 0c and every producer by hand' >&2; fi
# 0a retry constructs by library; 0b the retry-policy inventory; option literals and named policies (the inner layers); 0c consumer and job files (the outer layers)
g '0a retry constructs'
rg -n --no-heading --pcre2 "$RLIB" "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
g '0b retry options and named policies: the inner layers'
rg -n --no-heading --pcre2 "$ROPT|\b(?:[A-Z][A-Z0-9_]*_)?RETR(?:Y|IES)(?:_[A-Z0-9_]+)?\s*(?::\s*\w+\s*)?=\s*\{" "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
g '0c consumer and job files: the outer layers'
rg -l --pcre2 "$CONS" "${CODE[@]}" "${X[@]}" "${ROOTS[@]}"
# 1a a bare or unclassified tenacity/Spring retry; 1b a catch-all retry condition; 1c policy files with no exception filter; 1d consumer files that never classify an error (input, not a verdict)
g '1a a bare or unclassified retry'
rg -n --no-heading --pcre2 '^\s*@retry\b(?![^\n]*\bretry\s*=)|@Retryable\b(?![^\n]*\b(?:includes|include|retryFor|value|noRetryFor|excludes|exclude)\b)' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
g '1b a retry condition that takes everything'
rg -n --no-heading --pcre2 '\bautoretry_for\s*=\s*\(\s*(?:Exception|BaseException)\s*,?\s*\)|\bretry_if_exception_type\(\s*(?:Exception|BaseException)?\s*\)|\.Handle<Exception>\(\)|\bhandleAll\b|\bretryCondition\s*:\s*\(\s*\w*\s*\)\s*=>\s*true\b|\bretryExceptions\(\s*(?:Exception|Throwable)\.class' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
g '1c policy files with no exception filter'
rg -l0 --pcre2 '\bRetryStrategyOptions\b|\.AddRetry\(|\bRetryConfig\.|\bRetry\.of\(' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | xargs -0 -r rg --files-without-match --pcre2 '\bShouldHandle\b|\bretryExceptions\b|\bretryOnException\b|\bretryOnResult\b|\bignoreExceptions\b'
g '1d consumer files that never classify an error (read each, not a verdict)'
rg -l0 --pcre2 "$CONS" "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | xargs -0 -r rg --files-without-match --pcre2 '\bUnrecoverableError\b|\b(?:is)?[rR]etryable\b|\bisTransient\b|\bNonRetryable\w*|\bDoNotRetry\w*|\bdont_autoretry_for\b|\bnot_retryable\b|\bnoRetryFor\b'
# 2a no cap: forever, Infinity, None, -1, Temporal maximumAttempts 0, Forever helpers, a bare tenacity decorator; 2b files with an endless loop AND retry words (read: is it retry, polling or a reconnect? precedent 16)
g '2a no cap'
rg -n --no-heading --pcre2 '\bforever\s*:\s*true\b|\bretries\s*:\s*(?:Infinity|Number\.POSITIVE_INFINITY)\b|\bmax_retries\s*=\s*None\b|\bretryCount\s*:\s*-1\b|\bmaximumAttempts\s*:\s*0\b|\b(?:maxRetries|maxAttempts|max_attempts|MaxRetryAttempts|RetryMax)\s*[:=]\s*(?:-1\b|int\.MaxValue|Integer\.MAX_VALUE|math\.MaxInt)|\b(?:WaitAndRetry|Retry)Forever\w*\(|\$tries\s*=\s*0\b|^\s*@retry\s*(?:\(\s*\))?\s*(?:#.*)?$' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
g '2b files with an endless loop and retry words: retry, polling or reconnect?'
rg -l0 --pcre2 '\bwhile\s*\(\s*(?:true|1)\s*\)|\bfor\s*\(\s*;\s*;\s*\)|^\s*while\s+True\s*:|^\s*for\s*\{\s*$|\bloop\s+do\b' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | xargs -0 -r rg -l -i --pcre2 '\bretr(?:y|ies|ying)\b|\bre-?attempt\w*|\battempts?\b'
# 3a explicit zero, constant or unjittered delays; 3b a library whose default has no delay or no jitter, used without the option that adds it (RY2, RY3, RY5, RY8, CY3); 3c a retry that handles 429 and never reads Retry-After
g '3a zero, constant or unjittered delay'
rg -n --no-heading --pcre2 '\bBackoffType\s*=\s*DelayBackoffType\.Constant\b|\bUseJitter\s*=\s*false\b|\brandomize\s*:\s*false\b|\bnew\s+DefaultErrorHandler\(\s*\)|\bnew\s+FixedBackOff\(|\.Immediate\(\s*\d+\s*\)|\bretryDelay\s*:\s*\(\s*\)\s*=>\s*\d+|\bretry_backoff\s*=\s*False\b|\bwait_fixed\(|\bwaitDuration\(' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
g '3b a library that waits not at all or without jitter by default, and no option that adds it'
for p in '\baxiosRetry\(~~\bretryDelay\b|\bexponentialDelay\b' '\bpRetry\(~~\brandomize\s*:\s*true\b' \
  '\bretryablehttp\.NewClient\(~~\bLinearJitterBackoff\b|\.Backoff\s*=' \
  '\bRetryConfig\.|\bRetry\.of\(~~\bofExponentialRandomBackoff\b|\brandomizedWaitFactor\b|\bRandomized\w*' \
  '\bautoretry_for\b~~\bretry_backoff\s*=\s*True\b'; do   # a list, not a here-document: bash 3.2 writes one to a temp file a sandbox refuses
  rg -l0 --pcre2 "${p%%~~*}" "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | xargs -0 -r rg --files-without-match --pcre2 "${p#*~~}" | sed "s/$/  (3b)/"; done
g '3c handles 429 and never reads Retry-After'
rg -l0 --pcre2 "$RLIB" "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | xargs -0 -r rg -l0 --pcre2 '\b429\b|\bthrottl\w*|TooManyRequests' | xargs -0 -r rg --files-without-match -i --pcre2 'retry-?after|\bretryAfter\w*|\bRetryAfter\w*'
# 4a an SDK that retries by itself (AWS 3 attempts, RY10; Google/Azure clients) inside a retry construct; 4b .NET handlers stacked on one client or on every client; 4c a retry annotation or policy on a listener whose container also retries
g '4a an SDK that retries by itself inside a retry'
rg -l0 --pcre2 "$RLIB" "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | xargs -0 -r rg -H -n --no-heading --pcre2 '@aws-sdk/client-|\baws-sdk\b|\bimport\s+boto3\b|\bboto3\.client\(|software\.amazon\.awssdk|aws-sdk-go|@google-cloud/|\bfrom\s+google\.cloud\b|\bAzure\.\w+' | "${NC[@]}"
g '4b .NET handlers stacked on one client or on all'
rg -n --no-heading --pcre2 '\bConfigureHttpClientDefaults\(|\bAdd(?:Standard)?ResilienceHandler\(|\.AddPolicyHandler\(|\.AddTransientHttpErrorPolicy\(|\bAddStandardHedgingHandler\(' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
g '4c a retry on a listener whose container also retries'
rg -l0 --pcre2 '@(?:KafkaListener|RabbitListener|SqsListener|JmsListener)\b|\bUseMessageRetry\(' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | xargs -0 -r rg -H -n --no-heading --pcre2 '@Retryable\b|\bRetryTemplate\b|@Retry\(|\bUse(?:Delayed|Scheduled)Redelivery\(|\bUseMessageRetry\(' | "${NC[@]}"
# 4d the layer join (TS/Java/C# constructor injection, two hops): an outer-layer file (0c) that injects, directly or through one class, a class or interface declared in a file holding a retry site (0a/0b); each line: outer ← hop ← retrying file
T="$O"
rg -l --pcre2 "$RLIB|$ROPT" "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | sort -u > "$T/l0"
rg -l --pcre2 "$CONS" "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | sort -u > "$T/out"
rg -o -N --no-filename --pcre2 '\bimplements\s+\K[A-Z]\w+' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | sort | uniq -c | awk '$1 >= 3 {print $2}' > "$T/common"   # shared bases (UseCase, OnModuleInit) join everything: dropped
hop() { tr '\n' '\0' < "$1" | xargs -0 -r rg -H -o --no-heading --pcre2 '\b(?:class|interface)\s+\K[A-Z]\w+|\bimplements\s+\K[A-Z]\w+' | awk -F: 'FILENAME == ARGV[1] {c[$1]; next} !($2 in c)' "$T/common" - | sort -u | sort -t: -k2 > "$1.d"
  [ -s "$1.d" ] || return 0; alt=$(cut -d: -f2 "$1.d" | sort -u | paste -sd'|' -)
  rg -H -o --no-heading --pcre2 "(?:readonly|private|protected|public)\s+\w+\s*:\s*\K(?:$alt)\b" "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | sort -u | sort -t: -k2 | join -t: -1 2 -2 2 -o 1.1,0,2.1 - "$1.d" | awk -F: '$1 != $3'; }
hop "$T/l0" > "$T/j1"; cut -d: -f1 "$T/j1" | sort -u > "$T/l1"; hop "$T/l1" > "$T/j2"
g '4d who retries what: outer file ← type ← file that retries'
awk -F: 'FILENAME==ARGV[1]{o[$1]=1;next} ($1 in o){print $1" ← "$2" ← "$3}' "$T/out" "$T/j1"
g '4d the same, two hops'
awk -F: 'FILENAME==ARGV[1]{o[$1]=1;next} FILENAME==ARGV[2]{h[$1]=h[$1]" "$2"@"$3;next} ($1 in o)&&($3 in h){print $1" ← "$2" ← "$3" ←"h[$3]}' "$T/out" "$T/j1" "$T/j2"
# 5a a write sent with a retry option in the same call; 5b axios-retry clients (RY3: POST retried on a network error); 5c go-retryablehttp files that POST (RY5); 5d .NET standard handler with no unsafe-method opt-out (RY7); 5e a key minted fresh where it should be stable (read: inside the retried callback or the job body?); 5f urllib3 retries every method
g '5a a write sent with a retry option'
rg -n --no-heading -U --pcre2 '\bmethod\s*:\s*["\x27](?:POST|PATCH|post|patch)["\x27](?:(?!\bmethod\s*:)[^;]){0,600}?\bretry\??\s*:\s*(?!undefined\b|false\b|null\b|0\b)|\bretry\??\s*:\s*\{[^{};]{0,300}?\bmethods\s*:\s*\[[^\]]*["\x27](?:post|POST|patch|PATCH)["\x27]' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | rg --pcre2 '\bmethod\s*:|\bretry\??\s*:\s*\{'
g '5b axios-retry clients: POST is retried on a network error'
rg -n --no-heading --pcre2 '\baxiosRetry\(' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
g '5c go-retryablehttp files that POST'
rg -l0 --pcre2 '\bretryablehttp\b' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | xargs -0 -r rg -H -n --no-heading --pcre2 '\.Post(?:Form)?\(|\bMethodPost\b|"POST"'
g '5d .NET standard handler with no opt-out for unsafe methods'
rg -l0 --pcre2 '\bAddStandardResilienceHandler\(' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | xargs -0 -r rg --files-without-match --pcre2 '\bDisableForUnsafeHttpMethods\(|\bDisableFor\('
g '5e a key made fresh where it should be stable'
rg -l0 -i --pcre2 'idempot\w*|client[-_]?token|dedupe?[-_]?key' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | xargs -0 -r rg -H -n --no-heading -i --pcre2 '(?:idempot\w*|\w*key|client_?token|reference|dedupe\w*)["\x27]?\s*[:=,]\s*(?:await\s+)?(?:crypto\.)?(?:randomUUID|uuid(?:v4|\.v4|\.uuid4|\.New(?:String)?)?|v4|nanoid|ulid|uuid4|Guid\.NewGuid|UUID\.randomUUID)\(' | "${NC[@]}"
g '5f urllib3 retries every method'
rg -n --no-heading --pcre2 '\ballowed_methods\s*=\s*(?:None|False|[^\n)]*["\x27]POST)|\bmethod_whitelist\s*=\s*False' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
# 6a retry sites in files that also open or flush a unit of work (read: is the transaction or session created INSIDE the retried block?); 6b consumer files making two or more awaited external calls (read for a per-step checkpoint); 6c an attempt counter incremented in two places; 6d a stream body under retry
g '6a retry sites in files that open or flush a unit of work'
rg -l0 --pcre2 "$RLIB|$ROPT" "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | xargs -0 -r rg -H -c --pcre2 '\bem\.(?:flush|persistAndFlush|transactional|begin)\b|\.transaction\(|\bsession\.(?:commit|flush)\(|\bSaveChanges(?:Async)?\(|@Transactional\b|\btransaction\.atomic\b'
g '6b consumer files with two or more awaited outside calls'
rg -l0 --pcre2 "$CONS" "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | xargs -0 -r rg -H -c --pcre2 '\bawait\s+this\.\w*(?:[cC]lient|[gG]ateway|[aA]dapter|[mM]ailer|[sS]ender|[nN]otifier|[pP]sp|[pP]rovider|[cC]arrier)\w*\.\w+\(' | awk -F: '$2 >= 2'
g '6c an attempt counter raised in two places'
rg -H -c --pcre2 '\b\w*[aA]ttempts?\w*\s*(?:\+\+|\+=\s*1\b)' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | awk -F: '$2 >= 2'
g '6d a stream body under retry'
rg -l0 --pcre2 "$RLIB|$ROPT" "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | xargs -0 -r rg -H -n --no-heading --pcre2 '\bbody\s*:\s*(?:fs\.)?createReadStream\(|\bbody\s*:\s*\w*[sS]tream\b|\bReadable\.from\(' | "${NC[@]}"
# 7a gRPC servers (Node, Python) with no deadline read (RY11); 7b a user-facing command enqueued with no expiry (read the consumer: does it check one?); `code` and `confirm` are whole tokens (not geocode, confirm-order); 7c a deadline built from Promise.race with nothing aborted (precedent 36); 7d deadline helpers (do they thread a signal into the outbound calls?)
g '7a gRPC servers that never read the caller'\''s deadline'
rg -l0 --pcre2 '\bServer(?:Unary|Writable|Readable|Duplex)(?:Call|Stream)\b|\bsendUnaryData\b|@GrpcMethod\(|\bgrpc\.ServicerContext\b|\w+Servicer\)' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | xargs -0 -r rg --files-without-match --pcre2 '\bgetDeadline\(|\bdeadline\b|\btime_remaining\(|\bpropagate_flags\b'
g '7b a command that spoils with time, enqueued with no expiry'
rg -n --no-heading -i --pcre2 '\.(?:add|send|enqueue\w*|publish|delay|apply_async|perform_async)\(\s*["\x27`][\w:.-]*(?:otp|verif\w*|reserv\w*|hold|quote|login|(?<=[-_.:"\x27`])code\b|(?-i:(?<=[a-z])Code\b)|(?:\b|(?-i:(?<=[a-z])(?=C)))confirm(?:ation)?[-_.:]?(?:code|email)|checkout|price)[\w:.-]*["\x27`](?![^\n]*(?:expiresAt|expires_at|deadline|validUntil|\bttl\b|\bexpir\w*))' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
g '7c Promise.race deadline that stops nothing'
rg -l0 --pcre2 '\bPromise\.race\(' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | xargs -0 -r rg --files-without-match --pcre2 '\bAbortController\b|\.abort\(|\bsignal\b|\bAbortSignal\b'
g '7d deadline helpers: do they pass a signal on?'
rg -n --no-heading --pcre2 '\b(?:with(?:Deadline|Timeout)\w*|runWithDeadline|deadlineFor|currentDeadline\w*)\s*(?:=|\()|\bAbortSignal\.any\(|\bcontext\.With(?:Timeout|Deadline)\(' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
# 8 the outer budgets the inner attempts must fit (job deadline, lock, request deadline, workflow/activity timeouts, Celery limits, .NET total vs attempt); the worksheet pairs each with 0b's per-attempt timeout × attempts
g '8 outer budgets: attempts x timeout + waits must fit inside'
rg -n --no-heading --pcre2 '\b(?:JOB_TIMEOUT\w*|jobTimeout\w*|REQUEST_(?:DEADLINE|TIMEOUT)\w*|requestTimeout|lockDuration|startToCloseTimeout|scheduleToCloseTimeout|workflowExecutionTimeout|workflowRunTimeout|soft_time_limit|time_limit|visibility_timeout|TotalRequestTimeout|AttemptTimeout|TimeoutSeconds)\b\s*[:=(]' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
}
scan > "$O/hits" 2> "$O/err"
awk -v cap="${CAP:-40}" -v full="$O/hits" '
  function done() { if (h != "" && !n) none = none "\n  " h; if (n > cap) print "   ... " n - cap " more in " full }
  /^## / { done(); h = substr($0, 4); n = 0; next }
  h != "" { if (++n == 1) print "## " h; if (n <= cap) print }
  END { done(); print "searched, no hit:" (none == "" ? " none" : none) }' "$O/hits"
awk '/^## / { h = substr($0, 4); next } NF { if (!(h in s)) print "NOT-RUN: " h ": " $0; s[h] = 1; bad = 1 } END { exit bad }' "$O/err"
