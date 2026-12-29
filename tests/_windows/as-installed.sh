#!/usr/bin/env bash
# A Windows machine that has just cloned this repository: the global install, a command's script, a project's own
# Python program, and a guard, each started as Claude Code starts it. Run from the checkout, in Git Bash.
set -uo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
HOME="$(mktemp -d)"; export HOME
fail=0
is() { if [[ "$2" == "$3" ]]; then echo "  ok    $1"; else echo "  FAIL  $1: want [$3], got [$2]"; fail=1; fi; }
mkdir -p "$HOME/.claude"
bash "$ROOT/scripts/sync-to-global.sh" --apply > "$HOME/install.log" 2>&1; is "the install ends well" $? 0
PATH="$HOME/bin:$PATH"; cd "$HOME" || exit 1
is "python3 is the one the install wrote" "$(type -P python3)" "$HOME/bin/python3"
is "a typed line sees paths with /" "$(python3 -c 'import os; print(os.path.relpath("x/y"))')" "x/y"
python3 ~/.claude/scripts/test-level.py words ready > /dev/null; is "a command's script runs" $? 0
echo 'import os; print(os.path.join("a", "b"))' > own.py
is "a project's own program is left as it is" "$(python3 own.py)" 'a\b'
guard() { bash "$ROOT/templates/repo-baseline/.claude/hooks/guard-destructive.sh" < "$ROOT/tests/hooks/cases/guard-destructive/$1.json" > /dev/null 2>&1; }
guard 02-block-push-main; is "a push to main is refused" $? 2
guard 01-allow-safe-ls; is "a listing goes through" $? 0
[[ $fail -eq 0 ]] || tail -20 "$HOME/install.log"
exit $fail
