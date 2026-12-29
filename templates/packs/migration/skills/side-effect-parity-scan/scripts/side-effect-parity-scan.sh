#!/usr/bin/env bash
# side-effect-parity-scan.sh: candidates for effects, jobs and database-side logic V2 lost (classes 1 to 5). Read-only; prints groups of file:line, never a finding.
# Usage: side-effect-parity-scan.sh [v2-root] [v1-root] [migration-dir]     Leave v1-root out for solo mode (recorded V1 inventory).
# Env: PI=<pair-inventory.py> LIVE=1. The same names V2, V1 and MIG work as variables too.
# Exit: 0 ran, 2 bad root, 3 ripgrep missing or built without PCRE2. Bash 3.2. A BLOCKED or NOT-RUN line means nobody looked at that class.
# Windows (Git Bash): Python ends its lines with CRLF, and `python3` is often the shop's empty stub beside a real `python`.
[[ ! ${OSTYPE:-} =~ ^(msys|cygwin) ]] || python3() {
  local p; p=$(type -P python3) || p=""
  case "$p" in "" | */WindowsApps/*) p=python ;; esac
  PYTHONUTF8=1 "$p" "$@" | tr -d '\r'; return "${PIPESTATUS[0]}"
}
HERE="$(cd "$(dirname "$0")" && pwd)"
rg --pcre2-version >/dev/null 2>&1 || { echo "NOT-RUN: every group (ripgrep with PCRE2 is not installed). Search by hand with the page's class list."; exit 3; }
rg() { command rg --sort path "$@"; }   # stable order, so two runs compare
say() { printf '\n== %s\n' "$1"; }
PI="${PI:-$HERE/../../paired-inventory/scripts/pair-inventory.py}"; V2="${1:-${V2:-.}}"; V1="${2:-${V1:-}}"; MIG="${3:-${MIG:-$V2/ai/migration}}"
abs() { (cd "$(dirname "$1")" 2>/dev/null && printf '%s/%s\n' "$(pwd)" "$(basename "$1")") || printf '%s\n' "$1"; }
PI=$(abs "$PI"); MIG=$(abs "$MIG"); [ -n "$V1" ] && V1=$(abs "$V1"); cd "$V2" || exit 2   # grep from inside V2: rg globs also match the root path given
OUT="$(mktemp -d "${TMPDIR:-/tmp}/side-effect-parity.XXXXXX")"; export GIT_OPTIONAL_LOCKS=0; mkdir "$OUT/no-v1"; : > "$OUT/stamp"
ck() { [ "$2" -lt 2 ] || echo "$1 BLOCKED (rg exit $2): the class is blocked, never 0 hits"; }
if [ -n "$V1" ]; then SIDE=(--v1="$V1" ${LIVE:+--live-v1}); else SIDE=(--v1-inventory="$MIG/v1-inventory"); echo "solo: V1 greps search an empty dir (blocked, no V1 tree)"; fi
[ -f "$PI" ] || echo "NOT-RUN: every V1/V2 lane (no engine at $PI: pass PI=<path>); the classes that read lane rows are blocked"
python3 -I "$PI" "${SIDE[@]}" --v2=. --lanes=I-SIDE,I-SCHED,I-SCHEMA --pair-map="$MIG/pair-map.tsv" --ledger="$MIG/ledger.md" --out="$OUT/run" > "$OUT/candidates.tsv" 2> "$OUT/ledger.txt"; echo "pair-inventory exit $?: 0 ran clean · 1 candidates (not a failure) · 2/3/4 BLOCKED: read $OUT/ledger.txt (its last line prints the reason) before any row"
S1=$(ls -d "$OUT"/run/run.*/v1 2>/dev/null | head -1); V1ROOTS=("${S1:-${V1:-$OUT/no-v1}}"); V2ROOTS=(.)
case "/${V1ROOTS[0]}/" in */fixtures/*|*/test/*|*/tests/*|*/spec/*|*/e2e/*|*/docs/*|*/lang/*|*/vendor/*) echo "BLOCKED: the V1 root path holds an excluded segment, so every V1 grep reads 0 files: copy V1 out or use the snapshot";; esac
X=(-g '!**/{node_modules,vendor,dist,build,coverage,storage,bootstrap/cache}/**' -g '!**/{test,tests,spec,__tests__,__mocks__,fixtures,e2e}/**'
   -g '!**/*.{spec,test,e2e-spec,test-data,fixture,fixtures,d,stories}.*' -g '!**/{lang,locales,i18n,docs}/**' -g '!**/database/{seeders,factories}/**' -g '!**/*.{md,lock,map,snap}')
V1STACK=none; [ -f "${V1ROOTS[0]}/composer.json" ] && V1STACK=laravel; [ -d "${V1ROOTS[0]}/supabase/migrations" ] && V1STACK=supabase; echo "V1 stack: $V1STACK (V1 greps read its files: PHP for laravel, SQL + edge functions for supabase, else N/A: never 0 files silently)"
v1g() { local id="$1" php="$2" sb="$3"; shift 3; case "$V1STACK" in laravel) rg -n --pcre2 "$@" "$php" -g '*.php' "${X[@]}" "${V1ROOTS[@]}"; ck "$id" $?;; supabase) if [ "$sb" = - ]; then echo "$id N/A (V1 stack supabase: no grep for this shape; the lane rows carry it)"; else rg -n -i --pcre2 "$sb" -g '*.{sql,ts,toml}' -g '!**/{node_modules,tests,__tests__}/**' -g '!**/*.{test,spec}.ts' "${V1ROOTS[0]}/supabase"; ck "$id" $?; fi;; *) echo "$id N/A (V1 stack $V1STACK: this grep reads Laravel PHP or Supabase SQL; a Rails, Django or Spring V1 prints N/A)";; esac; }
awk -F'\t' '$1=="CANDIDATE" && ($4 !~ /^(col|table|unique):/ || $5=="on_delete")' "$OUT/candidates.tsv" | cut -f2-9
say '1. Effects with no call site in V1 (observers, model events, traits, listeners) and every emitter call on both sides: call shapes, not words.'
v1g SE1a '#\[ObservedBy\(|::observe\(|\$dispatchesEvents\b|static::(?:creat|updat|sav|delet|restor)(?:ed|ing)\(|^\s*use\s+[^;]*\b(?:LogsActivity|Searchable|Notifiable|Auditable|HasAuditTrail)\b|protected\s+\$listen\b' '\bcreate\s+(?:or\s+replace\s+)?(?:constraint\s+)?trigger\s+\w+'
v1g SE1b '\bMail::\w+\(|\bNotification::send\w*\(|->notify(?:Now)?\(|(?<![\w>:])event\(|\b\w+::dispatch(?:Sync|AfterResponse)?\(|(?<![\w>:])dispatch\(|\bactivity\(\)|\bHttp::(?:post|put|patch|delete)\(|->(?:searchable|unsearchable)\(\)' '\bnet\.http_(?:post|get|request)\s*\(|\bpg_notify\s*\(|\bpgmq\.send|\binsert\s+into\s+[\w."]*(?:notif|audit|activit|outbox|queue|histor)\w*|functions\.invoke\(|\.from\(\s*[\x27"]\w*(?:notif|audit|activit|outbox|queue)\w*[\x27"]\s*\)\s*\.(?:insert|upsert)\('
rg -n --pcre2 '\.(?:add|addBulk)\(\s*[\x27"`][\w:.-]+[\x27"`]|@OnEvent\(|\.emit(?:Async)?\(\s*[\x27"`]|\b\w*[Mm]ail\w*\.(?:send\w*|add)\(|\b\w*(?:[Aa]ctivity|[Aa]udit)\w*\.(?:log|record|write)\(|\b\w*[Ww]ebhook\w*\.(?:send|post|dispatch)\(|\basync\s+after(?:Create|Update|Delete|Upsert|Flush)\s*\(|@(?:AfterInsert|AfterUpdate|AfterRemove|AfterCreate|AfterDelete)\(' -g '*.{ts,js}' "${X[@]}" "${V2ROOTS[@]}"; ck SE1c $?
say '1e. The entities each V2 subscriber covers: the line a missing-verb finding cites (read its after* hooks against V1'\''s verbs).'
rg -n -U --pcre2 'getSubscribedEntities\([^)]*\)[^{\n]*\{\s*\Kreturn\s*\[[^\]\n]*\]' -g '*.{ts,js}' "${X[@]}" "${V2ROOTS[@]}"; ck SE1e $?
say '1d. Columns a V1 activity trait logs (`logOnly([...])`) and every V2 write to them: each write site must log as V1 did.'
LC=$(rg -o --no-filename --pcre2 'logOnly\(\[[^\]]*\]' -g '*.php' "${X[@]}" "${V1ROOTS[@]}" | grep -o "'[a-z_]*'" | tr -d "'" | sort -u | awk -F_ '{s=$1; for(i=2;i<=NF;i++) s=s toupper(substr($i,1,1)) substr($i,2); printf "%s%s|%s", (n++?"|":""), $0, s}'); echo "V1 activity-logged columns: ${LC:-none (SE1d N/A)}"
rg -n --pcre2 '\.(?:'"${LC:-__none__}"')\s*(?:[-+*/]?=)(?!=)' -g '*.{ts,js}' "${X[@]}" "${V2ROOTS[@]}"; ck SE1d $?
say '2a. Dual-run duplicates: a V1→V2 sync exists (first line), and these emitting subscribers never check for a replicated write.'
rg --files -g '**/{sync,cdc,replication,dual-write}/**' -g '!**/node_modules/**' "${V2ROOTS[@]}"; ck SE2a-sync $?
rg -l0 --pcre2 '\basync\s+after(?:Create|Update|Delete|Upsert)\s*\(|@OnEvent\(|@(?:AfterInsert|AfterUpdate)\(' -g '*.{ts,js}' "${X[@]}" "${V2ROOTS[@]}" | xargs -0 -r rg -l --pcre2 '\.(?:add|send\w*|emit|publish|log)\(' | tr '\n' '\0' | xargs -0 -r rg --files-without-match --pcre2 'replicat|isReplicatedWrite|v1-sync|getFilterParams|\bsource\s*===?'; ck SE2a ${PIPESTATUS[0]}
say '2b. Effects enqueued inside a transaction body; V1'\''s commit-deferred dispatches (afterCommit and friends) on the next line.'
rg -n -U --pcre2 '(?:\btransactional|\$transaction|\btx\.run|\.transaction)\(\s*async[^\n]*\n(?:(?!\s*\}\s*\)\s*;)[^\n]*\n){0,40}?[^\n]*?\K\b(?:this\.)?\w*(?:[Qq]ueue|[Mm]ail\w*|[Bb]us|[Ee]mitter|[Pp]roducer)\w*\.(?:add|send\w*|publish|emit)\(' -g '*.{ts,js}' "${X[@]}" "${V2ROOTS[@]}"; ck SE2b $?
v1g SE2c '(?:->afterCommit\(\))|\$afterCommit\s*=\s*true|\bShouldDispatchAfterCommit\b|\bShouldHandleEventsAfterCommit\b|DB::afterCommit\(|[\x27"]after_commit[\x27"]\s*=>\s*true' '\bdeferrable\s+initially\s+deferred\b|\bcreate\s+constraint\s+trigger\b'
say '3. Hidden consumers: views, grants to non-app logins, export headers and drop targets: both sides, migrations included.'
rg -n -i --pcre2 'create\s+(?:or\s+replace\s+)?(?:materialized\s+)?view\s+\w+|\bgrant\s+select\b|\bfputcsv\(\s*\$\w+\s*,\s*\[|Storage::disk\(\s*\x27(?:sftp|ftp|s3)\x27' -g '*.{php,sql}' "${X[@]}" "${V1ROOTS[@]}"; ck SE3a $?
rg -n -i --pcre2 'create\s+(?:or\s+replace\s+)?(?:materialized\s+)?view\s+\w+|\bgrant\s+select\b|[\x27"`]\w+(?:,\w+){2,}[\x27"`]|\b\w*sftp\w*\.(?:put|upload)\w*\(|\bputObject\(' -g '*.{ts,js,sql,py}' "${X[@]}" "${V2ROOTS[@]}"; ck SE3b $?
say '4. Jobs: every schedule and consumer on both sides (I-SCHED pairs them); for each V1-ONLY job, the V2 lines naming its target.'
v1g SE4a '\bSchedule::(?:command|job|call)\(|\$schedule->(?:command|job|call)\(|\bimplements\s+[^{]*\bShouldQueue\b' '\bcron\.(?:schedule|alter_job|unschedule)\s*\('
rg -n --pcre2 '@(?:Cron|Interval|Timeout)\(|\brepeat\s*:\s*\{|\bupsertJobScheduler\(|^\s*kind:\s*CronJob\b|^\s*schedule:\s*["\x27]|@Processor\(' -g '*.{ts,js,yaml,yml}' "${X[@]}" "${V2ROOTS[@]}"; ck SE4b $?
awk -F'\t' '$3=="V1-ONLY" && $4 ~ /^job:/{print $6}' "$OUT/candidates.tsv" | while read -r A; do T=$(printf '%s' "$A" | sed -E 's/.*target=([^;]*).*/\1/'); L=$(printf '%s' "$A" | sed -nE 's/.*target_live=([^;]*).*/\1/p'); case "$L" in no|ambiguous) printf '%s → dead in V1 (target_live=%s): its run errors every time: not a port gap; settle with cron.job_run_details\n' "$T" "$L"; continue;; esac; W=$(printf '%s' "$T" | sed -E 's/^[a-z]+://; s/([a-z])([A-Z])/\1 \2/g' | tr ' :_-' '\n\n\n\n' | awk 'length>4' | head -2 | paste -sd'|' -); [ -n "$W" ] || { printf '%s → target not named (read the job command on the V1 row)\n' "$T"; continue; }; H=$(rg -n -i --pcre2 "$W" -g '*.{ts,js,yaml,yml}' "${X[@]}" "${V2ROOTS[@]}" 2>/dev/null | grep -v -E '^[^:]+:[0-9]+:[[:space:]]*(//|\*|/\*|#)' | head -6 | tr '\n' ' '); printf '%s → %s\n' "$T" "${H:-no V2 code line names it (comments, tests and e2e specs excluded); read the paired-by-name I-SCHED rows}"; done
say '5. DB-side logic: triggers, procedures, generated columns, FK actions in V1; what V2 declares in entities, snapshots and migrations.'
rg -n -i --pcre2 'create\s+trigger\b|create\s+(?:procedure|function)\b|DB::unprepared\(|->(?:storedAs|virtualAs)\(|->(?:cascadeOnDelete|nullOnDelete|cascadeOnUpdate)\(\)|->onDelete\(\s*\x27(?:cascade|set null)\x27' -g '*.{php,sql}' "${X[@]}" "${V1ROOTS[@]}"; ck SE5a $?
rg -n -i --pcre2 '\b(?:deleteRule|updateRule|onDelete|onUpdate)\s*:\s*[\x27"]|"(?:deleteRule|updateRule)"\s*:\s*"|create\s+trigger\b|create\s+(?:or\s+replace\s+)?function\b|\bformula\s*:|\bgenerated\s+always\b' -g '*.{ts,js,sql,json}' -g '!**/package*.json' "${X[@]}" "${V2ROOTS[@]}"; ck SE5b $?
for R in "$V1" .; do [ -n "$R" ] && find "$R" -newer "$OUT/stamp" -type f -not -path '*/node_modules/*' | head -3; done; echo "write check done (empty = nothing written)"
echo "run folder: $OUT"
