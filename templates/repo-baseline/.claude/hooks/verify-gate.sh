#!/usr/bin/env bash
# Stop hook — the deterministic "done" gate.
# Closes the "looks done" gap: when this session left uncommitted source changes, or committed
# source no gate run verified (§ COMMITTED WORK), run the project's gates and block the stop (exit 2) on a gate in `block` mode that FAILs, so the agent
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
# It blocks once: the stop that follows a block (Claude Code's `stop_hook_active` true) exits 0 at
# once, gating nothing — an agent waiting on the person's yes cannot fix it, and blocking again only
# re-runs the same tests and can hold the session in a loop. It is advisory-strong, not a hard gate:
# CI (refract-gates) is that.
#
# EVERY CHECKOUT THE SESSION CHANGED. Claude Code runs this in the checkout the session was opened
# in, but card work edits a git worktree elsewhere on disk; gating only `$PWD` let a worktree with
# red tests stop clean. The edit hooks record each file this session edits in a worktree of this
# repository (`record-edit.sh`, PostToolUse, through `_edit-root.sh`, keyed on session_id; recorded
# after the edit, so a refused edit is not). This hook gates the session's checkout as before, then each recorded worktree — newest
# first — in which a file THIS session recorded is still uncommitted source. Those files only
# DECIDE whether a worktree is gated: another session's work, or a worktree this session only read,
# never starts a suite. The run itself judges the whole worktree, as the session's checkout is
# judged, so another session's red test there still blocks once this session's file is dirty. Each
# runs in that checkout with that checkout's gates (the session's only for a gate script git does
# not track there; one the card's branch deleted is not borrowed back). One block anywhere blocks
# the stop; each report names its checkout.
#
# COULD NOT RUN. A recorded worktree is often fresh — a card's, or an agent's isolated one — with no
# dependencies installed, and a project's own test script may refuse an uncommitted tree. In a
# recorded worktree (never the session's checkout) a FAILED run whose tests could not run is
# reported "NOT verified — could not run: <reason>", never "tests are FAILING" and never a block. It
# is decided by what cannot be a test result, never by the output's words (a red suite prints
# "Cannot find module" and "command not found" too): the runner exited 126/127; a project script
# printed a line starting `refract-cannot-run: <reason>` (what a test script that refuses a dirty
# tree should print); or a node test command ran in a project whose package.json declares
# dependencies, with no node_modules and no Yarn Plug'n'Play files. Accepted limit: the marker is a
# line of output, so a test that itself prints an unindented `refract-cannot-run:` line passes as
# could-not-run — a test does not print that by accident.
# On the gate-check path the same is read from its --json verdict, and only when G1 alone blocks.
#
# BOUNDED. Every gate command may run up to its own timeout, so several card worktrees could hold
# the stop for half an hour. The session's checkout and the worktrees share one wall-clock budget,
# counted from the hook's start (CLAUDE_VERIFY_GATE_BUDGET, default 480s, under Claude Code's 600s
# hook timeout): each runs in its own process group with the time left as its timeout, and the
# whole group — test runners included — is killed at the deadline. A checkout killed or never
# started is reported NOT verified in the systemMessage, never passed in silence and never blocked
# on (a block would only re-run it).
#
# COMMITTED WORK — THIS SESSION'S ONLY. Routed commands commit as they go, so a session can end with
# a clean tree and a branch full of code no gate ran on. The commits gated are the ones THIS session
# made: those after the HEAD the checkout was on at the session's first edit there (recorded by
# record-edit.sh through `_edit-root.sh`, `refract_session_start_head`), beyond the branch's base
# (the merge-base with origin/HEAD, origin/main, origin/master, main or master — gate-check.py's
# order), and not reachable from the last HEAD this hook verified there (written after a gate run
# that blocked nothing to `git rev-parse --git-path refract-verified-head` — per worktree, never
# committed). A session that edited nothing in a checkout gates none of its commits: a branch left
# red by earlier work, or by another session, does not hold an ordinary session's stop. A recorded
# worktree is gated on its recorded files the same way: dirty, or committed by this session and
# not yet verified.
#
# Not seen: a worktree changed ONLY through the Bash tool, and a commit of Bash-only changes made
# before the session's first edit in that checkout — no edit hook fires, so nothing is
# recorded (see `_edit-root.sh`). Without `_edit-root.sh` only the session's checkout is gated and
# the systemMessage says so.
#
# Opt out per project: create .claude/.no-verify-gate

# No pipefail: `printf … | grep -q` ends the writer early on a match, and with pipefail that match reads as a
# miss — always on a text over the pipe's buffer (64 KB), now and then on a short one under load.
set -u
# Windows (Git Bash): a python3 that runs, and reads, writes and names paths as elsewhere.
[[ ! ${OSTYPE:-} =~ ^(msys|cygwin) ]] || PATH="$(cd "$(dirname "${BASH_SOURCE[0]}")/../scripts/windows" && pwd):$PATH"
# Windows: jq ends its lines with CRLF there, unless told not to.
[[ ! ${OSTYPE:-} =~ ^(msys|cygwin) ]] || ! type -P jq >/dev/null || if command jq -bn 1 >/dev/null 2>&1; then jq() { command jq -b "$@"; }; else jq() { command jq "$@" | tr -d '\r'; return "${PIPESTATUS[0]}"; }; fi # -b came in 1.7

[ -f ".claude/.no-verify-gate" ] && exit 0
payload=""; [ -t 0 ] || payload=$(cat)
# The stop after a block: never block again (§ It blocks once).
printf '%s' "$payload" | grep -Eq '"stop_hook_active"[[:space:]]*:[[:space:]]*true' && exit 0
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

# A source file, or a file that decides whether tests run (CI config, coverage floors).
SOURCE_RE='\.(ts|tsx|js|jsx|mjs|cjs|py|go|rs|rb|java|kt|kts|scala|swift|php|cs|fs|vue|svelte|dart|ex|exs|c|cc|cpp|h|hpp|m|mm)$|\.github/workflows/|\.gitlab-ci\.yml$|(jest|vitest)\.config\.|codecov\.ya?ml$|\.coveragerc$'

# Uncommitted source among the given pathspecs — the whole tree with none. `-uall` lists untracked
# files one by one: without it a new file in a new directory shows as `?? src/`, which matches no
# extension, so a change made only of new files skipped the gate entirely.
changed_source() {
  git status --porcelain -uall -- ${1+"$@"} 2>/dev/null | grep -E "$SOURCE_RE" || true
}

# Where this checkout records the last HEAD the gate verified (per worktree, inside its git dir).
verified_file() { git rev-parse --git-path refract-verified-head 2>/dev/null; }

# Committed source among the given pathspecs that this session committed and no gate run verified:
# the files of the commits reachable from HEAD and not from the HEAD the session started on here
# (<start>, § COMMITTED WORK), the base, or the last verified HEAD. Nothing without a <start>.
# Usage: committed_source <start> [pathspec...]
committed_source() {
  local start=$1 head base c vf last
  shift
  [ -n "$start" ] && git rev-parse -q --verify "$start^{commit}" >/dev/null 2>&1 || return 0
  head=$(git rev-parse -q --verify HEAD 2>/dev/null) || return 0
  [ "$start" = "$head" ] && return 0
  set -- "$start" -- ${1+"$@"}
  for c in origin/HEAD origin/main origin/master main master; do
    base=$(git merge-base HEAD "$c" 2>/dev/null) && [ -n "$base" ] && { set -- "$base" "$@"; break; }
  done
  vf=$(verified_file)
  if [ -n "$vf" ] && [ -f "$vf" ]; then
    last=$(head -n1 "$vf" 2>/dev/null)
    [ "$last" = "$head" ] && return 0
    git rev-parse -q --verify "$last^{commit}" >/dev/null 2>&1 && set -- "$last" "$@"
  fi
  git log --format= --name-only "$head" --not "$@" 2>/dev/null | grep -E "$SOURCE_RE" | sort -u || true
}

# The gate ran here and blocked nothing: this HEAD is verified. Not for a run that could not start.
mark_verified() {
  local vf head
  [ -n "${VG_CANNOT:-}" ] && [ -s "$VG_CANNOT" ] && return 0
  head=$(git rev-parse -q --verify HEAD 2>/dev/null) || return 0
  vf=$(verified_file) && [ -n "$vf" ] && printf '%s\n' "$head" > "$vf" 2>/dev/null
  return 0
}

# Why a FAILED run in a recorded worktree could not run its tests — decided by what cannot be a test
# result, never by the words of the output (a red suite prints "Cannot find module", "command not
# found", "uncommitted changes" too): the runner exited 126/127; a project script said so on a line
# of its own starting `refract-cannot-run:` (a test script that refuses an uncommitted tree prints
# it); or a node test command ran in a worktree whose declared dependencies are not installed —
# package.json lists dependencies or devDependencies, no node_modules here or at its top, and no
# Yarn Plug'n'Play (.pnp.cjs / .pnp.js). A project with no dependencies (`node --test`, or a
# package.json whose test script runs pytest) needs nothing installed: its red run is red.
# Usage: cannot_run <exit code> <output> <test command>; prints the reason, or nothing.
cannot_run() {
  local m
  case "$1" in 126|127) printf '%s' "\`$3\` exited $1 (runner not found or not executable)"; return 0 ;; esac
  m=$(printf '%s\n' "$2" | sed -n 's/^refract-cannot-run:[[:space:]]*//p' | head -1 | cut -c1-160)
  [ -n "$m" ] && { printf '%s' "$m"; return 0; }
  case "$3" in npm\ *|pnpm\ *|yarn\ *|bun\ *|npx\ *) node_deps_missing && printf '%s' "dependencies not installed in this worktree (package.json, no node_modules)" ;; esac
  return 0
}

node_deps_missing() {
  local top
  [ -f package.json ] && [ ! -d node_modules ] && [ ! -e .pnp.cjs ] && [ ! -e .pnp.js ] || return 1
  if command -v python3 >/dev/null 2>&1; then
    python3 -c 'import json, sys
d = json.load(open("package.json"))
sys.exit(0 if isinstance(d, dict) and (d.get("dependencies") or d.get("devDependencies")) else 1)' 2>/dev/null || return 1
  else
    tr -d '\n' < package.json | grep -qE '"(dependencies|devDependencies)"[[:space:]]*:[[:space:]]*\{[[:space:]]*"' || return 1
  fi
  top=$(git rev-parse --show-toplevel 2>/dev/null) || top=""
  [ -n "$top" ] && { [ -d "$top/node_modules" ] || [ -e "$top/.pnp.cjs" ] || [ -e "$top/.pnp.js" ]; } && return 1
  return 0
}

# A recorded worktree's "could not run": the reason goes to $VG_CANNOT, and the run passes (the
# driver reports it NOT verified). The session's checkout never comes here.
could_not_run() {
  printf '%s\n' "$1" > "${VG_CANNOT:-/dev/null}"
  return 0
}

# Gate ONE checkout: the current directory, limited to the given pathspecs when there are any.
# Prints what Claude Code reads on stdout and stderr and returns the hook status (0 allow, 2 block).
gate_one() {
[ -f ".claude/.no-verify-gate" ] && return 0
git rev-parse --git-dir >/dev/null 2>&1 || return 0

# Only gate when this session actually touched source — never run the suite for doc/no-op turns.
# A worktree passes the files this session recorded there; the session's checkout passes none.
# Source left uncommitted, or committed beyond the base and never verified (§ COMMITTED WORK).
changed=$(changed_source ${1+"$@"})
[ -z "$changed" ] && changed=$(committed_source "${VG_START:-}" ${1+"$@"})
[ -z "$changed" ] && return 0

GATE=$(own_or_session ".claude/scripts/gate-check.py") || GATE=""
if [ -n "$GATE" ] && command -v python3 >/dev/null 2>&1; then
  if [ -n "${VG_RECORDED:-}" ]; then
    # The verdict as data (--json): only G1 blocking, and G1's own run unable to start, is "could
    # not run". Anything else blocking blocks, with gate-check's report.
    gerr=$(mktemp "${TMPDIR:-/tmp}/verify-gate-err.XXXXXX") || gerr=/dev/null
    gjson=$(python3 "$GATE" --local --hook-json --json 2>"$gerr")
    status=$?
    report=$(cat "$gerr" 2>/dev/null); [ "$gerr" = /dev/null ] || rm -f "$gerr"
    g1=$(printf '%s' "$gjson" | python3 -c 'import json,sys
try: d = json.load(sys.stdin)
except ValueError: sys.exit(0)
g = [r for r in d.get("records") or [] if r.get("gate") == "G1" and r.get("check") == "tests"]
if d.get("blocking") == ["G1 tests"] and g:
    print("%s\t%s" % (g[0].get("exit_code"), (g[0].get("command") or "").replace("\t", " ")))
    print(g[0].get("output_tail") or "")' 2>/dev/null)
    if [ "$status" -eq 2 ] && [ -n "$g1" ]; then
      why=$(cannot_run "$(printf '%s\n' "$g1" | awk -F '\t' 'NR == 1 { print $1 }')" "$(printf '%s\n' "$g1" | sed 1d)" \
                       "$(printf '%s\n' "$g1" | awk -F '\t' 'NR == 1 { print $2 }')")
      [ -n "$why" ] && { could_not_run "G1: $why"; return 0; }
    fi
    printf '%s\n' "$report" >&2
    # Not blocking: the message gate-check's --hook-json gives (it prints --json instead when both).
    printf '%s' "$gjson" | python3 -c 'import json,sys
try: d = json.load(sys.stdin)
except ValueError: sys.exit(0)
if "systemMessage" in d: print(json.dumps(d)); sys.exit(0)
if d.get("blocking") or d.get("verdict") == "PASS": sys.exit(0)
recs = d.get("records") or []
scoped = [r for r in recs if r.get("mode") != "shadow"] or recs
notes = ["%s %s %s%s" % (r["gate"], r["check"], r["verdict"], ": " + (r.get("reason") or "")[:90] if r.get("reason") else "")
         for r in scoped if r.get("verdict") in ("FAIL", "UNVERIFIED")]
print(json.dumps({"systemMessage": "gate-check %s — %s" % (d.get("verdict"), "; ".join(notes))}))' 2>/dev/null
  else
    python3 "$GATE" --local --hook-json
    status=$?
  fi
  if [ "$status" -eq 2 ]; then
    echo "Fix the cause (root cause — don't suppress a check, skip a test or lower a threshold) and try again." >&2
    echo "Modes: .claude/gates.json · evidence: .claude/evidence/ · to bypass this hook: create .claude/.no-verify-gate." >&2
  elif [ "$status" -eq 0 ]; then
    mark_verified
  else
    echo "verify-gate: gate-check.py did not run (python3 ended with $status), so nothing here was verified." >&2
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
  printf '{"systemMessage":"Verification gate: tests UNVERIFIED - no test runner detected, and gate-check.py could not run: python3 is missing, or .claude/scripts/gate-check.py is (apply-baseline-sync.sh installs it)."}\n'
  return 0
fi

LANE=$(own_or_session ".claude/hooks/test-lane.sh") || LANE=""
if [ -n "$LANE" ] && [ ! -f ".claude/.no-test-lane" ]; then
  bash "$LANE" verified "$TEST_CMD" && { mark_verified; return 0; }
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

if [ "$status" -ne 0 ] && [ -n "${VG_RECORDED:-}" ]; then
  why=$(cannot_run "$status" "$out" "$TEST_CMD")
  [ -n "$why" ] && { could_not_run "$why"; return 0; }
fi
if [ "$status" -ne 0 ]; then
  echo "Verification gate: tests are FAILING — do not stop with red tests." >&2
  echo "Command: $TEST_CMD" >&2
  echo "$out" | tail -30 >&2
  echo "Fix the failures (root cause, don't suppress) and try again. To bypass: create .claude/.no-verify-gate." >&2
  return 2
fi
mark_verified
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
gate_in() {  # checkout left recorded(0|1) pathspec...
  cd "$1" || return 0
  export REFRACT_GATE_TIMEOUT="$2"
  [ "${CLAUDE_VERIFY_GATE_WAIT:-240}" -gt "$2" ] && export CLAUDE_VERIFY_GATE_WAIT="$2"
  [ "$3" = 1 ] && export VG_RECORDED=1
  shift 3
  gate_one "$@"
}
gate_checkout() {  # checkout left recorded(0|1) pathspec... → wt_status, wt_out
  local checkout=$1 recorded=$3 tmp tag
  wt_status=0; wt_out=""
  tag=$checkout; [ "$recorded" = 1 ] || tag="$checkout (this session's checkout)"
  tmp=$(mktemp -d "${TMPDIR:-/tmp}/verify-gate.XXXXXX") \
    || { notmp="${notmp:+$notmp, }$tag"; return 0; }
  VG_START=$(start_head "$checkout") VG_CANNOT="$tmp/cannot" run_bounded "$2" "$tmp/killed" gate_in "$@" >"$tmp/out" 2>"$tmp/err" || wt_status=$?
  if [ -e "$tmp/killed" ] && [ "$wt_status" -gt 128 ]; then
    wt_status=0; : > "$tmp/out"
    unverified="${unverified:+$unverified, }$tag (stopped at the deadline)"
  elif [ -s "$tmp/cannot" ]; then
    wt_status=0; : > "$tmp/out"
    unrunnable="${unrunnable:+$unrunnable; }[$checkout] NOT verified — could not run: $(cat "$tmp/cannot")"
  elif [ "$recorded" = 1 ]; then
    [ -s "$tmp/err" ] && awk -v c="$checkout" '{ print "[" c "] " $0 }' "$tmp/err" >&2
  else
    cat "$tmp/err" >&2
  fi
  wt_out=$(cat "$tmp/out")
  rm -rf "$tmp"
  if [ "$recorded" = 1 ] && [ -n "$wt_out" ] && command -v jq >/dev/null 2>&1; then
    wt_out=$(printf '%s\n' "$wt_out" | jq -c --arg c "$checkout" \
            'if .systemMessage? then .systemMessage = "[" + $c + "] " + .systemMessage else . end' 2>/dev/null || printf '%s' "$wt_out")
  fi
}

# The HEAD this session first edited <checkout> on; nothing without _edit-root.sh or a session id.
start_head() {
  [ "$HELPER" = 1 ] && refract_session_start_head "$session_id" "$1"
  return 0
}

final=0; messages=""; unverified=""; unrunnable=""; notmp=""
note() {  # status output
  if [ "$1" -eq 2 ]; then final=2; elif [ "$1" -ne 0 ] && [ "$final" -eq 0 ]; then final=$1; fi
  [ -n "$2" ] && messages="${messages:+$messages
}$2"
}

# The session's checkout keeps the output it always had, inside the same budget.
budget=${CLAUDE_VERIFY_GATE_BUDGET:-480}
gate_checkout "$SESSION_DIR" "$budget" 0
note "$wt_status" "$wt_out"

if [ "$HELPER" = 0 ]; then
  note 0 '{"systemMessage":"Verification gate: .claude/hooks/_edit-root.sh is missing — only this checkout was gated; a git worktree this session edited was NOT. Re-run apply-baseline-sync.sh to restore it."}'
else
  edits=$(refract_session_edits "$session_id")
  while IFS= read -r checkout; do
    [ -n "$checkout" ] && [ "$checkout" != "$SESSION_DIR" ] || continue
    set --
    while IFS= read -r rel; do
      [ -n "$rel" ] && set -- "$@" ":(literal)$rel"
    done <<FILES
$(printf '%s\n' "$edits" | C="$checkout" awk -F '\t' '$1 == ENVIRON["C"] { sub(/^[^\t]*\t/, ""); print }')
FILES
    [ "$#" -gt 0 ] && [ -n "$(cd "$checkout" 2>/dev/null && { changed_source "$@"; committed_source "$(start_head "$checkout")" "$@"; })" ] || continue
    left=$(( budget - SECONDS ))
    if [ "$left" -lt 1 ]; then
      unverified="${unverified:+$unverified, }$checkout (not started)"; continue
    fi
    gate_checkout "$checkout" "$left" 1 "$@"
    note "$wt_status" "$wt_out"
  done <<CHECKOUTS
$(printf '%s\n' "$edits" | awk -F '\t' 'NF >= 2 && !seen[$1]++ { print $1 }')
CHECKOUTS
fi
say() {  # a systemMessage, through jq when it is there
  if command -v jq >/dev/null 2>&1; then note 0 "$(jq -cn --arg m "$1" '{systemMessage: $m}')"
  else note 0 "{\"systemMessage\":\"$(printf '%s' "$1" | sed 's/\\/\\\\/g; s/"/\\"/g')\"}"; fi
}
if [ -n "$unverified" ]; then
  echo "Verification gate: NOT verified within the ${budget}s budget — $unverified." >&2
  say "Verification gate: NOT verified within the ${budget}s budget (CLAUDE_VERIFY_GATE_BUDGET) — $unverified. Run their tests before calling the work done."
fi
if [ -n "$notmp" ]; then
  echo "Verification gate: NOT verified — no usable temp directory (TMPDIR) to run the gate in: $notmp." >&2
  say "Verification gate: NOT verified — no usable temp directory (TMPDIR) to run the gate in: $notmp. Fix TMPDIR, then run the tests before calling the work done."
fi
if [ -n "$unrunnable" ]; then
  echo "Verification gate: $unrunnable." >&2
  say "Verification gate: $unrunnable. Install its dependencies or commit, run its tests, then call the work done."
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
