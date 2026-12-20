#!/usr/bin/env bash
# Stop hook — the deterministic "done" gate.
# Closes the "looks done" gap: when this session left uncommitted source changes, run the
# project's gates and block the stop (exit 2) on a gate in `block` mode that FAILs, so the agent
# fixes the cause instead of declaring success.
#
# The gates live in .claude/scripts/gate-check.py (--local): G1 tests, G2 test integrity,
# G3 secrets, G7 lint / typecheck / standards, G15 provenance trailer — each mode (shadow |
# warn | block) set in .claude/gates.json, each result written to .claude/evidence/<sha>/.
# This file only decides WHETHER to run them and how the result reaches Claude Code:
#   exit 2  a block-mode gate FAILed — stderr carries the report, Claude reads it and continues
#   exit 0  allowed; a non-PASS verdict (UNVERIFIED, a warn-mode FAIL) still reaches the user as
#           a `systemMessage` — a project with no test runner is reported UNVERIFIED, never
#           passed in silence, which is what this hook did before gate-check.py existed.
# It blocks once per tree: on the stop that follows a block (Claude Code's `stop_hook_active`) with
# nothing changed since, gate-check.py lets the stop through and the verdict reaches the person as a
# message — an agent waiting on the person's yes cannot fix it, and blocking again only re-runs the
# same tests. It is advisory-strong, not a hard gate: CI (refract-gates) is that.
#
# EVERY CHECKOUT THE SESSION CHANGED. Claude Code runs this in the checkout the session was opened
# in, but card work edits a git worktree elsewhere on disk; gating only `$PWD` let a worktree with
# red tests stop clean. The edit hooks record each file this session edits in a worktree of this
# repository (`_edit-root.sh`, keyed on session_id). This hook gates the session's checkout exactly
# as before, then each recorded worktree — newest first — in which a file THIS session recorded is
# still uncommitted source; the gate looks at those files only, so another session's work in the
# same worktree, or a worktree this session only read, never starts a suite. Each runs in that
# checkout with that checkout's gates (the session's only for a gate script git does not track
# there; one the card's branch deleted is not borrowed back). One block anywhere blocks the stop;
# each report names its checkout.
#
# BOUNDED. Every gate command may run up to its own timeout, so several card worktrees could hold
# the stop for half an hour. The worktrees share one wall-clock budget, counted from the hook's
# start (CLAUDE_VERIFY_GATE_BUDGET, default 480s, under Claude Code's 600s hook timeout): each runs
# in its own process group with the time left as its timeout, and the whole group — test runners
# included — is killed at the deadline. A worktree killed or never started is reported NOT verified
# in the systemMessage, never passed in silence and never blocked on (a block would only re-run it).
#
# Not seen: a worktree changed ONLY through the Bash tool — no edit hook fires, so nothing is
# recorded (see `_edit-root.sh`). Without `_edit-root.sh` only the session's checkout is gated and
# the systemMessage says so.
#
# Opt out per project: create .claude/.no-verify-gate

set -uo pipefail

[ -f ".claude/.no-verify-gate" ] && exit 0
payload=""; [ -t 0 ] || payload=$(cat)
if printf '%s' "$payload" | grep -Eq '"stop_hook_active"[[:space:]]*:[[:space:]]*true'; then
  export REFRACT_STOP_HOOK_ACTIVE=1
fi
session_id=$(printf '%s' "$payload" | sed -n 's/.*"session_id"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' | head -n1)
SESSION_DIR=$(pwd -P)

HELPER=1
. "$(dirname "${BASH_SOURCE[0]}")/_edit-root.sh" 2>/dev/null || HELPER=0

# A gate file from this checkout, else the session's copy when git does not track it there (a
# worktree whose `.claude/` is not tracked has none of its own; one whose branch deleted it does not
# get it back).
own_or_session() {
  if [ -e "$1" ]; then printf '%s' "$1"
  elif [ "$HELPER" = 1 ] && refract_may_borrow "$SESSION_DIR" "$1"; then printf '%s' "$SESSION_DIR/$1"
  else return 1; fi
}

# Uncommitted source, or a file that decides whether tests run (CI config, coverage floors), among
# the given pathspecs — the whole tree with none. `-uall` lists untracked files one by one: without
# it a new file in a new directory shows as `?? src/`, which matches no extension, so a change made
# only of new files skipped the gate entirely.
changed_source() {
  git status --porcelain -uall -- ${1+"$@"} 2>/dev/null \
    | grep -E '\.(ts|tsx|js|jsx|mjs|cjs|py|go|rs|rb|java|kt|kts|scala|swift|php|cs|fs|vue|svelte|dart|ex|exs|c|cc|cpp|h|hpp|m|mm)$|\.github/workflows/|\.gitlab-ci\.yml$|(jest|vitest)\.config\.|codecov\.ya?ml$|\.coveragerc$' || true
}

# Gate ONE checkout: the current directory, limited to the given pathspecs when there are any.
# Prints what Claude Code reads on stdout and stderr and returns the hook status (0 allow, 2 block).
gate_one() {
[ -f ".claude/.no-verify-gate" ] && return 0
git rev-parse --git-dir >/dev/null 2>&1 || return 0

# Only gate when this session actually touched source — never run the suite for doc/no-op turns.
# A worktree passes the files this session recorded there; the session's checkout passes none.
changed=$(changed_source ${1+"$@"})
[ -z "$changed" ] && return 0

GATE=$(own_or_session ".claude/scripts/gate-check.py") || GATE=""
if [ -n "$GATE" ] && command -v python3 >/dev/null 2>&1; then
  python3 "$GATE" --local --hook-json
  status=$?
  if [ "$status" -eq 2 ]; then
    echo "Fix the cause (root cause — don't suppress a check, skip a test or lower a threshold) and try again." >&2
    echo "Modes: .claude/gates.json · evidence: .claude/evidence/ · to bypass this hook: create .claude/.no-verify-gate." >&2
  fi
  return "$status"
fi

# ── Fallback: gate-check.py not installed here (an older setup) or no python3 ──────────────────
# Tests only, through the heavy-test lane when it ships here (test-lane.sh): one full suite per
# machine at a time. The agent's own green run of this command on exactly this tree IS the
# verification. The wait is bounded because Claude Code cancels a hook at its 600s timeout.
TEST_CMD=""
if [ -f "package.json" ] && grep -q '"test"' package.json; then
  if command -v bun >/dev/null 2>&1 && [ -f "bun.lockb" ]; then TEST_CMD="bun run test"
  elif command -v pnpm >/dev/null 2>&1 && [ -f "pnpm-lock.yaml" ]; then TEST_CMD="pnpm test"
  elif command -v npm >/dev/null 2>&1; then TEST_CMD="npm test --silent"; fi
elif [ -f "pyproject.toml" ] || [ -f "pytest.ini" ] || [ -f "setup.cfg" ]; then
  command -v pytest >/dev/null 2>&1 && TEST_CMD="pytest -q"
elif [ -f "go.mod" ]; then
  command -v go >/dev/null 2>&1 && TEST_CMD="go test ./..."
elif [ -f "Cargo.toml" ]; then
  command -v cargo >/dev/null 2>&1 && TEST_CMD="cargo test --quiet"
fi
if [ -z "$TEST_CMD" ]; then
  printf '{"systemMessage":"Verification gate: tests UNVERIFIED - no test runner detected and .claude/scripts/gate-check.py is not installed (re-run apply-baseline-sync.sh to get it)."}\n'
  return 0
fi

LANE=$(own_or_session ".claude/hooks/test-lane.sh") || LANE=""
if [ -n "$LANE" ] && [ ! -f ".claude/.no-test-lane" ]; then
  bash "$LANE" verified "$TEST_CMD" && return 0
  out=$(CLAUDE_TEST_LANE_WAIT="${CLAUDE_VERIFY_GATE_WAIT:-240}" bash "$LANE" run "$TEST_CMD" 2>&1)
  status=$?
  if [ "$status" -eq 75 ]; then
    echo "Verification gate: tests NOT verified — the heavy-test lane stayed busy." >&2
    echo "$out" | grep '^test-lane:' | tail -1 >&2
    echo "Run the suite through the lane in the background (it waits its turn), then stop once it is green; the gate accepts that run instead of repeating it:" >&2
    echo "  (cd \"$PWD\" && \"$LANE\" run '$TEST_CMD')" >&2
    return 2
  fi
else
  out=$(eval "$TEST_CMD" 2>&1)
  status=$?
fi

if [ "$status" -ne 0 ]; then
  echo "Verification gate: tests are FAILING — do not stop with red tests." >&2
  echo "Command: $TEST_CMD" >&2
  echo "$out" | tail -30 >&2
  echo "Fix the failures (root cause, don't suppress) and try again. To bypass: create .claude/.no-verify-gate." >&2
  return 2
fi
return 0
}

# Run "$@" in its own process group and kill the whole group at the deadline. Returns the
# command's status; the watchdog leaves <flag> behind when it killed it.
run_bounded() {
  local secs=$1 flag=$2 pid wd st; shift 2
  set -m
  ( "$@" ) </dev/null &
  pid=$!
  set +m
  ( sleep "$secs" & sp=$!; trap 'kill "$sp" 2>/dev/null; exit 0' TERM; wait "$sp"
    : > "$flag"; kill -TERM -- "-$pid" 2>/dev/null ) >/dev/null 2>&1 &
  wd=$!
  wait "$pid"; st=$?
  kill "$wd" 2>/dev/null; wait "$wd" 2>/dev/null
  return "$st"
}

# One recorded worktree: gated in its own directory on this session's files there, every command
# capped at the time left. Its reports are prefixed with the checkout.
# shellcheck disable=SC2329  # invoked through run_bounded
gate_in() {  # checkout left pathspec...
  cd "$1" || return 0
  export REFRACT_GATE_TIMEOUT="$2"
  [ "${CLAUDE_VERIFY_GATE_WAIT:-240}" -gt "$2" ] && export CLAUDE_VERIFY_GATE_WAIT="$2"
  shift 2
  gate_one "$@"
}
gate_worktree() {  # checkout left pathspec...
  local checkout=$1 tmp
  tmp=$(mktemp -d "${TMPDIR:-/tmp}/verify-gate.XXXXXX") || { wt_status=0; wt_out=""; return 0; }
  wt_status=0
  run_bounded "$2" "$tmp/killed" gate_in "$@" >"$tmp/out" 2>"$tmp/err" || wt_status=$?
  if [ -e "$tmp/killed" ] && [ "$wt_status" -gt 128 ]; then
    wt_status=0; : > "$tmp/out"
    unverified="${unverified:+$unverified, }$checkout (stopped at the deadline)"
  else
    [ -s "$tmp/err" ] && awk -v c="$checkout" '{ print "[" c "] " $0 }' "$tmp/err" >&2
  fi
  wt_out=$(cat "$tmp/out")
  rm -rf "$tmp"
  if [ -n "$wt_out" ] && command -v jq >/dev/null 2>&1; then
    wt_out=$(printf '%s\n' "$wt_out" | jq -c --arg c "$checkout" \
            'if .systemMessage? then .systemMessage = "[" + $c + "] " + .systemMessage else . end' 2>/dev/null || printf '%s' "$wt_out")
  fi
}

final=0; messages=""; unverified=""
note() {  # status output
  if [ "$1" -eq 2 ]; then final=2; elif [ "$1" -ne 0 ] && [ "$final" -eq 0 ]; then final=$1; fi
  [ -n "$2" ] && messages="${messages:+$messages
}$2"
}

# The session's checkout keeps exactly the output it always had.
out=$(gate_one); note $? "$out"

if [ "$HELPER" = 0 ]; then
  note 0 '{"systemMessage":"Verification gate: .claude/hooks/_edit-root.sh is missing — only this checkout was gated; a git worktree this session edited was NOT. Re-run apply-baseline-sync.sh to restore it."}'
else
  budget=${CLAUDE_VERIFY_GATE_BUDGET:-480}
  edits=$(refract_session_edits "$session_id")
  while IFS= read -r checkout; do
    [ -n "$checkout" ] && [ "$checkout" != "$SESSION_DIR" ] || continue
    set --
    while IFS= read -r rel; do
      [ -n "$rel" ] && set -- "$@" ":(literal)$rel"
    done <<FILES
$(printf '%s\n' "$edits" | C="$checkout" awk -F '\t' '$1 == ENVIRON["C"] { sub(/^[^\t]*\t/, ""); print }')
FILES
    [ "$#" -gt 0 ] && [ -n "$(cd "$checkout" 2>/dev/null && changed_source "$@")" ] || continue
    left=$(( budget - SECONDS ))
    if [ "$left" -lt 1 ]; then
      unverified="${unverified:+$unverified, }$checkout (not started)"; continue
    fi
    gate_worktree "$checkout" "$left" "$@"
    note "$wt_status" "$wt_out"
  done <<CHECKOUTS
$(printf '%s\n' "$edits" | awk -F '\t' 'NF >= 2 && !seen[$1]++ { print $1 }')
CHECKOUTS
  if [ -n "$unverified" ]; then
    echo "Verification gate: NOT verified within the ${budget}s budget — $unverified." >&2
    m="Verification gate: NOT verified within the ${budget}s budget (CLAUDE_VERIFY_GATE_BUDGET) — $unverified. Run their tests before calling the work done."
    if command -v jq >/dev/null 2>&1; then note 0 "$(jq -cn --arg m "$m" '{systemMessage: $m}')"
    else note 0 "{\"systemMessage\":\"$(printf '%s' "$m" | sed 's/\\/\\\\/g; s/"/\\"/g')\"}"; fi
  fi
fi

# Claude Code reads a single JSON object on stdout: several systemMessages are joined into one.
if [ -n "$messages" ]; then
  if [ "$(printf '%s\n' "$messages" | grep -c .)" -gt 1 ] && command -v jq >/dev/null 2>&1; then
    printf '%s\n' "$messages" | jq -cs '{systemMessage: (map(.systemMessage? // empty) | join("\n"))}' 2>/dev/null \
      || printf '%s\n' "$messages" | head -1
  else
    printf '%s\n' "$messages"
  fi
fi
exit "$final"
