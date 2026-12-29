#!/usr/bin/env bash
# The wiring map /compare-v1 reads before its detectors: runs the pair inventory once, then prints
# versions, global wiring, gated suites, ledger state and installed owners. Read-only: it writes one
# run folder under $TMPDIR. Run it from the V2 repo root.
# Settings by environment: V1 V2 INV (recorded V1 inventory) MIG (ai/migration) PIN LIVE=1 RUNS.
# A line saying NOT-RUN, UNREAD or blocked means nobody looked. rg exit 2 = that search failed.
# Windows (Git Bash): Python ends its lines with CRLF, and `python3` is often the shop's empty stub beside a real `python`.
[[ ! ${OSTYPE:-} =~ ^(msys|cygwin) ]] || python3() {
  local p; p=$(type -P python3) || p=""
  case "$p" in "" | */WindowsApps/*) p=python ;; esac
  PYTHONUTF8=1 "$p" "$@" | tr -d '\r'; return "${PIPESTATUS[0]}"
}
HERE="$(cd "$(dirname "$0")" && pwd)"
command -v rg >/dev/null 2>&1 || echo "rg NOT-RUN: not on PATH; F2 and F4 are blocked, never clean"
rg() { command rg --sort path "$@"; }
export GIT_OPTIONAL_LOCKS=0; RUN="$(mktemp -d "${TMPDIR:-/tmp}/compare-v1.XXXXXX")"; : > "$RUN/stamp"
abs() { (cd "$1" 2>/dev/null && pwd) || printf '%s\n' "$1"; }
MIG=$(abs "${MIG:-ai/migration}"); A="$MIG/_v2-anchors.md"; L() { sed "s/^/$1 /"; }
nc() { rg -v --pcre2 '^[^:]+:\d+:\s*(?://|/\*|\*(?:\s|/|$)|#(?!\[)|import\s|use\s+[\w\\]+\\)'; }   # drops comment-only, import and namespaced PHP `use` lines (a trait `use SoftDeletes;` stays)
fm() { awk -v k="$1" '/^---[[:space:]]*$/{n++; next} n==1 && index($0, k ":") == 1 {sub(/^[^:]*:[[:space:]]*/, ""); print; exit}' "$A" 2>/dev/null; }
V1="${V1:-$(fm v1_root)}"; V2=$(abs "${V2:-$(fm v2_root)}"); V2="${V2:-$(pwd)}"; INV="${INV:-$MIG/v1-inventory}"
PIN="${PIN:-$(awk '/v1_commit_pinned:/{print $2; exit}' "$MIG/ledger.md" 2>/dev/null)}"
PI="$HERE/pair-inventory.py"
if [ -n "$V1" ] && [ -d "$V1" ]; then V1=$(abs "$V1"); SIDE=(--v1="$V1"); MODE=paired
  if [ -n "$LIVE" ]; then SIDE+=(--live-v1); MODE=paired-live; elif [ -n "$PIN" ]; then SIDE+=(--pin="$PIN"); fi
elif [ -d "$INV" ]; then V1=""; SIDE=(--v1-inventory="$INV"); MODE=solo
else V1=""; SIDE=(); MODE=none; fi
echo "mode=$MODE  V1=${V1:-none}  V2=$V2  MIG=$MIG  pin=${PIN:-none}  run=$RUN"
echo '# F3 lanes: the engine once, its ledger (calibration, prefix sanity, freshness, write check) before any row'
if [ "$MODE" != none ] && [ -f "$PI" ]; then python3 -I "$PI" "${SIDE[@]}" --v2="$V2" --pair-map="$MIG/pair-map.tsv" --ledger="$MIG/ledger.md" --out="$RUN/pi" > "$RUN/candidates.tsv" 2> "$RUN/pi-ledger.txt"; echo "F3 pair-inventory exit $? (0 none · 1 candidates, not a failure · 2/3/4 BLOCKED: the ledger's last line prints the reason)"
  grep -E '^  I-[A-Z]+ |calibrat|prefix|route-join|blocked|stale|uncalibrated|collision|suggested pair-map|write check|rg: |^  exit ' "$RUN/pi-ledger.txt" | L F3
  cut -f2,3 "$RUN/candidates.tsv" | grep -v '^lane' | sort | uniq -c | sort -rn | L F3-diff
else echo "F3 paired-inventory NOT-RUN (mode $MODE, engine $( [ -f "$PI" ] && echo present || echo absent )): every lane-fed § is blocked, never checked"; fi
V1R=$(ls -d "$RUN"/pi/run.*/v1 2>/dev/null | head -1); V1R="${V1R:-$V1}"   # the snapshot in paired mode; the live tree with --live-v1
echo '# F1 versions (gate 3): lockfile lines only; none → UNREAD'
[ -n "$V1R" ] && [ -f "$V1R/composer.lock" ] && awk '/"name": "(laravel\/framework|laravel\/sanctum|spatie\/laravel-permission|spatie\/laravel-activitylog|nesbot\/carbon)"/{n=$2; getline; v=$2; gsub(/[",]/, "", n); gsub(/[",]/, "", v); print "F1 v1 " n " " v}' "$V1R/composer.lock"
[ -n "$V1R" ] && [ -f "$V1R/composer.json" ] && grep -m1 -E '"php"[[:space:]]*:' "$V1R/composer.json" | L "F1 v1 platform"
[ -n "$V1R" ] && [ ! -f "$V1R/composer.lock" ] && echo "F1 v1: no composer.lock — every V1 version-gated default is UNREAD"
[ "$MODE" = solo ] && echo "F1 v1: solo — V1 versions UNREAD (the record holds no lockfile)"
[ -f "$V2/pnpm-lock.yaml" ] && awk '/^      [^ ]/{k=$1; gsub(/[\047":]/, "", k); next} /^        version:/ && k ~ /^(@nestjs\/(core|platform-fastify|platform-express|schedule|bullmq)|fastify|express|@mikro-orm\/core|typeorm|@prisma\/client|zod|class-validator|bullmq|decimal\.js|big\.js|dayjs|i18next)$/ {v=$2; sub(/\(.*/, "", v); print "F1 v2 " k " " v; k=""}' "$V2/pnpm-lock.yaml" | sort -u
ls "$V2"/package-lock.json "$V2"/yarn.lock "$V2"/poetry.lock "$V2"/go.sum "$V2"/Gemfile.lock 2>/dev/null | L "F1 v2 other lockfile (read by hand):"
echo '# F2 wiring that moves verdicts: V1 global middleware, exception renderers, observers, scopes; V2 global guards, pipes, filters, prefix, ORM filters, subscribers'
if [ -n "$V1R" ]; then ( cd "$V1R" || exit 0
rg -n --no-heading --pcre2 -e '->withMiddleware\(|->withExceptions\(|->withSchedule\(|\bTrimStrings\b|\bConvertEmptyStringsToNull\b|->remove\(|::observe\(|#\[ObservedBy|addGlobalScope\(|#\[ScopedBy|\buse SoftDeletes\b|protected \$middleware(?:Groups|Aliases)?\b' -g '*.php' -g '!**/{vendor,storage,tests,database/seeders,database/factories,lang,resources/lang}/**' . | nc | L F2-v1; echo "F2-v1 rg exit ${PIPESTATUS[0]}" ); fi
( cd "$V2" || exit 0
rg -n --no-heading --pcre2 '\bAPP_(?:GUARD|PIPE|FILTER|INTERCEPTOR)\b|useGlobal(?:Guards|Pipes|Filters|Interceptors)\(|setGlobalPrefix\(|enableVersioning\(|@Public\(\)|@Filter\(\s*\{|implements\s+EventSubscriber\b|@OnEvent\(|@Cron\(|@Processor\(|new\s+(?:Fastify|Express)Adapter\(' -g '*.{ts,js}' -g '!**/{node_modules,dist,build,coverage,test,tests,__tests__,e2e}/**' -g '!**/*.{spec,test,e2e-spec,d}.ts' . | nc | L F2-v2; echo "F2-v2 rg exit ${PIPESTATUS[0]}" )
echo '# F4 V1-gated parity suites (PP-5): who gates on V1, and which CI job sets the variable — tests read on purpose'
( cd "$V2" || exit 0
rg -n --no-heading --pcre2 '\bV1_REPO_PATH\b|\bHAS_V1\b|\bdescribeV1\b|\.skipIf\([^)]*V1|\bskipif\([^)]*V1|\bmarkTestSkipped\([^)]*V1' -g '*.{ts,tsx,js,mjs,py,rb,php}' -g '!**/node_modules/**' . | L F4-gated; echo "F4-gated rg exit ${PIPESTATUS[0]}"
rg -n --no-heading --hidden --pcre2 '\bV1_REPO_PATH\b|\bHAS_V1\b' -g '.github/workflows/*.{yml,yaml}' -g '**/.gitlab-ci*.yml' -g '.circleci/*.{yml,yaml}' -g '**/{Makefile,Jenkinsfile}' -g '!**/node_modules/**' . | L F4-ci; echo "F4-ci rg exit ${PIPESTATUS[0]}   (read which job each line sits in: a variable set for another job does not run the parity suite)" )
[ -f .claude/skills/suite-execution-scan/SKILL.md ] && echo "F4 testing pack installed: PP-5 is graded by suite-execution-scan §2c (gated-suites.tsv)" || echo "F4 suite-execution-scan not copied: if the Skill tool lists it (detector-dispatch.md rule 1) the testing pack is installed; else PF §4 lists the gated suites itself; PP-5 row prints N/A (owner pack testing not installed)"
echo '# F5 ledger, pin, pair map, recorded inventory'
grep -cE '^[[:space:]]*-[[:space:]]*id:' "$MIG/ledger.md" 2>/dev/null | L "F5 ledger rows:"
awk -F'\t' 'NR > 1 && NF >= 3 {n++; if ($4 == "") r++} END {print "F5 pair-map rows: " n + 0 " · without a reason (ignored, printed): " r + 0}' "$MIG/pair-map.tsv" 2>/dev/null || echo "F5 pair-map: none"
for f in "$INV"/*.tsv; do [ -f "$f" ] && printf 'F5 record %s: %s\n' "$(basename "$f")" "$(head -2 "$f" | grep -oE 'sha=[0-9a-f]+|extractor=[^ ]+|rows=[0-9]+' | tr '\n' ' ')"; done
echo '# F6 harness: can a dynamic oracle run (V358 replay, V359 matrix, V363 property, V371 journal)?'
for t in docker php composer node pnpm; do command -v "$t" >/dev/null 2>&1 && echo "F6 on PATH: $t" || echo "F6 absent: $t"; done
[ -n "$V1R" ] && { [ -d "$V1R/vendor" ] && echo "F6 V1 snapshot has vendor/: the tool lane may run on the snapshot" || echo "F6 V1 not bootable here (no vendor/): V1-side oracles are Unconfirmed with the run written out"; }
[ -n "$RUNS" ] && [ -d "$RUNS" ] && ls "$RUNS" | L "F6 recorded run:" || echo "F6 recorded runs: none (--runs not given)"
echo '# F7 copied detectors, judges and owners (absent here is not "not installed": a Skill-tool listing counts, detector-dispatch.md rule 1)'
for p in .claude/skills/{paired-inventory,surface-parity-scan,semantics-parity-scan,side-effect-parity-scan,data-cutover-orchestrate,cutover-routing-scan,parity-proof-scan,wire-format-scan,transaction-scan,i18n-scan,suite-execution-scan,dual-write-scan} .claude/agents/{parity-auditor,verifier,api-security-reviewer,tenant-isolation-reviewer}.md; do
  [ -e "$p" ] && echo "F7 installed: $p" || echo "F7 absent: $p"; done
echo "F0 export PI=$PI V1=$V1 V2=$V2 MIG=$MIG LIVE=$LIVE RUN=$RUN   # every detector gets exactly these; the write proof reuses RUN"
