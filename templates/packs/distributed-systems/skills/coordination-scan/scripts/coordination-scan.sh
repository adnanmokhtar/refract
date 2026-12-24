#!/usr/bin/env bash
# coordination-scan.sh: locks, leases, leaders, clocks and schedules
# Usage: bash coordination-scan.sh [root ...]   from the repository root; default root "."
# Prints hits under one heading per class, then the classes with no hit. A hit is a candidate, not a finding.
# CAP=<n> lines printed per heading (default 40). Exit: 0 ran, 1 a search failed (named), 3 nothing ran.
if [ $# -gt 0 ]; then ROOTS=("$@"); else ROOTS=(.); fi
for r in "${ROOTS[@]}"; do [ -e "$r" ] || { echo "NOT-RUN: no such root: $r"; exit 3; }; done
command -v rg >/dev/null 2>&1 || { echo 'NOT-RUN: ripgrep (rg) is absent. Nothing was searched; search by hand.'; exit 3; }
rg --pcre2-version >/dev/null 2>&1 || { echo 'NOT-RUN: this ripgrep has no PCRE2. Nothing was searched; search by hand.'; exit 3; }
O="$(mktemp -d "${TMPDIR:-/tmp}/coordination-scan.XXXXXX")"
g() { echo "## $1"; echo "## $1" >&2; }
scan() {
CODE=(-g '*.{ts,mts,cts,js,mjs,cjs}')
X=(-g '!**/node_modules/**' -g '!**/{dist,build,out,coverage,.next,.nuxt,.output,generated,__generated__}/**'
   -g '!**/{test,tests,__tests__,spec,specs,e2e,fixtures,__fixtures__,mocks,__mocks__,testdata}/**'
   -g '!**/*.{spec,test,e2e-spec,fuzz,stories}.*' -g '!**/*.d.ts' -g '!**/*.min.*'
   -g '!**/{migrations,migration,seeders,seeds}/**' -g '!**/{locales,locale,i18n,translations}/**' -g '!**/{docs,ai,.claude}/**')
CFG=(--hidden -g '*.{json,yml,yaml,conf,tf,tfvars,env,properties,toml,ini}' -g '**/Dockerfile*' -g '**/.env*'
     -g '!.git/**' -g '!**/node_modules/**' -g '!**/{package-lock,npm-shrinkwrap,composer}.json' -g '!**/pnpm-lock.yaml' -g '!**/yarn.lock'
     -g '!**/{test,tests,__tests__,e2e,fixtures,__fixtures__,testdata}/**' -g '!**/{docs,ai,.claude}/**')
NC=(rg -v --pcre2 '^[^:]+:\d+:\s*(?://|/\*|\*(?:\s|/|$)|#)')
ACQ='\.set\([^\n]*(?:["\x27]NX["\x27]|\bNX\s*:\s*true)|\.setnx\(|\bnew\s+Redlock\(|\.(?:acquire|using)\(\s*\[|\bpg_(?:try_)?advisory(?:_xact)?_lock(?:_shared)?\s*\('
# F1a lock, scheduler and time-id libraries with their declared ranges (gate 3); F1b Redis/Valkey/Postgres/pooler images and managed services (DELEX needs Redis ≥ 8.4, LO1; a managed server is UNREAD); F1c the other stacks' lock and scheduler libraries (load stacks.md); F1L the locked versions (pnpm, npm, yarn); the lockfile wins over the range
g 'F1a lock, scheduler and time-id libraries'
rg -n --no-heading --pcre2 '"(?:redlock|redlock-universal|@sesamecare-oss/redlock|ioredis|redis|@redis/client|@nestjs/schedule|cron|node-cron|node-schedule|croner|pg|@kubernetes/client-node|uuid|uuidv7|ulid)"\s*:\s*"[^"]+"' -g '**/package.json' -g '!**/node_modules/**' .
g 'F1L locked versions'
rg -n --no-heading -U --pcre2 '^[ \t]*["\x27]?/?(?:redlock|redlock-universal|@sesamecare-oss/redlock|ioredis|redis|@redis/client|@nestjs/schedule|cron|node-cron|node-schedule|croner|pg|@kubernetes/client-node|uuid|uuidv7|ulid)@\d[\w.-]*|"node_modules/(?:redlock|redlock-universal|@sesamecare-oss/redlock|ioredis|redis|@redis/client|@nestjs/schedule|cron|node-cron|node-schedule|croner|pg|@kubernetes/client-node|uuid|uuidv7|ulid)":\s*\{\s*\n\s*"version":\s*"[^"]+"|^"?(?:redlock|redlock-universal|@sesamecare-oss/redlock|ioredis|redis|@redis/client|@nestjs/schedule|cron|node-cron|node-schedule|croner|pg|@kubernetes/client-node|uuid|uuidv7|ulid)@[^\n]*:\s*\n\s+version:?\s+"?[\d.]+' -g '**/{pnpm-lock.yaml,package-lock.json,yarn.lock}' -g '!**/node_modules/**' .
g 'F1b Redis, Postgres and pooler images, managed services'
rg -n --no-heading --pcre2 '\bimage:\s*["\x27]?(?:[\w.-]+/)*(?:redis|valkey|postgres|pgbouncer|bitnami/pgbouncer)[:@\s"\x27]|^\s*FROM\s+(?:[\w.-]+/)*(?:redis|valkey|postgres)\b|\b[\w.-]+\.(?:cache\.amazonaws\.com|ondigitalocean\.com|redis\.cache\.windows\.net)\b|\bport:\s*2506[01]\b' "${CFG[@]}" . | "${NC[@]}"
g 'F1c lock and scheduler libraries of other stacks (then run coordination-stacks.sh)'
rg -n --no-heading --pcre2 '\b(?:redisson|shedlock[\w-]*|spring-integration-(?:redis|jdbc)|go-redsync/redsync|bsm/redislock|k8s\.io/client-go|go\.etcd\.io/etcd/client/v3|gocron|DistributedLock[\w.]*|RedLock\.net|Hangfire[\w.]*|Quartz|python-redis-lock|pottery|celery-redbeat|apscheduler)\b|^\s*["\x27]?redis\s*(?:[=<>~!\[]|$)' -g '**/{pom.xml,build.gradle,build.gradle.kts,go.mod,*.csproj,Directory.Packages.props,requirements*.txt,pyproject.toml,Pipfile}' -g '!**/{node_modules,vendor,.venv,venv}/**' .
# F2 the inventory (part A): F2a every lock acquisition; F2b the project's own atomic compare-and-delete or compare-and-extend (the fix §1 names)
g 'F2a every lock acquisition: the subject list'
rg -n --no-heading --pcre2 "$ACQ" "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
g 'F2b the project'\''s own atomic release or extend: the fix to name'
rg -n --no-heading --pcre2 '\bDELEX\b|\bIFEQ\b|redis\.call\(\s*["\x27](?:get|GET)["\x27]' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
# F3 deployment shape and the process time zone (gate 7): replicas, autoscalers, Jobs/CronJobs, TZ, a JVM zone, a mounted /etc/localtime
g 'F3 replicas, jobs and the process time zone'
rg -n --no-heading --pcre2 '^\s*replicas:\s*\d|\bkind:\s*(?:HorizontalPodAutoscaler|ScaledObject|ScaledJob|CronJob|Job)\b|\b(?:min|max)Replicas:\s*\d|^\s*ENV\s+TZ\b|^\s*-?\s*name:\s*["\x27]?TZ["\x27]?\s*$|\bTZ=|-Duser\.timezone|/etc/localtime' "${CFG[@]}" . | "${NC[@]}"
# 1a a DEL/UNLINK of a lock, leader, mutex or lease key; 1b the narrow variant: GET → compare in the app → DEL of the same key within 4 lines (precedent 21)
g '1a a delete of a lock key'
rg -n --no-heading --pcre2 '\.(?:del|unlink)\(\s*[^)\n]*(?:(?:\b|_)(?:lock|leader|mutex|lease)|Lock|Leader|Mutex|Lease|LOCK|LEADER|MUTEX|LEASE)' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
g '1b get, compare in the app, delete'
rg -n --no-heading -U --pcre2 '\.get\(\s*([\w$.]+)\s*\)[^\n]*\n(?:[^\n]*\n){0,3}?[^\n]*\.(?:del|unlink)\(\s*\1\s*\)' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | rg --pcre2 '\.(?:del|unlink)\('
# 2a SET … NX with no PX/EX/PXAT/EXAT/KEEPTTL anywhere on the line (line-level lookahead: the TTL often precedes NX); 2b SETNX (a TTL, if any, comes in a second round trip)
g '2a SET NX with no expiry'
rg -n --no-heading --pcre2 '^(?![^\n]*(?:["\x27](?:PX|EX|PXAT|EXAT|KEEPTTL|px|ex)["\x27]|\b(?:PX|EX|PXAT|EXAT|KEEPTTL)\s*:))[^\n]*\.set\([^\n]*(?:["\x27]NX["\x27]|\bNX\s*:\s*true)' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
g '2b SETNX: the expiry, if any, is a second call'
rg -n --no-heading --pcre2 '\.setnx\(|["\x27]SETNX["\x27]' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
# 3a an acquire whose result is dropped: SET … NX as a bare statement, pg_try_advisory_lock with no binding
g '3a an acquire whose result is dropped'
rg -n --no-heading --pcre2 '^\s*(?:await\s+)?(?:this\.)?[\w$.]+\.set\([^\n]*(?:["\x27]NX["\x27]|\bNX\s*:\s*true)[^\n]*\)\s*;?\s*$|^\s*(?:await\s+)?[\w$.]+(?:\x60|\(\s*["\x27\x60])\s*SELECT\s+pg_try_advisory(?:_xact)?_lock' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
# 4a a lease extend() whose result is dropped; 4b redlock using() whose routine never reads its AbortSignal; 4c lock/lease TTL constants (the arithmetic's first term); 4d fencing-token evidence (clears perf §18's half); 4e lock files with no renewal at all (fixed TTL: read the work's bound); 4f when renewal lives in the project's lock helper (a renewing file that exports a `with…Lock`/`…Lease` function, discovered by its definition), every caller file that never calls `.extend(`, with the call and its file's TTL constants
g '4a extend() whose result is dropped'
rg -n --no-heading --pcre2 '^\s*(?:await\s+)?(?:[\w$]+\.)*[\w$]*(?:[Ll]ock|[Ll]ease|[Ll]eader|[Mm]utex)[\w$]*\.extend\([^)\n]*\)\s*;?\s*$' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
g '4b redlock using() that never reads its signal'
rg -n --no-heading -U --pcre2 '\.using\(\s*\[[^\]]*\]\s*,\s*[\w$.]+\s*,\s*async\s*\(\s*(\w+)\s*\)\s*=>\s*\{(?:(?!\1\.)[^}])*\}' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | rg --pcre2 '\.using\('
g '4c lock and lease TTL constants (input)'
rg -n --no-heading --pcre2 '\b[A-Z_]*(?:LOCK|LEASE|LEADER)[A-Z_]*(?:TTL|_MS|SECONDS|TIMEOUT)\w*\s*=\s*[^;\n]+' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
g '4d fencing tokens (control)'
rg -n --no-heading --pcre2 '\bRFencedLock\b|\blockAndGetToken\b|\bfencing_?[Tt]oken\b|\bfenceToken\b|\bModRevision\b|\bIFEQ\b|\bDELEX\b' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
g '4e lock files with no renewal: read the work'\''s bound'
rg -l0 --pcre2 '\.set\([^\n]*(?:(?:\b|_)(?:lock|leader|mutex|lease)|Lock|Leader|Mutex|Lease|LOCK|LEADER|MUTEX|LEASE)[^\n]*["\x27]NX["\x27]|\bnew\s+Redlock\(' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | xargs -0 -r rg --files-without-match --pcre2 '\.extend\(|\bp?expire\(|\brenew\w*\(|\bheartbeat\w*\(|\bsignal\.aborted\b'
LH=$(rg -l0 --pcre2 "$ACQ" "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | xargs -0 -r rg -l0 --pcre2 '\.extend\(|\bp?expire\b|\brenew\w*\(' | xargs -0 -r rg -o --no-filename --no-line-number --pcre2 '^\s*export\s+(?:async\s+)?(?:const|function)\s+\K[a-z]\w*(?:Lock|Lease|Leader|Mutex)\w*\b' | sort -u | paste -sd'|' -)
g '4f callers of the project'\''s lock helper that never extend'
echo "4f lock helpers: ${LH:-none}"; [ -n "$LH" ] && rg -l0 --pcre2 "\b(?:$LH)\(" "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | xargs -0 -r rg --files-without-match --null --pcre2 '\.extend\(' | xargs -0 -r rg -n --no-heading -U --pcre2 "\b(?:$LH)\((?:[^(){};]|\([^()]*\))*|^[ \t]*(?:export\s+)?(?:(?:private|protected|static|readonly)\s+)*(?:const\s+)?[A-Z][A-Z0-9_]*TTL\w*\s*[:=]\s*[^;\n]+"
# 5a session-scoped advisory locks (xact-scoped ones are precedent 20); 5b a transaction-mode pooler in config
g '5a session advisory locks'
rg -n --no-heading --pcre2 '\bpg_(?:try_)?advisory_lock(?:_shared)?\s*\(' "${CODE[@]}" -g '*.sql' "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
g '5b a transaction-mode pooler'
rg -n --no-heading --pcre2 '\bpool_mode\s*=\s*transaction\b|[?&]pgbouncer=true\b|:6432\b|\bPOOL_MODE\s*[:=]\s*["\x27]?transaction' "${CFG[@]}" . | "${NC[@]}"
# 6a leader-key and leader-election files (input: does the holder re-check before each effect?)
g '6a leader files: does the holder check again before each effect?'
rg -l --pcre2 '\b[\w$]*(?:[Ll]eader|LEADER)[\w$]*(?:Key|KEY|Lock|LOCK|Lease|LEASE)\b|\bonStartedLeading\b|\bLeaderElect\w*|coordination\.k8s\.io' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}"
# 7a a wall-clock delta in a comparison (both directions, and now > start + limit); a subtraction that is only logged is not listed
g '7a a wall-clock delta in a comparison'
rg -n --no-heading --pcre2 'Date\.now\(\)\s*-\s*[\w$.]+(?:\([^()\n]*\))?\s*[<>]=?|[<>]=?\s*Date\.now\(\)\s*-\s*[\w$.]+|\bDate\.now\(\)\s*[<>]=?\s*[\w$.]+(?:\([^()\n]*\))?\s*\+\s*[\w$.]+' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
# 8a an expiry written from the app clock (`*.test-data.*` builders are fixtures); 8b an expiry compared on the database clock; 8c a time-ordered-id floor computed from a host clock
g '8a an expiry written from the app clock'
rg -n --no-heading --pcre2 '(?i)\b(?:expires?_?at|lease_?(?:until|expires?\w*)|valid_?until|locked_?until|lock_?expires?\w*|deadline_?at)\w*["\x27]?\s*[:=]\s*(?:new\s+Date\(\s*)?Date\.now\(\)' "${CODE[@]}" "${X[@]}" -g '!**/*.test-data.*' "${ROOTS[@]}" | "${NC[@]}"
g '8b an expiry compared on the database clock'
rg -n --no-heading --pcre2 '(?i)\b(?:expires?_at|lease\w*|locked_until|valid_until)\s*[<>]=?\s*(?:now\(\)|current_timestamp|clock_timestamp\(\))' "${CODE[@]}" -g '*.sql' "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
g '8c a time-ordered id floor from a host clock'
rg -n --no-heading --pcre2 '\b[\w$]*(?:[Uu]uid[Vv]?7|[Uu]lid|ULID|[Ss]nowflake|createFromTime)[\w$]*\(\s*[^)\n]*\b(?:Date\.now\(\)|[\w$]*[Nn]ow[\w$]*)\s*-' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
# 9a last-write-wins on timestamps, client USING TIMESTAMP; 9b ORDER BY created_at in event, projection and outbox code
g '9a newest wins on timestamps'
rg -n --no-heading --pcre2 '\b[\w$.]+\.(?:updatedAt|updated_at|modifiedAt|lastModified|lastSeenAt|timestamp|ts)\s*[<>]=?\s*[\w$.]+\.(?:updatedAt|updated_at|modifiedAt|lastModified|lastSeenAt|timestamp|ts)\b|\bUSING\s+TIMESTAMP\b' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
g '9b events ordered by created_at'
rg -n --no-heading -i --pcre2 '\border\s+by\s+["\w.]*created_?at\b|\borderBy\s*:\s*\{\s*created_?at\b' -g '*{event,Event,projection,Projection,projector,Projector,outbox,Outbox}*' "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
# 10a the wall clock as an id or a key
g '10a the wall clock as an id or key'
rg -n --no-heading --pcre2 '\b(?:id|Id|ID|key|Key|seq|jobId|messageId|eventId)\s*[:=]\s*(?:String\(\s*|\x60[^\x60\n]*\$\{\s*|\+\s*)?Date\.now\(\)' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
# 11a @Cron with no timeZone (gated on F3's TZ); 11b an explicit non-UTC zone on a schedule; 11c CronJob manifests with no timeZone (→ infrastructure k8s-wiring-scan §5); 11d local-time getters inside lock files (a dedupe or lock key built from the local date)
g '11a a schedule with no zone'
rg -n --no-heading -U --pcre2 '@Cron\((?:(?!\btimeZone\b)[^)])*\)' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | rg --pcre2 '@Cron\('
g '11b a schedule in a zone that is not UTC'
rg -n --no-heading -U --pcre2 '(?:@Cron\(|\bCronJob(?:\.from)?\(|\bcron\.schedule\(|\bscheduleJob\()[^)]*?\btimeZone\s*:\s*["\x27](?!(?:Etc/)?(?:UTC|GMT|Universal|Zulu)\b)[A-Za-z_]+/[\w/+-]+["\x27]' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | rg --pcre2 '\btimeZone\b'
g '11c CronJob manifests with no timeZone'
rg -l0 --pcre2 '^\s*kind:\s*CronJob\b' "${CFG[@]}" . | xargs -0 -r rg --files-without-match --pcre2 '^\s*timeZone:'
g '11d local-time getters in lock files'
rg -l0 --pcre2 "$ACQ" "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | xargs -0 -r rg -H -n --no-heading --pcre2 '\.(?:getDate|getHours|getDay|getMonth|getFullYear|toLocaleDateString|toDateString|toLocaleString)\(\)' | "${NC[@]}"
}
scan > "$O/hits" 2> "$O/err"
awk -v cap="${CAP:-40}" -v full="$O/hits" '
  function done() { if (h != "" && !n) none = none "\n  " h; if (n > cap) print "   ... " n - cap " more in " full }
  /^## / { done(); h = substr($0, 4); n = 0; next }
  h != "" { if (++n == 1) print "## " h; if (n <= cap) print }
  END { done(); print "searched, no hit:" (none == "" ? " none" : none) }' "$O/hits"
awk '/^## / { h = substr($0, 4); next } NF { if (!(h in s)) print "NOT-RUN: " h ": " $0; s[h] = 1; bad = 1 } END { exit bad }' "$O/err"
