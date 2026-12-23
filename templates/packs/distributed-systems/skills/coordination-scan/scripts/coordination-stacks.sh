#!/usr/bin/env bash
# coordination-stacks.sh: locks and clocks in Python, JVM, Go and .NET code
# Usage: bash coordination-stacks.sh [root ...]   from the repository root; default root "."
# Prints hits under one heading per class, then the classes with no hit. A hit is a candidate, not a finding.
# CAP=<n> lines printed per heading (default 40). Exit: 0 ran, 1 a search failed (named), 3 nothing ran.
if [ $# -gt 0 ]; then ROOTS=("$@"); else ROOTS=(.); fi
for r in "${ROOTS[@]}"; do [ -e "$r" ] || { echo "NOT-RUN: no such root: $r"; exit 3; }; done
command -v rg >/dev/null 2>&1 || { echo 'NOT-RUN: ripgrep (rg) is absent. Nothing was searched; search by hand.'; exit 3; }
rg --pcre2-version >/dev/null 2>&1 || { echo 'NOT-RUN: this ripgrep has no PCRE2. Nothing was searched; search by hand.'; exit 3; }
O="$(mktemp -d "${TMPDIR:-/tmp}/coordination-stacks.XXXXXX")"
g() { echo "## $1"; echo "## $1" >&2; }
scan() {
X=(-g '!**/{node_modules,vendor,.venv,venv,site-packages,target,build,dist,out,bin,obj,generated}/**'
   -g '!**/{test,tests,__tests__,spec,specs,e2e,fixtures,testdata,mocks}/**'
   -g '!**/*{_test.go,Test.java,Tests.java,Test.kt,Tests.cs,Test.cs,_spec.rb}' -g '!**/test_*.py' -g '!**/*_test.py'
   -g '!**/{migrations,migration,db/migrate}/**' -g '!**/{docs,ai,.claude}/**')
NC=(rg -v --pcre2 '^[^:]+:\d+:\s*(?://|/\*|\*(?:\s|/|$)|#)')
PY=(-g '*.py'); JV=(-g '*.{java,kt}'); GO=(-g '*.go'); CS=(-g '*.cs')
# Python; F the lock and scheduler libraries; 1 a delete of a lock key; 2 SET nx=True with no px/ex, SETNX, redis-py lock() with no timeout= (LO3); 3 acquire(blocking=False) as a statement; 4 a dropped extend()/reacquire(), a release error swallowed (LO3); 7 time.time() deltas in a comparison; 8 an expiry from the app clock; 10 the clock as an id; 11 a non-UTC Celery or Django zone (the beat's fire zone)
g 'Python: lock and scheduler libraries'
rg -n --no-heading --pcre2 '^\s*(?:redis|python-redis-lock|redlock-py|pottery|celery|celery-redbeat|apscheduler|kubernetes)\b[^\n]*' -g '**/requirements*.txt' -g '**/pyproject.toml' -g '!**/{.venv,venv}/**' .
g 'Python §1 a delete of a lock key'
rg -n --no-heading --pcre2 '\.(?:delete|unlink)\(\s*[^)\n]*(?:(?:\b|_)(?:lock|leader|mutex|lease)|Lock|Leader|LOCK|LEADER)' "${PY[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
g 'Python §2 no expiry (redis-py lock() never expires by default)'
rg -n --no-heading --pcre2 '^(?![^\n]*\b(?:px|ex|pxat|exat|keepttl)\s*=)[^\n]*\.set\([^\n]*\bnx\s*=\s*True|\.setnx\(|^(?![^\n]*\btimeout\s*=)[^\n]*\.lock\(\s*(?:f?["\x27]|[\w.]+\s*[,)])' "${PY[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
g 'Python §3 an acquire whose result is dropped'
rg -n --no-heading --pcre2 '^\s*(?:await\s+)?[\w.]+\.acquire\([^)\n]*\bblocking(?:_timeout)?\s*=[^)\n]*\)\s*(?:#.*)?$' "${PY[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
g 'Python §4 extend() dropped, a release error swallowed'
rg -n --no-heading --pcre2 '^\s*(?:await\s+)?[\w.]*(?:lock|lease|leader|mutex|lk)\w*\.(?:extend|reacquire)\([^)\n]*\)\s*(?:#.*)?$|\braise_on_release_error\s*=\s*False\b|\bexcept\s+(?:redis\.exceptions\.)?LockNotOwnedError\b' "${PY[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
g 'Python §7 a wall-clock delta in a comparison'
rg -n --no-heading --pcre2 '\btime\.time\(\)\s*-\s*[\w.]+\s*[<>]=?|[<>]=?\s*time\.time\(\)\s*-\s*[\w.]+|\btime\.time\(\)\s*[<>]=?\s*[\w.]+\s*\+|\bdatetime\.(?:utc)?now\(\)\s*-\s*[\w.]+\s*[<>]=?' "${PY[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
g 'Python §8 an expiry from the app clock'
rg -n --no-heading --pcre2 '(?i)\b(?:expires?_?at|lease_?\w*|locked_?until|valid_?until)\s*=\s*(?:datetime\.)?(?:utc)?now\(|\b(?:expires?_?at|lease_?\w*|locked_?until)\s*=\s*time\.time\(\)' "${PY[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
g 'Python §10 the clock as an id'
rg -n --no-heading --pcre2 '\b\w*(?:id|key|seq)\s*=\s*(?:str\()?int\(time\.time\(\)|\b\w*(?:id|key)\s*=\s*str\(time\.time\(\)' "${PY[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
g 'Python §11 a beat or Django zone that is not UTC'
rg -n --no-heading --pcre2 '\b(?:CELERY_TIMEZONE|TIME_ZONE|timezone)\s*=\s*["\x27](?!(?:Etc/)?(?:UTC|GMT)\b)[A-Za-z_]+/|\benable_utc\s*=\s*False\b|\bCELERY_ENABLE_UTC\s*=\s*False\b' "${PY[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
# Java / Kotlin; 1 a delete of a lock key (RedisTemplate, Jedis); 2 two-argument setIfAbsent, Jedis setnx; 3 tryLock(…) as a statement; 4 Redisson lock(lease, unit) / tryLock(wait, lease, unit) (the watchdog is off, LO4), ShedLock lockAtMostFor (LO5), a swallowed IllegalMonitorStateException; 7 currentTimeMillis deltas in a comparison; 8 an expiry from Instant.now(); 11 a cron with no zone
g 'JVM §1 a delete of a lock key'
rg -n --no-heading --pcre2 '\.(?:delete|del|unlink)\(\s*[^)\n]*(?:(?:\b|_)(?:lock|leader|mutex|lease)|Lock|Leader|LOCK|LEADER)' "${JV[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
g 'JVM §2 setIfAbsent with no duration, setnx'
rg -n --no-heading --pcre2 '\.setIfAbsent\(\s*[^,()]+(?:\([^()]*\))?[^,()]*,\s*[^,()]+\)\s*;|\.setnx\(' "${JV[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
g 'JVM §3 tryLock as a statement'
rg -n --no-heading --pcre2 '^\s*[\w.]+\.tryLock\([^;\n]*\)\s*;' "${JV[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
g 'JVM §4 a fixed lease (the Redisson watchdog is off), lockAtMostFor: compare with the run'
rg -n --no-heading --pcre2 '\.lock\(\s*[^,()\n]+,\s*TimeUnit\.|\.tryLock\(\s*[^,()\n]+,\s*[^,()\n]+,\s*TimeUnit\.|\blockAtMostFor\s*=\s*"[^"]+"|\bcatch\s*\(\s*IllegalMonitorStateException\b' "${JV[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
g 'JVM §7 a wall-clock delta in a comparison'
rg -n --no-heading --pcre2 'System\.currentTimeMillis\(\)\s*-\s*[\w.]+\s*[<>]=?|[<>]=?\s*System\.currentTimeMillis\(\)\s*-\s*[\w.]+|System\.currentTimeMillis\(\)\s*[<>]=?\s*[\w.]+\s*\+' "${JV[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
g 'JVM §8 an expiry from the app clock'
rg -n --no-heading --pcre2 '(?i)\b(?:expires?_?at|lease\w*|locked_?until|valid_?until)\s*=\s*(?:Instant|LocalDateTime|ZonedDateTime|OffsetDateTime)\.now\(\)' "${JV[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
g 'JVM §11 a cron with no zone'
rg -n --no-heading --pcre2 '@Scheduled\(\s*cron\s*=(?![^)\n]*\bzone\s*=)' "${JV[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
# Go; 1 Del of a lock key; 2 SetNX with expiration 0; 3 in redsync files, Lock/Unlock/Extend whose error or bool is dropped (LO6; a sync.Mutex in the same file is read); 6 client-go callbacks and the three timings (LO8); 7 monotonic reading stripped (TM1); 8 an expiry from time.Now() that another process compares
g 'Go §1 a delete of a lock key'
rg -n --no-heading --pcre2 '\.(?:Del|Unlink)\(\s*ctx\s*,\s*[^)\n]*(?:(?:\b|_)(?:lock|leader|mutex|lease)|Lock|Leader|LOCK|LEADER)' "${GO[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
g 'Go §2 SetNX with no expiry'
rg -n --no-heading --pcre2 '\.SetNX\([^)\n]*,\s*0\s*\)' "${GO[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
g 'Go §3 redsync results dropped'
rg -l0 --pcre2 'go-redsync/redsync|\brs\.NewMutex\(|\bredsync\.New\(' "${GO[@]}" "${X[@]}" "${ROOTS[@]}" | xargs -0 -r rg -H -n --no-heading --pcre2 '^\s*(?:defer\s+)?\w+\.(?:Lock|LockContext|TryLock|Unlock|UnlockContext|Extend|ExtendContext)\([^)]*\)\s*(?://.*)?$'
g 'Go §6 leader election: the context ignored, the three timings'
rg -n --no-heading --pcre2 'OnStartedLeading:\s*func\(\s*_\s+context\.Context|OnStartedLeading:[^\n]*context\.(?:Background|TODO)\(\)|OnStoppedLeading:|\b(?:LeaseDuration|RenewDeadline|RetryPeriod)\s*:' "${GO[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
g 'Go §7 the monotonic reading stripped'
rg -n --no-heading --pcre2 '\.(?:Round|Truncate)\(\s*0\s*\)|\b\w+\s*:=\s*time\.Now\(\)\.(?:UTC|Local|In)\(' "${GO[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
g 'Go §8 an expiry from the app clock'
rg -n --no-heading --pcre2 '(?i)\b(?:expires?_?at|lease_?until|locked_?until|valid_?until)\w*\s*(?::=|=|:)\s*time\.Now\(\)' "${GO[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
# .NET; 3 TryAcquire* with no null check within 3 lines (LO7); 7 DateTime.UtcNow deltas in a comparison; 8 an expiry from DateTime.UtcNow
g '.NET §3 TryAcquire with no null check'
rg -n --no-heading -U --pcre2 '=\s*await\s+[\w.]+\.TryAcquire\w*\([^)\n]*\)\s*;(?!(?:[^\n]*\n){0,3}[^\n]*(?:\bis\s+(?:not\s+)?null\b|[!=]=\s*null\b))' "${CS[@]}" "${X[@]}" "${ROOTS[@]}" | rg --pcre2 'TryAcquire'
g '.NET §7 a wall-clock delta in a comparison'
rg -n --no-heading --pcre2 'DateTime(?:Offset)?\.(?:UtcNow|Now)\s*-\s*[\w.]+\)?(?:\.\w+)?\s*[<>]=?|[<>]=?\s*DateTime(?:Offset)?\.(?:UtcNow|Now)\s*-\s*[\w.]+' "${CS[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
g '.NET §8 an expiry from the app clock'
rg -n --no-heading --pcre2 '(?i)\b(?:expires?_?at|lease\w*|locked_?until|valid_?until)\s*=\s*DateTime(?:Offset)?\.(?:UtcNow|Now)' "${CS[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
# All stacks; 5 session-scoped advisory locks in code or SQL (the pooler check is SKILL.md's 5b)
g '§5 session advisory locks'
rg -n --no-heading --pcre2 '\bpg_(?:try_)?advisory_lock(?:_shared)?\s*\(' "${PY[@]}" "${JV[@]}" "${GO[@]}" "${CS[@]}" -g '*.{sql,rb,php}' "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
}
scan > "$O/hits" 2> "$O/err"
awk -v cap="${CAP:-40}" -v full="$O/hits" '
  function done() { if (h != "" && !n) none = none "\n  " h; if (n > cap) print "   ... " n - cap " more in " full }
  /^## / { done(); h = substr($0, 4); n = 0; next }
  h != "" { if (++n == 1) print "## " h; if (n <= cap) print }
  END { done(); print "searched, no hit:" (none == "" ? " none" : none) }' "$O/hits"
awk '/^## / { h = substr($0, 4); next } NF { if (!(h in s)) print "NOT-RUN: " h ": " $0; s[h] = 1; bad = 1 } END { exit bad }' "$O/err"
