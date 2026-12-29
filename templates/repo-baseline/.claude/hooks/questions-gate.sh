#!/usr/bin/env bash
# PreToolUse hook (SendUserFile · Bash) — a file that asks questions does not leave before a second reader tried to
# answer them from what is already written. Exit 2 = block (Claude sees the reason). Exit 0 = allow.
#
# WHY A HOOK. The rule was written, in every session's context, and still skipped: eight questions went out, the person
# asked "did you look for the answers first?", and three were left. What counts as asking, and the record that lets a file
# through: `questions-check.py --sending` (.claude/scripts/).
# NOT CAUGHT, by design: a question typed in the chat, or posted by a script.
# Opt-out: `.claude/.no-questions-gate`.
set -uo pipefail
[ ! -f .claude/.no-questions-gate ] || exit 0
check="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/scripts/questions-check.py"
[ -f "$check" ] || exit 0
payload=$(cat)
# shellcheck source=_python.sh
. "$(dirname "${BASH_SOURCE[0]}")/_python.sh" || { echo "questions-gate: _python.sh is missing beside this hook, so it checked nothing" >&2; exit 1; }
refract_python "$check" --hook
code=$?
case "$code" in 0 | 2) exit "$code" ;; esac
# Every shell command comes through here: only a file on its way to a person is worth the sentence.
case "$payload" in *'"SendUserFile"'*) ;; *) exit 0 ;; esac
echo "questions-gate: its check did not run (code $code), so nobody looked for questions in this file. Read it for them yourself." >&2
exit 1
