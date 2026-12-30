#!/usr/bin/env bash
# Stop hook: a change of money, access or the database's shape never ends unread by its specialist, and a change
# above a line of a product that can be opened never ends unused by `app-tester`, whatever command built it.
#
# WHY. Asked for in plain words, a session named the missing reader in its report ("UNREVIEWED(security)") and
# ended: 2 of 2 measured. A rule on a page is read and passed; this asks once, at the moment it matters.
# `card-file.py unread` decides: the code this session wrote, what is sensitive in it, who was sent.
#
# Six finished cards had no tester's walk, because the one road that asked for it was not the one taken.
#
# Blocks once a session for the same readers, and once more when the code is committed; then it lets go: a person's
# "not now" is an answer.
# Opt out per project: create .claude/.no-readers-gate
set -u
# Windows (Git Bash): a python3 that runs, and reads, writes and names paths as elsewhere.
[[ ! ${OSTYPE:-} =~ ^(msys|cygwin) ]] || PATH="$(cd "$(dirname "${BASH_SOURCE[0]}")/../scripts/windows" && pwd):$PATH"

[ -f ".claude/.no-readers-gate" ] && exit 0
[ -f ".claude/scripts/card-file.py" ] || exit 0
if ! python3 -c "" >/dev/null 2>&1; then
  echo "readers-gate: python3 does not run here, so nobody checked who must read this change." >&2
  exit 1
fi
git rev-parse --git-dir >/dev/null 2>&1 || exit 0

payload=$(cat)
field() { printf '%s' "$payload" | python3 -c 'import json,sys
try: print(json.load(sys.stdin).get(sys.argv[1]) or "")
except ValueError: pass' "$1" 2>/dev/null; }
[ "$(field stop_hook_active)" = "True" ] && exit 0
transcript=$(field transcript_path)
[ -f "$transcript" ] || exit 0
session=$(field session_id | tr -c 'A-Za-z0-9_-' '_')

base=$(python3 -c 'import json; print(json.load(open(".claude/testing.json")).get("teamBase") or "")' 2>/dev/null)
roots="$PWD"
if . "$(dirname "${BASH_SOURCE[0]}")/_edit-root.sh" 2>/dev/null; then
  roots=$(printf '%s\n' "$PWD"; refract_session_edits "$session" 2>/dev/null | cut -f1)
fi
script="$PWD/.claude/scripts/card-file.py"
said=$(printf '%s\n' "$roots" | sort -u | while IFS= read -r root; do
  [ -d "$root" ] && (cd "$root" && python3 "$script" unread --base="${base:-origin/main}" --transcript="$transcript" 2>/dev/null)
done)
[ -n "$said" ] || exit 0

mark="${TMPDIR:-/tmp}/claude-readers-gate/$session.$(printf '%s' "$said" | grep '^- \|^Not finished' | cut -d: -f1 | sort -u | cksum | cut -d' ' -f1)"
[ -e "$mark" ] && exit 0
mkdir -p "$(dirname "$mark")" 2>/dev/null && : > "$mark"
printf '%s\n' "$said" >&2
exit 2
