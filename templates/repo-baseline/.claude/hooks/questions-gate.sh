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
command -v python3 >/dev/null 2>&1 || exit 0
python3 "$check" --hook
[ $? -ne 2 ] || exit 2
exit 0
