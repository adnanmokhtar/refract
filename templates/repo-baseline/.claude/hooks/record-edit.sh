#!/usr/bin/env bash
# PostToolUse hook (Edit|Write|MultiEdit) — records a file this session edited in a git worktree of
# this repository, so verify-gate.sh can gate that worktree at Stop, and the HEAD each checkout (the
# session's own included) was on at the session's first edit there, so it gates only the commits this
# session made. Says nothing, blocks nothing.
#
# WHY ITS OWN FILE. Claude Code runs every hook in the checkout the session was opened in, and card
# work edits a worktree elsewhere; verify-gate.sh gates the worktrees this session changed from the
# list written here (`_edit-root.sh`: `$TMPDIR/claude-edit-roots/<session_id>`). The recording first
# lived in post-edit-check.sh, the file a project is told to customise for its linter — and a
# customised copy is kept by apply-baseline-sync, so it never gained the line and the worktree gate
# never fired, with no message. Nothing here is meant to be edited.
# WHY PostToolUse. It runs after the edit happened: an edit another PreToolUse guard refused is not
# recorded. Edits made through the Bash tool are not seen (`_edit-root.sh` § BLIND SPOT).
# Without `_edit-root.sh` it says so on stderr and exits 1 (a non-blocking error Claude Code shows).
# The authorship ledger, .claude/evidence/edits.jsonl, is the test-lock guard's (refract_records.py
# ledger_append), not this hook's: bounded there — past 1 MB, the last 30 days, at most 10,000 lines.

set -uo pipefail
# Windows: jq ends its lines with CRLF there, unless told not to.
[[ ! ${OSTYPE:-} =~ ^(msys|cygwin) ]] || ! type -P jq >/dev/null || if command jq -bn 1 >/dev/null 2>&1; then jq() { command jq -b "$@"; }; else jq() { command jq "$@" | tr -d '\r'; return "${PIPESTATUS[0]}"; }; fi # -b came in 1.7

. "$(dirname "${BASH_SOURCE[0]}")/_edit-root.sh" 2>/dev/null || {
  echo "record-edit: .claude/hooks/_edit-root.sh is missing — this edit was not recorded, so verify-gate.sh will not gate its worktree. Re-run apply-baseline-sync.sh to restore it." >&2
  exit 1
}

payload=$(cat)
if command -v jq >/dev/null 2>&1; then
  file_path=$(printf '%s' "$payload" | jq -r '.tool_input.file_path // empty' 2>/dev/null || true)
  session_id=$(printf '%s' "$payload" | jq -r '.session_id // empty' 2>/dev/null || true)
else
  file_path=$(printf '%s' "$payload" | sed -n 's/.*"file_path"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' | head -n1)
  session_id=$(printf '%s' "$payload" | sed -n 's/.*"session_id"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' | head -n1)
fi
[ -n "$file_path" ] && [ -n "$session_id" ] || exit 0
[ -e "$file_path" ] || exit 0
refract_edit_root "$file_path" "$session_id" >/dev/null 2>&1 || true
exit 0
