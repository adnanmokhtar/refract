#!/usr/bin/env bash
# The hooks of a workspace are its members': this one hands each call to the member it belongs to, run in that member's
# folder, as if the session stood there.
#
#   dispatch-hook.sh <hook.sh>…          an edit: to the member that holds the edited file
#   dispatch-hook.sh --any <hook.sh>…    a shell command, which names no file: to the first member that has the hook
#
# Exit 2 (refused) of any of them is this hook's. A member without a hook is not checked by it: set the member up.
set -uo pipefail

any=0; [ "${1:-}" = "--any" ] && { any=1; shift; }
payload=$(cat)
workspace_root=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)

run_in() {  # <member folder> <hook.sh> → the hook's exit code
  [ -x "$1/.claude/hooks/$2" ] || return 0
  ( cd "$1" && printf '%s' "$payload" | CLAUDE_PROJECT_DIR="$1" ".claude/hooks/$2" )
}

member=""
if [ "$any" = 0 ]; then
  file_path=$(printf '%s' "$payload" | sed -nE 's/.*"(file|notebook)_path"[[:space:]]*:[[:space:]]*"([^"]*)".*/\2/p' | head -n1)
  # A Windows path, `C:\ws\api\a.ts`, read the way Git Bash names it: /c/ws/api/a.ts.
  case "$file_path" in [A-Za-z]:[\\/]*)
    file_path=$(printf '%s' "$file_path" | tr -s '\\' '/')
    file_path="/$(printf '%s' "${file_path%%:*}" | tr 'A-Z' 'a-z')/${file_path#*:/}" ;;
  esac
  case "$file_path" in "$workspace_root"/*/*) ;; /* | "") exit 0 ;; *) file_path="$workspace_root/$file_path" ;; esac
  member=${file_path#"$workspace_root"/}; member="$workspace_root/${member%%/*}"
fi

worst=0
for hook in "$@"; do
  code=0
  if [ "$any" = 1 ]; then
    for dir in "$workspace_root"/*/; do
      [ -x "${dir%/}/.claude/hooks/$hook" ] || continue
      run_in "${dir%/}" "$hook"; code=$?; break
    done
  else
    run_in "$member" "$hook"; code=$?
  fi
  [ "$code" -eq 2 ] && exit 2
  [ "$code" -eq 0 ] || worst=$code
done
exit "$worst"
