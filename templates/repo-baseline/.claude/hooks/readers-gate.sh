#!/usr/bin/env bash
# Stop hook: a change of money, access or the database's shape never ends unread by its specialist.
#
# WHY. Asked for in plain words, a session named the missing reader in its report ("UNREVIEWED(security)") and
# ended: 2 of 2 measured. A rule on a page is read and passed; this asks once, at the moment it matters.
# `card-file.py unread` decides: the code this session wrote, what is sensitive in it, who was sent.
#
# Blocks once a session for the same readers, then lets go: a person's "not now" is an answer.
# Opt out per project: create .claude/.no-readers-gate
set -u
# Windows (Git Bash): Python ends its lines with CRLF, and `python3` is often the shop's empty stub beside a real `python`.
[[ ${OSTYPE:-} != msys ]] || python3() {
  local p; p=$(type -P python3) || p=""
  case "$p" in "" | */WindowsApps/*) p=python ;; esac
  PYTHONUTF8=1 "$p" "$@" | tr -d '\r'; return "${PIPESTATUS[0]}"
}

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

mark="${TMPDIR:-/tmp}/claude-readers-gate/$session.$(printf '%s' "$said" | grep '^- ' | cut -d: -f1 | sort -u | cksum | cut -d' ' -f1)"
[ -e "$mark" ] && exit 0
mkdir -p "$(dirname "$mark")" 2>/dev/null && : > "$mark"
printf '%s\n' "$said" >&2
exit 2
