#!/usr/bin/env bash
# PreToolUse hook (Edit|Write|MultiEdit|NotebookEdit; Read|Grep|Glob for holdouts) — one writer per run artifact.
#
# Every artifact of a delivery run (ai/runs/<run>/) has exactly one writer
# (templates/snippets/run-ledger.md § 2), so the agent that checks it is never the one that wrote it.
# Identity is the `agent_type` Claude Code puts in every hook input fired inside a subagent (absent =
# the main session). Engine: .claude/scripts/ownership-guard.py (role → writable globs; project
# override .claude/artifact-ownership.json).
#   * a known role (product-analyst, architect, test-engineer, ux-designer, doc-writer,
#     platform-engineer) writes only its own paths; a judge (verifier, *-reviewer, *-auditor,
#     plan-critic) writes nothing;
#   * any other agent may not write a run's role- or orchestrator-owned files, nor holdouts, nor —
#     while a run is open and platform-engineer is installed — CI / IaC paths (one infra writer);
#   * the main session, while an OPEN T2/T3 run exists, does not write role-owned run artifacts
#     (it dispatches the owner), and in P6 does not edit source (it dispatches @implementer).
# Fast path: no agent_type in the payload and no open run → exit 0 without starting python.
# No working python3 → allowed with a one-line error the person sees (fail open: gate-check.py and CI are the backstop).
# Exit 2 = deny (stderr names the rule and the owner). Opt out per project: .claude/.no-artifact-ownership
set -uo pipefail
# Windows (Git Bash): Python ends its lines with CRLF, and `python3` is often the shop's empty stub beside a real `python`.
[[ ${OSTYPE:-} != msys ]] || python3() {
  local p; p=$(type -P python3) || p=""
  case "$p" in "" | */WindowsApps/*) p=python ;; esac
  PYTHONUTF8=1 "$p" "$@" | tr -d '\r'; return "${PIPESTATUS[0]}"
}
[ -f ".claude/.no-artifact-ownership" ] && exit 0
payload=$(cat)
case "$payload" in
  *'"agent_type"'*) ;;
  *)
    # The main session is restricted only while a run is open.
    open_run=0
    for f in ai/runs/*/run.json; do
      [ -f "$f" ] || continue
      if grep -q '"status"[[:space:]]*:[[:space:]]*"open"' "$f" 2>/dev/null; then open_run=1; break; fi
    done
    [ "$open_run" = 1 ] || exit 0 ;;
esac
# shellcheck source=_python.sh
. "$(dirname "${BASH_SOURCE[0]}")/_python.sh" || { echo "artifact-ownership: _python.sh is missing beside this hook, so it checked nothing" >&2; exit 1; }
code=127
[ ! -f .claude/scripts/ownership-guard.py ] || { refract_python .claude/scripts/ownership-guard.py guard; code=$?; }
case "$code" in 0 | 2) exit "$code" ;; esac
echo "artifact-ownership: its check did not run (python3 or .claude/scripts/ownership-guard.py is missing or broken, code $code) — ownership not checked (gate-check and CI still are)." >&2
exit 1
