#!/usr/bin/env bash
# PreToolUse hook (Edit|Write|MultiEdit|NotebookEdit and Bash) — the builder never edits the tests
# that judge it.
#
# A run's acceptance contract (ai/runs/<run>/acceptance.json) and every test it names are hashed into
# .claude/locks/<run>.json by .claude/scripts/lock-acceptance.sh before production code is written.
# From then on:
#   * an edit to a locked file is DENIED, unless the lock is open: amended by the session to add,
#     tighten or repair a test (`lock-acceptance.sh --amend`, `test-engineer` only; the re-seal refuses
#     a dropped or switched-off case and test-reviewer reads the result), or reopened by a human
#     (`lock-acceptance.sh --reopen <run> --reason=…`) AND the editing agent is the one the reopen names (default
#     `test-engineer`; the human may name `main`). Agent identity is the `agent_type` Claude Code puts
#     in every hook input fired inside a subagent (absent = the main session, recorded as `main`).
#   * reopening from a session is DENIED, never auto-approved and — by default — never asked: the
#     reason says the test changes only when the requirement it pins changed, to record that
#     requirement in the run record and report SPEC_CONFLICT. An unattended session (auto mode, a
#     background card) would otherwise stop on a question to a person, and a project whose rules make
#     test changes technical calls has no one to ask. A project that wants the prompt opts in with
#     .claude/.test-lock-ask: then the hook returns permissionDecision "ask" (still denied with prompts
#     off — bypassPermissions / dontAsk).
#   * hook-owned records — .claude/locks/, .claude/evidence/, ai/runs/*/verdict*.json,
#     ai/runs/*/reviews/, ai/dynamic/review-dismissals.jsonl — are never written through a tool.
#   * a human dismissal (`review-dismissals.py dismiss`) is ASKED like a reopen, denied with prompts off.
#   * a Bash command that names a locked file or a record AND has a write shape (redirect, tee,
#     sed -i, cp/mv/rm, git checkout/restore, an inline interpreter) is denied. Best effort: the
#     authoritative check is gate-check.py G0, which re-hashes every locked file at Stop and in CI.
# Every allowed edit is appended to .claude/evidence/edits.jsonl (path + agent_type): the authors a
# verdict is stamped with, so a judge can never sign its own change.
# Exit 2 = deny (stderr says why and what to do instead). Opt out per project: .claude/.no-test-lock
set -uo pipefail
# Windows (Git Bash): Python ends its lines with CRLF, and `python3` is often the shop's empty stub beside a real `python`.
[[ ${OSTYPE:-} != msys ]] || python3() {
  local p; p=$(type -P python3) || p=""
  case "$p" in "" | */WindowsApps/*) p=python ;; esac
  PYTHONUTF8=1 "$p" "$@" | tr -d '\r'; return "${PIPESTATUS[0]}"
}
[ -f ".claude/.no-test-lock" ] && exit 0
payload=$(cat)
case "$payload" in
  *'"tool_name":"Bash"'*|*'"tool_name": "Bash"'*)
    # Fast path: no lock, no record path, no reopen in the command → nothing to guard.
    if ! ls .claude/locks/*.json >/dev/null 2>&1; then
      case "$payload" in *lock-acceptance*|*refract_records*|*ai/runs/*|*.claude/evidence*|*.claude/locks*|*review-dismissals*) ;; *) exit 0 ;; esac
    fi ;;
esac
# shellcheck source=_python.sh
. "$(dirname "${BASH_SOURCE[0]}")/_python.sh" || { echo "test-lock: _python.sh is missing beside this hook, so it checked nothing" >&2; exit 1; }
code=127
[ ! -f .claude/scripts/refract_records.py ] || { refract_python .claude/scripts/refract_records.py guard; code=$?; }
case "$code" in 0 | 2) exit "$code" ;; esac
# The engine did not run. An edit of a hook-owned record, or of a file a lock names, is still refused.
file=$(printf '%s' "$payload" | sed -nE 's/.*"(file|notebook)_path"[[:space:]]*:[[:space:]]*"([^"]*)".*/\2/p' | head -n1)
file=${file//\\//}
case "$file" in
  *.claude/locks/*|*.claude/evidence/*|*/verdict*.json|*review-dismissals.jsonl)
    echo "Blocked by test-lock: hook-owned record, and its check did not run (python3 or refract_records.py is missing or broken)." >&2
    exit 2 ;;
esac
if [ -n "$file" ] && grep -F -e "/${file##*/}\"" -e "\"${file##*/}\"" .claude/locks/*.json >/dev/null 2>&1; then
  echo "Blocked by test-lock: a lock names a file called ${file##*/}, and python3 or refract_records.py is missing or broken, so whether it is this one cannot be checked." >&2
  exit 2
fi
echo "test-lock: its check did not run (code $code) — locked tests are not protected here." >&2
exit 1
