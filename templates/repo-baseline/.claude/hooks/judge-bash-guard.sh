#!/usr/bin/env bash
# PreToolUse hook (Bash · Read|Grep|Glob · Agent|Task) — the judge stays a judge.
#
# Applies only to judges: agents whose `agent_type` in the hook input is listed in
# REFRACT_JUDGE_AGENTS (default `verifier`). Identity comes from Claude Code, not from the model.
#   Bash            tests, test runners, linters / type checkers / scanners in check mode, read-only
#                   shell and git, probes to localhost, scratch files under /tmp. No repository
#                   write, no git write, no commit messages, no network past localhost.
#   Read|Grep|Glob  no builder narrative: run ledgers, commit messages, session logs, status entries.
#   Agent|Task      brief-lint on a dispatch TO a judge: run_id + mode + paths, never "I implemented…",
#                   "all tests pass", "safe to merge", a ledger or PR text
#                   (templates/snippets/delegation-brief.md). A dispatch TO a review lens
#                   (code-reviewer, test-reviewer, plan-critic, the area reviewers, any `*-reviewer` /
#                   `*-auditor`, a brief naming `lens: second-reader`) is refused when it dictates the
#                   findings: a ready-made refract/findings/v1 record, or "return exactly this".
# Every other agent, and the main session, passes untouched (fast path below: no python started for
# a payload that names no agent at all).
# Exit 2 = deny (stderr says why). Opt out per project: .claude/.no-judge-guard
# Engine: .claude/scripts/judge-guard.py — when it cannot run, a judge's call is refused (fail closed).
set -uo pipefail
# Windows (Git Bash): a python3 that runs, and reads, writes and names paths as elsewhere.
[[ ! ${OSTYPE:-} =~ ^(msys|cygwin) ]] || PATH="$(cd "$(dirname "${BASH_SOURCE[0]}")/../scripts/windows" && pwd):$PATH"
# Python there gets a folder of the environment as C:/x, and a judge types it as /c/x: it is handed over as typed too.
[[ ! ${OSTYPE:-} =~ ^(msys|cygwin) ]] || export MSYS2_ENV_CONV_EXCL="${MSYS2_ENV_CONV_EXCL:+$MSYS2_ENV_CONV_EXCL;}REFRACT_TMPDIR" REFRACT_TMPDIR="${TMPDIR:-}"
[ -f ".claude/.no-judge-guard" ] && exit 0
payload=$(cat)
case "$payload" in
  *'"agent_type"'*|*'"subagent_type"'*) ;;
  *) exit 0 ;;
esac
# shellcheck source=_python.sh
. "$(dirname "${BASH_SOURCE[0]}")/_python.sh" || { echo "judge-guard: _python.sh is missing beside this hook, so it checked nothing" >&2; exit 1; }
code=127
[ ! -f .claude/scripts/judge-guard.py ] || { refract_python .claude/scripts/judge-guard.py; code=$?; }
case "$code" in 0 | 2) exit "$code" ;; esac
# Not checked. A judge's own call is refused; a dispatch to one is let through and said.
IFS=, read -r -a judges <<<"${REFRACT_JUDGE_AGENTS:-verifier}"
for judge in "${judges[@]}"; do
  judge="${judge// /}"
  [ -n "$judge" ] || continue
  if printf '%s' "$payload" | grep -E "\"agent_type\"[[:space:]]*:[[:space:]]*\"([^\"]*:)?$judge\"" >/dev/null; then
    echo "Blocked by judge-guard: its check did not run (python3 or .claude/scripts/judge-guard.py is missing or broken, code $code), so a judge's call cannot be checked — refused." >&2
    exit 2
  fi
done
echo "judge-guard: its check did not run (code $code), so this dispatch was not read." >&2
exit 1
