#!/usr/bin/env bash
# test-lane.sh — one heavy test run per machine at a time; light runs stay parallel.
#
# WHY. Parallel agents each prove their change with the full suite, and a full suite spawns one
# worker per core. Eight of them at once — plus the dev servers each agent booted to exercise its
# change — exhausted 24 GB on a real machine and froze it. Nothing was wrong with any single run;
# the defect was that nothing made them take turns. Writing and editing parallelise well. Full
# suites do not: they compete for the same RAM, and a starved suite is slower than a queued one.
#
# A TYPE CHECK TAKES A TURN TOO, in a lane of its own. One takes a minute and gigabytes; nine at once,
# from sessions side by side, filled a 24 GB machine's swap and each took fourteen minutes. Queued
# behind the suites it would wait half an hour instead, so a type check, and any short check started
# with CLAUDE_TEST_LANE_SHORT=1, waits only on the checks before it.
#
# Three modes, one file:
#
#   (no args)  PreToolUse hook on Bash, payload on stdin. Blocks a full-suite, e2e or type-check command that
#              is not going through the lane, and says how to re-run it. Light runs pass
#              untouched: one named test file, a lint. Exit 2 = block, 0 = allow.
#
#   run <cmd>  Waits for a free slot in the machine-wide lane, runs <cmd>, releases the slot, and
#              exits with <cmd>'s status. Pass ONE quoted string when the command has `&&`, pipes
#              or env assignments; several words are exec'd as-is, keeping their quoting.
#              A green full-suite run records the exact tree it ran on (see `verified`).
#
#   verified <cmd>
#              Exit 0 iff <cmd> already ran green through the lane, from this directory, on
#              exactly the current working tree (HEAD + staged + unstaged + untracked). This is
#              what lets verify-gate.sh accept the agent's own run instead of repeating it.
#
#   record <cmd>
#              Runs <cmd> — through the lane when it is heavy, directly when it is one file — and
#              appends a run record (command, exit code, tree, output tail) to
#              .claude/evidence/test-runs.jsonl. That record is how a red run is EVIDENCE rather
#              than a claim: /fix-bug runs its new regression test this way before the fix (red)
#              and after it (green), and the verifier's verdict must cite the red record verbatim
#              (refract_records.py refuses a regression PASS whose red_run is not in the log).
#              `run` appends a record too, without the output tail.
#
# THE LANE is a directory of mkdir-locks (atomic on every filesystem) shared by every session of
# this user, sandboxed or not: hooks run outside the sandbox, Bash may run inside it, and both must
# see the same lock. A slot whose owner process is gone — killed, crashed, machine slept through
# a timeout — is reclaimed; a live owner is never robbed, however long it runs. Liveness is
# `kill -0`, because `ps` is refused inside the sandbox; the owner's start time is stored too, so
# where `ps` does work a recycled pid cannot hold a slot forever. First come, first in: a run never
# takes a place an older live waiter is waiting for.
#
# FAIL-OPEN, LOUDLY. If the lane directory cannot be written, `run` warns and runs unserialized.
# Refusing would stop every test in the project; running quietly would hide that the protection
# is off. The warning names the directory and the override.
#
# Env:
#   CLAUDE_TEST_LANE_DIR    lane directory (default /tmp/claude-<uid>/test-lane)
#   CLAUDE_TEST_LANE_SLOTS  concurrent heavy runs allowed (default 1; raise on a big machine)
#   CLAUDE_TEST_LANE_SHORT  1 = a check of about a minute: it takes a place among the short checks
#   CLAUDE_TEST_LANE_CHECKS short checks allowed at once, beside the heavy runs (default 2)
#   CLAUDE_TEST_LANE_OVERDUE  minutes after which a run in a short check's place no longer counts there (default 15)
#   CLAUDE_TEST_LANE_TYPES  type checks allowed at once (default 1), in a place of their own: one takes
#                           seconds, and behind the minutes of the other checks it waited for minutes
#   CLAUDE_TEST_LANE_WAIT   seconds `run` waits for a slot before giving up with exit 75
#                           (default 0 = wait as long as it takes)
#   CLAUDE_TEST_LANE_SINCE  epoch second this run first asked: a run of several parts sets it once and
#                           keeps its place in the queue from part to part (default: now)
#   CLAUDE_TEST_LANE_MIN_FREE  free-memory floor, in percent, below which `run` stops its command's
#                           whole process group and exits 76 (default 10; 0 turns the watchdog off)
#
# THE MEMORY WATCHDOG. Taking turns keeps parallel agents apart; it does not stop ONE run from
# eating the machine — a sharded e2e run took a 24 GB laptop down on its own. While `run`'s command
# is alive, the free-memory percentage is read every 2s (/proc/meminfo's MemAvailable on Linux,
# `memory_pressure -Q` on macOS) and the run is stopped below the floor, with a message naming what
# to lower. A machine where neither reading works runs unwatched, as before.
# Opt out per project: create .claude/.no-test-lane

set -uo pipefail
# Windows (Git Bash): a python3 that runs, and reads, writes and names paths as elsewhere.
[[ ! ${OSTYPE:-} =~ ^(msys|cygwin) ]] || PATH="$(cd "$(dirname "${BASH_SOURCE[0]}")/../scripts/windows" && pwd):$PATH"
# Windows: jq ends its lines with CRLF there, unless told not to.
[[ ! ${OSTYPE:-} =~ ^(msys|cygwin) ]] || ! type -P jq >/dev/null || if command jq -bn 1 >/dev/null 2>&1; then jq() { command jq -b "$@"; }; else jq() { command jq "$@" | tr -d '\r'; return "${PIPESTATUS[0]}"; }; fi # -b came in 1.7

LANE_DIR="${CLAUDE_TEST_LANE_DIR:-/tmp/claude-$(id -u)/test-lane}"
SLOTS="${CLAUDE_TEST_LANE_SLOTS:-1}"
WAIT="${CLAUDE_TEST_LANE_WAIT:-0}"
case "$SLOTS" in ''|*[!0-9]*|0) SLOTS=1 ;; esac
CHECKS="${CLAUDE_TEST_LANE_CHECKS:-2}"
case "$CHECKS" in ''|*[!0-9]*|0) CHECKS=2 ;; esac
TYPES="${CLAUDE_TEST_LANE_TYPES:-1}"
case "$TYPES" in ''|*[!0-9]*|0) TYPES=1 ;; esac
OVERDUE="${CLAUDE_TEST_LANE_OVERDUE:-15}"
case "$OVERDUE" in ''|*[!0-9]*) OVERDUE=15 ;; esac
POOL=slot
case "$WAIT"  in ''|*[!0-9]*) WAIT=0 ;; esac
EX_BUSY=75
EX_MEMORY=76
MIN_FREE="${CLAUDE_TEST_LANE_MIN_FREE:-10}"
case "$MIN_FREE" in ''|*[!0-9]*) MIN_FREE=10 ;; esac
CHILD=""
SELF="$(cd "$(dirname "$0")" && pwd)/$(basename "$0")"

# ── classify: prints `e2e`, `suite`, `types` (a type check), or nothing (light / not a test run) ──
# Split on shell operators, strip env assignments and launchers, then look at the runner and
# whether any argument names a FILE. A directory or a name filter still runs the whole suite's
# workers, so only a file-shaped argument makes a run light. Watch mode never exits, so it is
# never queued: a watcher holding the lane would block every other agent forever.
file_arg() {
  local a
  for a in "$@"; do
    a=${a//\"/}; a=${a//\'/}
    case "$a" in -*|*config*|'') continue ;; esac
    case "$a" in
      *::*|*.test.*|*.spec.*|*_test.*|*_spec.*|test_*.py|*/test_*.py) return 0 ;;
      *.js|*.jsx|*.ts|*.tsx|*.mjs|*.cjs|*.vue|*.svelte|*.py|*.rb|*.go|*.rs|*.php|*.ex|*.exs|*.java|*.kt|*.dart|*.swift|*.cs) return 0 ;;
    esac
  done
  return 1
}
# $1 is a glob on purpose (`*...`, `--filter*`), so it stays unquoted in the case pattern.
# shellcheck disable=SC2254
has_arg() { local want="$1" a; shift; for a in "$@"; do case "$a" in $want) return 0 ;; esac; done; return 1; }

classify_segment() {
  set -f
  # shellcheck disable=SC2086
  set -- $1
  set +f
  while [ $# -gt 0 ]; do
    case "$1" in
      -*) shift ;;
      *=*) shift ;;
      env|time|nice|command|exec|nohup|npx|bunx|dotenv|cross-env) shift ;;
      timeout) shift; [ $# -gt 0 ] && shift ;;
      pnpm|yarn) case "${2:-}" in exec|dlx) shift 2 ;; *) break ;; esac ;;
      uv|poetry|pipenv|hatch|pdm|bundle) case "${2:-}" in run|exec) shift 2 ;; *) break ;; esac ;;
      python|python3|py) if [ "${2:-}" = "-m" ]; then shift 2; else break; fi ;;
      *) break ;;
    esac
  done
  [ $# -gt 0 ] || return 0
  local runner="${1##*/}" script="" kind=""
  shift
  has_arg '--watch' "$@" && return 0
  has_arg '--watchAll' "$@" && return 0
  case "$runner" in
    npm|pnpm|yarn|bun)
      while [ $# -gt 0 ]; do
        case "$1" in
          --prefix|-C|--dir|--cwd|-w|--workspace|--filter|-F|workspace) shift; [ $# -gt 0 ] && shift ;;
          -*) shift ;;
          *) break ;;
        esac
      done
      case "${1:-}" in
        run|run-script) script="${2:-}"; shift; [ $# -gt 0 ] && shift ;;
        test|t|tst)     script="test"; shift ;;
        exec|dlx|x)     shift; classify_segment "$*"; return 0 ;;
        *)              script="${1:-}"; [ $# -gt 0 ] && shift ;;
      esac
      case "$script" in
        ''|*watch*) return 0 ;;
        *e2e*|*playwright*|*cypress*|*integration*) echo e2e; return 0 ;;
        typecheck|typecheck:*|type-check|type-check:*|check-types|check:types) echo types; return 0 ;;
        test|tests|t|tst|test:*|test-*|coverage) kind=suite ;;
        # `yarn jest`, `pnpm vitest run`: the "script" is a binary — classify that instead.
        *) classify_segment "$script $*"; return 0 ;;
      esac ;;
    tsc|vue-tsc) has_arg '-w' "$@" || has_arg '-v' "$@" || has_arg '--version' "$@" || echo types; return 0 ;;
    jest|vitest|mocha|ava|jasmine|tap|phpunit|pest|rspec|pytest|py.test) kind=suite ;;
    # Monorepo task runners: the target name says what runs, whatever project or filter follows.
    nx|turbo)
      has_arg '*e2e*' "$@" && { echo e2e; return 0; }
      if has_arg 'test' "$@" || has_arg '*:test' "$@" || has_arg '*#test' "$@" || has_arg '*=*test*' "$@" \
         || has_arg 'test:*' "$@" || has_arg '*,test*' "$@"; then echo suite
      elif has_arg 'typecheck' "$@" || has_arg '*:typecheck' "$@" || has_arg 'type-check' "$@" || has_arg 'check-types' "$@"; then echo types; fi
      return 0 ;;
    # `ng test` and `karma start` watch unless told otherwise; a watcher would hold the lane forever.
    ng)
      case "${1:-}" in
        e2e)  echo e2e ;;
        test) if has_arg '--watch=false' "$@" || has_arg '--no-watch' "$@"; then kind=suite; shift; else return 0; fi ;;
        *)    return 0 ;;
      esac
      [ "$kind" = suite ] || return 0 ;;
    karma)      has_arg '--single-run' "$@" && echo suite; return 0 ;;
    php)
      if [ "${1:-}" = artisan ] && [ "${2:-}" = test ]; then shift 2
      else case "${1:-}" in *phpunit|*pest) shift ;; *) return 0 ;; esac; fi
      has_arg '--filter*' "$@" && return 0
      kind=suite ;;
    python|python3|py)
      # Django: `manage.py test` runs everything; a dotted label (`orders.tests.test_refund`) narrows it.
      case "${1:-}" in *manage.py) [ "${2:-}" = test ] || return 0 ;; *) return 0 ;; esac
      shift 2
      has_arg '*.*' "$@" && return 0
      kind=suite ;;
    playwright) [ "${1:-}" = test ] && echo e2e; return 0 ;;
    cypress)    [ "${1:-}" = run ]  && echo e2e; return 0 ;;
    wdio|testcafe) echo e2e; return 0 ;;
    detox)      [ "${1:-}" = test ] && echo e2e; return 0 ;;
    go)
      [ "${1:-}" = test ] || return 0
      has_arg '*...' "$@" && echo suite
      return 0 ;;
    cargo)      case "${1:-}" in test|nextest) kind=suite; shift ;; *) return 0 ;; esac ;;
    # Mobile: anything that boots a device or simulator is e2e, whatever file it names.
    flutter)
      case "${1:-}" in
        drive) echo e2e; return 0 ;;
        test)  has_arg 'integration_test*' "$@" && { echo e2e; return 0; }; kind=suite; shift ;;
        *)     return 0 ;;
      esac ;;
    maestro)    [ "${1:-}" = test ] && echo e2e; return 0 ;;
    xcodebuild)
      if has_arg 'test' "$@" || has_arg 'test-without-building' "$@"; then
        has_arg '-only-testing*' "$@" || echo suite
      fi
      return 0 ;;
    fastlane)   if has_arg 'scan' "$@" || has_arg '*test*' "$@"; then echo suite; fi; return 0 ;;
    rails|mix|dart|swift|dotnet)
                [ "${1:-}" = test ] || return 0
                has_arg '--filter*' "$@" && return 0
                kind=suite; shift ;;
    gradle|gradlew)
                has_arg '--tests*' "$@" && return 0
                if has_arg '*connected*Test' "$@" || has_arg '*AndroidTest' "$@"; then echo e2e; return 0; fi
                if has_arg 'test' "$@" || has_arg '*:test' "$@" || has_arg 'check' "$@" || has_arg '*Test' "$@"; then echo suite; fi
                return 0 ;;
    mvn|mvnw)
                has_arg '-Dtest=*' "$@" && return 0
                has_arg '-DskipTests*' "$@" && return 0
                has_arg '-Dmaven.test.skip*' "$@" && return 0
                if has_arg 'test' "$@" || has_arg 'verify' "$@" || has_arg 'package' "$@" || has_arg 'install' "$@"; then echo suite; fi
                return 0 ;;
    *) return 0 ;;
  esac
  [ "$runner" = cargo ] && { [ $# -gt 0 ] && case "$1" in -*) ;; *) return 0 ;; esac; echo suite; return 0; }
  # These print something and run no test.
  has_arg '--version' "$@" && return 0
  has_arg '--showConfig' "$@" && return 0
  has_arg '--listTests' "$@" && return 0
  file_arg "$@" && return 0
  echo "$kind"
}

# `F=a.spec.ts; jest $F` names its file as plainly as `jest a.spec.ts`: a name set to plain text
# earlier in the same command is read as that text. One set by a command (`$(...)`) stays unread.
read_names() {
  awk '{
    line = ""; rest = $0
    while (match(rest, /\$([A-Za-z_][A-Za-z0-9_]*|\{=?[A-Za-z_][A-Za-z0-9_]*(\[@\])?\})/)) {
      word = substr(rest, RSTART, RLENGTH); name = word; gsub(/[${}=]|\[@\]/, "", name)
      line = line substr(rest, 1, RSTART - 1) ((name in text) ? text[name] : word)
      rest = substr(rest, RSTART + RLENGTH)
    }
    line = line rest; print line
    sub(/^[ \t]*(export[ \t]+)?/, "", line); sub(/[ \t]+$/, "", line)
    if (match(line, /^[A-Za-z_][A-Za-z0-9_]*=/)) {
      name = substr(line, 1, RLENGTH - 1); value = substr(line, RLENGTH + 1)
      plain = value ~ /^("[^"`]*"|\047[^\047]*\047|\([^()`]*\)|[^ \t"\047`()]*)$/ && value !~ /\$\(/
      gsub(/["\047()]/, "", value)
      if (plain) text[name] = value; else delete text[name]
    }
  }'
}

classify() {
  local seg out verdict="" cmd="$1"
  # A heredoc body is data (a README, a CI file, a commit message), not commands to run.
  case "$cmd" in *'<<'*) cmd=${cmd%%$'\n'*} ;; esac
  # What a search looks for is text too: `ps | grep -E "jest|vitest"` runs neither. A pattern holding
  # `$(` or a backtick runs a command, so it stays.
  cmd=$(printf '%s\n' "$cmd" | sed -E \
    "s/(^|[;|&( ])((e|f|u|z)?grep|rg|pgrep|pkill|awk|sed)(( +[^ ;|&'\"]+)*) +('[^']*'|\"[^\"\$\`]*\")/\1\2\4 PATTERN/g")
  while IFS= read -r seg; do
    [ -n "$seg" ] || continue
    out=$(classify_segment "$seg")
    case "$out" in
      e2e)   verdict=e2e ;;
      suite) [ "$verdict" = e2e ] || verdict=suite ;;
      types) [ -n "$verdict" ] || verdict=types ;;
    esac
  done <<EOF
$(printf '%s\n' "$cmd" | tr ';|&' '\n\n\n' | read_names)
EOF
  [ -n "$verdict" ] && echo "$verdict"
  return 0
}

# ── tree fingerprint + green stamps ──────────────────────────────────────────────────────────
# HEAD, every tracked change (staged or not), and every untracked-not-ignored file's content.
# Read-only: nothing is written to the index or the object store.
fingerprint() {
  git rev-parse --git-dir >/dev/null 2>&1 || return 1
  local untracked
  untracked=$(git ls-files -o --exclude-standard 2>/dev/null)
  {
    git rev-parse HEAD 2>/dev/null || echo no-head
    git diff HEAD --binary 2>/dev/null
    if [ -n "$untracked" ]; then
      printf '%s\n' "$untracked"
      printf '%s\n' "$untracked" | git hash-object --stdin-paths 2>/dev/null
    fi
  } | git hash-object --stdin
}

# `npm test`, `pnpm run test`, `yarn test --silent` are the same run; `bun test` (bun's own
# runner) is not `bun run test`, so it is left alone.
normalize() {
  printf '%s\n' "$1" | tr -s ' \t' '  ' | sed -E \
    -e 's/^ +//; s/ +$//' \
    -e 's/ (--silent|-s|--quiet|-q)( |$)/\2/g' \
    -e 's/^(npm|pnpm|yarn|bun) run test( |$)/pm-test\2/' \
    -e 's/^(npm|pnpm|yarn) test( |$)/pm-test\2/'
}

stamp_file() { git rev-parse --git-path claude-test-lane-green 2>/dev/null; }

# One JSON line per run in <toplevel>/.claude/evidence/test-runs.jsonl (git-ignored, like every
# evidence record). Written by this script, never by a model. No python3 → no record, said once.
record_run() {  # <cmd> <exit code> <output file or ""> <tree fingerprint>
  local top
  top=$(git rev-parse --show-toplevel 2>/dev/null) || return 0
  command -v python3 >/dev/null 2>&1 || { echo "test-lane: python3 missing — run not recorded in .claude/evidence/test-runs.jsonl" >&2; return 0; }
  MSYS2_ENV_CONV_EXCL=REC_CMD REC_TOP="$top" REC_CMD="$1" REC_RC="$2" REC_OUT="$3" REC_TREE="$4" REC_MODE="${REC_MODE:-run}" python3 - <<'PY' 2>/dev/null || true
import datetime, hashlib, json, os, subprocess
top = os.environ["REC_TOP"]; d = os.path.join(top, ".claude", "evidence"); os.makedirs(d, exist_ok=True)
gi = os.path.join(d, ".gitignore")
if not os.path.exists(gi):
    open(gi, "w").write("# gate-check.py evidence: local records, never committed (see gate-check.py § EVIDENCE)\n*\n")
out = open(os.environ["REC_OUT"], "rb").read().decode("utf-8", "replace") if os.environ.get("REC_OUT") else ""
head = subprocess.run(["git", "-C", top, "rev-parse", "HEAD"], capture_output=True, text=True).stdout.strip() or None
rec = {"schema": "refract/test-run/v1", "ts": datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"),
       "cmd": os.environ["REC_CMD"], "exit_code": int(os.environ["REC_RC"]), "tree": os.environ.get("REC_TREE") or None,
       "head": head, "cwd": os.getcwd(), "mode": os.environ["REC_MODE"],
       "waited_s": int(os.environ.get("REC_WAITED") or 0), "ran_s": int(os.environ.get("REC_RAN") or 0),
       "output_sha256": hashlib.sha256(out.encode()).hexdigest() if out else None,
       "output_tail": "\n".join(out.rstrip().split("\n")[-40:])[-4000:] if out else None}
with open(os.path.join(d, "test-runs.jsonl"), "a", encoding="utf-8") as fh:
    fh.write(json.dumps(rec) + "\n")
PY
}

# ── lane ────────────────────────────────────────────────────────────────────────────────────
proc_start() { ps -o lstart= -p "$1" 2>/dev/null | tr -s ' '; }
SLOT=""

# Is the owner gone? `kill -0` answers from inside the sandbox too, where `ps` is refused
# outright: a dead pid is "No such process", while a live one we may not signal is "Operation not
# permitted" — alive. Only the first is proof of death; any other failure keeps the slot. When
# `ps` can see the pid, a start time that differs from the recorded one means the pid was recycled.
owner_alive() {
  local pid="$1" started="$2" out now_start
  if ! out=$(LC_ALL=C kill -0 "$pid" 2>&1); then
    printf '%s' "$out" | grep -qi 'no such process' && return 1
  fi
  if [ -n "$started" ]; then
    now_start=$(proc_start "$pid")
    [ -n "$now_start" ] && [ "$now_start" != "$started" ] && return 1
  fi
  return 0
}

slot_is_stale() {
  local slot="$1" pid
  if [ ! -f "$slot/owner" ]; then
    # Created but not yet written. The window is microseconds; a minute means the owner died there.
    [ -n "$(find "$slot" -maxdepth 0 -mmin +1 2>/dev/null)" ]; return
  fi
  pid=$(sed -n 1p "$slot/owner")
  [ -n "$pid" ] || return 1
  ! owner_alive "$pid" "$(sed -n 2p "$slot/owner")"
}

describe_slot() {
  local slot="$1"
  [ -f "$slot/owner" ] || { echo "a run that is still starting"; return; }
  local since cwd cmd now
  since=$(sed -n 3p "$slot/owner"); cwd=$(sed -n 4p "$slot/owner"); cmd=$(sed -n '5,$p' "$slot/owner" | head -c 160)
  now=$(date +%s)
  echo "pid $(sed -n 1p "$slot/owner"), $(( (now - ${since:-$now}) / 60 )) min, in $cwd: $cmd"
}

# ── first come, first in ─────────────────────────────────────────────────────────────────────
# Waiters poll, so without an order the one that looks first gets the place, and a run that has waited
# a quarter of an hour loses it to one that came a second ago. Each waiter leaves
# `turn-<lane>-<when it asked>-<pid>`: the oldest live one goes first. A turn whose process is gone is
# removed by whoever reads it.
TURN=""
take_turn() { # <this process's start time>
  local since="${CLAUDE_TEST_LANE_SINCE:-}"
  case "$since" in ''|*[!0-9]*) since=$(date +%s) ;; esac
  TURN="$LANE_DIR/turn-$POOL-$(printf '%010d' "$((10#$since))")-$$"
  { echo $$; echo "$1"; } > "$LANE_DIR/.turn.$$" && mv "$LANE_DIR/.turn.$$" "$TURN"
}
leave_turn() { [ -z "$TURN" ] || rm -f "$TURN"; TURN=""; }
ahead() { # how many live waiters of this lane asked before this one
  local turn n=0
  for turn in "$LANE_DIR/turn-$POOL"-*; do
    [ "$turn" != "$TURN" ] || break
    [ -f "$turn" ] || continue
    if owner_alive "$(sed -n 1p "$turn" 2>/dev/null)" "$(sed -n 2p "$turn" 2>/dev/null)"; then n=$((n + 1)); else rm -f "$turn"; fi
  done
  echo "$n"
}

# The places of the short checks held past their time. One command that begins with a type check and ends
# with an hour's run took a short place for 85 minutes, and every card behind it waited: it still
# runs, and its place is given to the next check beside it.
overdue_slots() {
  local slot started now n=0
  [ "$POOL" != slot ] || { echo 0; return; }
  now=$(date +%s)
  for slot in "$LANE_DIR/$POOL"-*; do
    case "$slot" in *.stale.*) continue ;; esac
    started=$(sed -n 3p "$slot/owner" 2>/dev/null)
    case "$started" in ''|*[!0-9]*) continue ;; esac
    [ $((now - started)) -le $((OVERDUE * 60)) ] || n=$((n + 1))
  done
  echo "$n"
}

acquire() {
  local cmd="$1" i slot t0 announced=0 me last
  if [ "$(classify "$cmd")" = types ]; then
    POOL=types SLOTS="$TYPES"
  elif [ "${CLAUDE_TEST_LANE_SHORT:-0}" = 1 ]; then
    POOL=check SLOTS="$CHECKS"
  fi
  me=$(proc_start $$)
  mkdir -p "$LANE_DIR" 2>/dev/null
  if [ ! -d "$LANE_DIR" ] || [ ! -w "$LANE_DIR" ]; then
    echo "test-lane: WARNING — cannot write $LANE_DIR, so this heavy run is NOT serialized." >&2
    echo "test-lane: point CLAUDE_TEST_LANE_DIR at a directory every session can write." >&2
    return 1
  fi
  t0=$(date +%s)
  take_turn "$me"
  while :; do
    i=1 last=$((SLOTS + $(overdue_slots)))
    # Behind an older waiter no slot is tried at all, not even a free one: it is that waiter's.
    [ "$(ahead)" = 0 ] || i=$((last + 1))
    while [ "$i" -le "$last" ]; do
      slot="$LANE_DIR/$POOL-$i"
      if mkdir "$slot" 2>/dev/null; then
        # Written aside and renamed in: a waiter must never read a half-written owner, or it sees a
        # pid with no start time and reclaims a slot whose run is alive.
        { echo $$; echo "$me"; date +%s; pwd; printf '%s\n' "$cmd"; } > "$slot/.owner.$$" \
          && mv "$slot/.owner.$$" "$slot/owner"
        SLOT="$slot"
        leave_turn
        [ "$announced" = 1 ] && echo "test-lane: slot free after $(( $(date +%s) - t0 ))s — running." >&2
        return 0
      fi
      if slot_is_stale "$slot"; then
        mv "$slot" "$slot.stale.$$" 2>/dev/null && rm -f "$slot.stale.$$"/owner "$slot.stale.$$"/.owner.* && rmdir "$slot.stale.$$" 2>/dev/null
        continue
      fi
      i=$((i + 1))
    done
    if [ "$announced" = 0 ]; then
      echo "test-lane: waiting — the lane is held by $(describe_slot "$LANE_DIR/$POOL-1")" >&2
      announced=1
    fi
    if [ "$WAIT" -gt 0 ] && [ $(( $(date +%s) - t0 )) -ge "$WAIT" ]; then
      echo "test-lane: gave up after ${WAIT}s; the lane is still held by $(describe_slot "$LANE_DIR/$POOL-1")" >&2
      return "$EX_BUSY"
    fi
    sleep 1
  done
}

release() {
  leave_turn
  [ -n "$SLOT" ] || return 0
  rm -f "$SLOT/owner"; rmdir "$SLOT" 2>/dev/null
  SLOT=""
}

# Free memory as a whole percentage, or nothing when this machine gives no reading.
free_pct() {
  if [ -r /proc/meminfo ]; then
    awk '/^MemTotal:/{t=$2} /^MemAvailable:/{a=$2} END{if (t > 0 && a != "") printf "%d", a * 100 / t}' /proc/meminfo
  elif command -v memory_pressure >/dev/null 2>&1; then
    memory_pressure -Q 2>/dev/null | sed -n 's/.*free percentage: *\([0-9][0-9]*\)%.*/\1/p'
  fi
}

stop_child() { [ -n "$CHILD" ] && { kill -TERM -"$CHILD" 2>/dev/null || kill -TERM "$CHILD" 2>/dev/null; }; }

# Runs the command; under the watchdog, in its own process group so a stop takes every worker it spawned.
run_watched() {
  local pct
  if [ "$MIN_FREE" = 0 ] || [ -z "$(free_pct)" ]; then
    if [ $# -eq 1 ]; then bash -c "$1"; else "$@"; fi
    return $?
  fi
  set -m
  if [ $# -eq 1 ]; then bash -c "$1" & else "$@" & fi
  CHILD=$!
  set +m
  while kill -0 "$CHILD" 2>/dev/null; do
    pct=$(free_pct)
    if [ -n "$pct" ] && [ "$pct" -lt "$MIN_FREE" ]; then
      echo "test-lane: free memory fell to ${pct}% (floor ${MIN_FREE}%) — stopped the run before the machine froze." >&2
      echo "test-lane: lower the runner's workers (jest --maxWorkers=2, vitest --pool-options), or set CLAUDE_TEST_LANE_MIN_FREE=0 to turn the watchdog off." >&2
      stop_child; sleep 3; kill -KILL -"$CHILD" 2>/dev/null
      wait "$CHILD" 2>/dev/null; CHILD=""
      return "$EX_MEMORY"
    fi
    sleep 2
  done
  wait "$CHILD"; local rc=$?
  CHILD=""
  return "$rc"
}

run_lane() {
  [ $# -gt 0 ] || { echo "usage: test-lane.sh run '<command>'" >&2; exit 2; }
  local cmd="$*" rc fp_before="" fp_after="" fp_run="" sf
  trap release EXIT
  trap 'stop_child; exit 130' INT
  trap 'stop_child; exit 143' TERM HUP
  REC_WAITED=$(date +%s)
  acquire "$cmd"; rc=$?
  [ "$rc" = "$EX_BUSY" ] && exit "$EX_BUSY"
  REC_RAN=$(date +%s); REC_WAITED=$((REC_RAN - REC_WAITED))
  [ "$(classify "$cmd")" = suite ] && fp_before=$(fingerprint 2>/dev/null)
  fp_run=${fp_before:-$(fingerprint 2>/dev/null)}
  run_watched "$@"
  rc=$?
  release
  export REC_WAITED REC_RAN=$(($(date +%s) - REC_RAN))
  record_run "$cmd" "$rc" "" "$fp_run"
  if [ "$rc" = 0 ] && [ -n "$fp_before" ]; then
    fp_after=$(fingerprint 2>/dev/null)
    sf=$(stamp_file)
    # A tree that changed mid-run was not the tree that passed; record nothing.
    if [ "$fp_before" = "$fp_after" ] && [ -n "$sf" ]; then
      { [ -f "$sf" ] && tail -n 9 "$sf"; printf '%s\t%s\t%s\n' "$fp_after" "$(pwd -P)" "$(normalize "$cmd")"; } > "$sf.tmp.$$" \
        && mv "$sf.tmp.$$" "$sf"
    fi
  fi
  exit "$rc"
}

record_lane() {
  [ $# -gt 0 ] || { echo "usage: test-lane.sh record '<command>'" >&2; exit 2; }
  local cmd="$*" rc tmp fp heavy
  heavy=$(classify "$cmd")
  tmp=$(mktemp "${TMPDIR:-/tmp}/test-lane-record.XXXXXX") || exit 2
  trap 'release; rm -f "$tmp"' EXIT
  trap 'exit 130' INT
  trap 'exit 143' TERM HUP
  if [ -n "$heavy" ]; then
    acquire "$cmd"; rc=$?
    [ "$rc" = "$EX_BUSY" ] && exit "$EX_BUSY"
  fi
  fp=$(fingerprint 2>/dev/null)
  if [ $# -eq 1 ]; then bash -c "$1" 2>&1 | tee "$tmp"; rc=${PIPESTATUS[0]}
  else "$@" 2>&1 | tee "$tmp"; rc=${PIPESTATUS[0]}; fi
  release
  REC_MODE=record record_run "$cmd" "$rc" "$tmp" "$fp"
  echo "test-lane: recorded exit $rc for \`$cmd\` in .claude/evidence/test-runs.jsonl" >&2
  exit "$rc"
}

verified() {
  [ $# -gt 0 ] || exit 1
  local sf fp
  sf=$(stamp_file); [ -n "$sf" ] && [ -f "$sf" ] || exit 1
  fp=$(fingerprint 2>/dev/null) || exit 1
  grep -qxF "$(printf '%s\t%s\t%s' "$fp" "$(pwd -P)" "$(normalize "$*")")" "$sf"
}

# ── hook ────────────────────────────────────────────────────────────────────────────────────
hook() {
  [ -f ".claude/.no-test-lane" ] && exit 0
  local payload cmd kind what quoted
  payload=$(cat)
  if command -v jq >/dev/null 2>&1; then
    cmd=$(printf '%s' "$payload" | jq -r '.tool_input.command // empty' 2>/dev/null || true)
  else
    cmd=$(printf '%s' "$payload" | sed -nE 's/.*"command"[[:space:]]*:[[:space:]]*"(([^"\\]|\\.)*)".*/\1/p' | head -n1 | sed -E 's/\\(["\\/])/\1/g; s/\\[nrt]/ ; /g')
  fi
  [ -z "$cmd" ] && exit 0
  case "$cmd" in *test-lane.sh*) exit 0 ;; esac
  kind=$(classify "$cmd")
  [ -z "$kind" ] && exit 0
  case "$kind" in e2e) what="an e2e run" ;; types) what="a type check" ;; *) what="a full-suite run" ;; esac
  quoted=$(printf '%s' "$cmd" | sed "s/'/'\\\\''/g")
  {
    echo "Blocked by test-lane: this is $what, and these take turns — $SLOTS heavy run(s), $CHECKS short checks and $TYPES type check(s) per machine — so parallel agents cannot exhaust its memory."
    echo "Re-run it through the lane (it waits for a free slot, then runs; same output, same exit code):"
    echo "  \"$SELF\" run '$quoted'"
    echo "Use run_in_background if it may wait or run longer than two minutes."
    echo "Not gated, and still parallel: one named test file, a lint. Prefer those while iterating; run the full suite once, before handing over."
    echo "Stop any dev server you started just to verify this change once you have your result."
  } >&2
  exit 2
}

case "${1:-}" in
  run)      shift; run_lane "$@" ;;
  record)   shift; record_lane "$@" ;;
  verified) shift; verified "$@" ;;
  classify) shift; classify "$*" ;;
  "")       hook ;;
  *)        echo "usage: test-lane.sh [run '<command>' | record '<command>' | verified '<command>' | classify '<command>']" >&2; exit 2 ;;
esac
