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
# red tests stop clean. The edit hooks record each worktree of this repository they resolve an
# edit into (`_edit-root.sh`, keyed on session_id); this hook gates the session's checkout and
# then each recorded one, in that checkout, with that checkout's gates (the session's when the
# worktree ships none). One block anywhere blocks the stop; each report names its checkout.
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

# A gate file from this checkout, else from the session's (a worktree whose `.claude/` is not
# tracked has none of its own).
own_or_session() {
  if [ -e "$1" ]; then printf '%s' "$1"
  elif [ -e "$SESSION_DIR/$1" ]; then printf '%s' "$SESSION_DIR/$1"
  else return 1; fi
}

# Gate ONE checkout: the current directory. Prints what Claude Code reads on stdout and stderr and
# returns the hook status (0 allow, 2 block).
gate_one() {
[ -f ".claude/.no-verify-gate" ] && return 0
git rev-parse --git-dir >/dev/null 2>&1 || return 0

# Only gate when this session actually touched source, or the files that decide whether tests run
# (CI config, coverage floors) — never run the suite for doc/no-op turns. `-uall` lists untracked
# files one by one: without it a new file in a new directory shows as `?? src/`, which matches no
# extension, so a change made only of new files skipped the gate entirely.
changed=$(git status --porcelain -uall 2>/dev/null \
  | grep -E '\.(ts|tsx|js|jsx|mjs|cjs|py|go|rs|rb|java|kt|kts|scala|swift|php|cs|fs|vue|svelte|dart|ex|exs|c|cc|cpp|h|hpp|m|mm)$|\.github/workflows/|\.gitlab-ci\.yml$|(jest|vitest)\.config\.|codecov\.ya?ml$|\.coveragerc$' || true)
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

# The session's checkout keeps exactly the output it always had. Each recorded worktree is gated in
# its own directory; its reports are prefixed with the checkout, and a systemMessage from more than
# one checkout is joined into one JSON object (Claude Code reads a single object on stdout).
. "$(dirname "${BASH_SOURCE[0]}")/_edit-root.sh" 2>/dev/null || refract_session_checkouts() { pwd -P; }
final=0; messages=""
while IFS= read -r checkout; do
  [ -n "$checkout" ] || continue
  if [ "$checkout" = "$SESSION_DIR" ]; then
    out=$(gate_one); status=$?
  else
    errf=$(mktemp "${TMPDIR:-/tmp}/verify-gate.XXXXXX") || errf=/dev/null
    out=$( cd "$checkout" 2>/dev/null && gate_one 2>"$errf" ); status=$?
    [ -s "$errf" ] && awk -v c="$checkout" '{ print "[" c "] " $0 }' "$errf" >&2
    [ "$errf" = /dev/null ] || rm -f "$errf"
    if [ -n "$out" ] && command -v jq >/dev/null 2>&1; then
      out=$(printf '%s\n' "$out" | jq -c --arg c "$checkout" \
              'if .systemMessage? then .systemMessage = "[" + $c + "] " + .systemMessage else . end' 2>/dev/null || printf '%s' "$out")
    fi
  fi
  if [ "$status" -eq 2 ]; then final=2; elif [ "$status" -ne 0 ] && [ "$final" -eq 0 ]; then final=$status; fi
  [ -n "$out" ] && messages="${messages:+$messages
}$out"
done <<CHECKOUTS
$(refract_session_checkouts "$session_id")
CHECKOUTS

if [ -n "$messages" ]; then
  if [ "$(printf '%s\n' "$messages" | grep -c .)" -gt 1 ] && command -v jq >/dev/null 2>&1; then
    printf '%s\n' "$messages" | jq -cs '{systemMessage: (map(.systemMessage? // empty) | join("\n"))}' 2>/dev/null \
      || printf '%s\n' "$messages" | head -1
  else
    printf '%s\n' "$messages"
  fi
fi
exit "$final"
