#!/usr/bin/env bash
# tests/finished-copies/run.sh — pins finished-copies.py: a copy whose commits others hold, with nothing left in it, is finished;
# one with a commit, a change or a file of its own is not, is never removed, and says what it holds.
#
# Usage:  bash tests/finished-copies/run.sh
# Exit:   0 every check holds · 1 any check failed · 2 python3 is missing.
set -uo pipefail
# Windows (Git Bash): Python ends its lines with CRLF, and `python3` is often the shop's empty stub beside a real `python`.
[[ ! ${OSTYPE:-} =~ ^(msys|cygwin) ]] || python3() {
  local p; p=$(type -P python3) || p=""
  case "$p" in "" | */WindowsApps/*) p=python ;; esac
  PYTHONUTF8=1 "$p" "$@" | tr -d '\r'; return "${PIPESTATUS[0]}"
}
export LC_ALL=C
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
command -v python3 >/dev/null 2>&1 || { echo "needs python3"; exit 2; }
W=$(mktemp -d "${TMPDIR:-/tmp}/finished-copies.XXXXXX") || exit 1; trap 'rm -r "$W"' EXIT
pass=0; fail=0
ok() { if [ "$1" = "$2" ]; then pass=$((pass+1)); else fail=$((fail+1)); echo "FAIL  $3 — got '$1', expected '$2'"; fi; }
has() { case "$1" in *"$2"*) pass=$((pass+1)) ;; *) fail=$((fail+1)); echo "FAIL  $3 — no '$2' in: $1" ;; esac; }
g() { git -c user.name=t -c user.email=t@t.test -c commit.gpgsign=false "$@"; }
fc() { out="$(cd "${in:-$W/app}" && python3 "$ROOT/scripts/finished-copies.py" "$@" 2>&1)"; rc=$?; }
old() { local d; d="$(git -C "$W/$1" rev-parse --absolute-git-dir)"; touch -t 202001010000 "$d/index" "$d/HEAD" "$d/logs/HEAD"; }

cmp -s "$ROOT/scripts/finished-copies.py" "$ROOT/templates/repo-baseline/.claude/scripts/finished-copies.py"; ok $? 0 "the project's copy is the same file"
in="$W" fc; ok "$rc" 2 "outside a repository it says so"
git init -q -b main "$W/app"; printf 'node_modules/\n/notes/\n/shots/\n' > "$W/app/.gitignore"; g -C "$W/app" add .gitignore; g -C "$W/app" commit -qm one
fc; ok "$rc" 2 "nothing shared to compare with is not an answer"
git -C "$W/app" update-ref refs/remotes/origin/main HEAD
for n in merged ahead changed notes shots fresh; do git -C "$W/app" worktree add -q -b "fix/$n" "$W/$n"; done
mkdir -p "$W/merged/node_modules/a" "$W/notes/notes" "$W/shots/shots"; echo x > "$W/merged/node_modules/a/b"; echo x > "$W/notes/notes/a.md"; echo x > "$W/shots/shots/a.png"
echo x > "$W/ahead/a"; g -C "$W/ahead" add a; g -C "$W/ahead" commit -qm two; echo x > "$W/changed/a"
for n in merged ahead changed notes shots; do old $n; done

fc; has "$out" "6 copies, 1 finished (compared with origin/main)" "one of six is finished"
has "$out" "commits that are not in origin/main" "a commit nobody else holds"
has "$out" "1 uncommitted: a" "a change not committed"
has "$out" "files git ignores: notes/" "a file git ignores and no build wrote"
has "$out" "finished, touched 0 hours ago" "one just touched is somebody's work of now"
fc --say; has "$out" "1 working copies are finished and still on the disk: merged." "one line for a script"
fc remove ahead changed notes fresh nowhere; ok "$rc" 1 "one that is not finished is refused"
ok "$(printf '%s\n' "$out" | grep -c '^stays ')" 5 "each refused by name"
ok "$(ls -d "$W/ahead" "$W/changed" "$W/notes" "$W/fresh" | wc -l | tr -d ' ')" 4 "and all still there"
in="$W/fresh" fc remove fresh --mine; has "$out" "you are standing in it" "never the one it stands in"
fc remove fresh --mine; ok "$rc" 0 "your own of now goes on your word"
fc remove merged; has "$out" "removed  merged and its branch fix/merged" "a finished one goes, its merged branch too"
[ ! -d "$W/merged" ]; ok $? 0 "its folder is gone"
git -C "$W/app" update-ref refs/remotes/origin/fix/ahead fix/ahead
fc --room; has "$out" "1 working copies hold nothing that is not saved elsewhere" "pushed and not merged: its folder can be made again"
has "$out" "ahead 0.0 GB" "named, with its size"
fc remove ahead; ok "$rc" 1 "and it still goes only on your word"
fc remove ahead changed --mine; has "$out" "removed  ahead, its branch fix/ahead stays" "yours goes, its branch stays"
has "$out" "stays    changed: " "one with a change in it stays, whoever asks"
mkdir -p "$W/app/.claude"; echo '{"copies": {"disposable": "^shots/", "keep": "^notes$"}}' > "$W/app/.claude/testing.json"
fc; has "$out" "2 copies, 1 finished" "a project says what may go, and which copy is no card's"
fc --bad; ok "$rc" 2 "an unknown flag is a usage error"

echo "finished-copies: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
