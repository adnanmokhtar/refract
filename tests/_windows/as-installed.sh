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
mkdir -p .claude/scripts; echo 'import subprocess, sys; print(subprocess.run([sys.executable, *sys.argv[1:]], capture_output=True, text=True).stdout.strip())' > .claude/scripts/start.py
is "so it is when one of our scripts starts it" "$(python3 .claude/scripts/start.py own.py)" 'a\b'
is "a line our script types is ours" "$(python3 .claude/scripts/start.py -c 'import os; print(os.path.join("a", "b"))')" "a/b"
mkdir theirs; echo 'print("theirs")' > theirs/sitecustomize.py
is "-I reads nothing of the caller's" "$(PYTHONPATH="$(cygpath -m "$PWD/theirs")" python3 -I -c 'print(1)')" 1
echo 'import sys; print(sys.argv[1][1:3])' > say.py  # the drive: the rest may be the short name
is "a path reaches a program our script starts through bash" "$(python3 -c 'import shutil, subprocess; print(subprocess.run([shutil.which("bash"), "-c", "python say.py $PWD"], capture_output=True, text=True).stdout.strip())')" ":/"
is "bash gets each argument as it was given" "$(python3 -c 'import shutil, subprocess; print(subprocess.run([shutil.which("bash"), "-c", "printf \"%s|\" \"$@\"", "x", ".[].n", "*", "a b", "~", "{a,b}", "it'"'"'s", "say \"hi\""], capture_output=True, text=True).stdout)')" '.[].n|*|a b|~|{a,b}|it'"'"'s|say "hi"|'
guard() { bash "$ROOT/templates/repo-baseline/.claude/hooks/guard-destructive.sh" < "$ROOT/tests/hooks/cases/guard-destructive/$1.json" > /dev/null 2>&1; }
guard 02-block-push-main; is "a push to main is refused" $? 2
guard 01-allow-safe-ls; is "a listing goes through" $? 0
[[ $fail -eq 0 ]] || tail -20 "$HOME/install.log"
exit $fail
