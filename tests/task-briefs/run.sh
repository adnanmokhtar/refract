#!/usr/bin/env bash
# tests/task-briefs/run.sh — pins task-briefs.py: /task's card plans live on a shared git branch,
# so a second machine or a teammate reads the same plan the first machine wrote.
#
#   1. No remote: pull and push say so, exit 0, and touch nothing.
#   2. A pushes card A1 to a bare remote that has no branch yet: the branch is created, holds only
#      the card folder (no .synced.json, no day page, no dot file), and its commit message
#      carries [skip ci] so a CI on every branch does not build it.
#   3. B pulls and gets A1. B edits it and pushes; A (unchanged since its sync) pulls the edit.
#   4. A edits without pushing; a pull keeps A's copy and reports it unpushed; A pushes it.
#   5. Both edit the same file: B pushes first; A's pull writes brief.md.remote and exits 1; A's
#      push is refused while the .remote copy exists; after A merges and deletes it, the push
#      goes through and keeps B's text.
#   6. B pushes card B2 without having pulled A's latest: A's card is still on the branch.
#   7. Pushing what the branch already has makes no new commit.
#   8. Usage: a path as a key, a key with no folder, no key at all → exit 2.
#   9. An unreachable remote → exit 3, nothing written.
#  10. The project copy and the global copy are byte-identical.
#  11. Control: a wrong expectation must fail.
#  12. Run from a card's worktree, a pull writes to the main checkout's ops-local/, and the
#      worktree stays clean; a fresh clone never shows ops-local/ in `git status`.
#  13. study.md travels with brief.md; push --all sends a card written offline.
#  14. A pre-push hook that refuses: exit 3, the message names the hook, the branch is unchanged.
#   A pull repeats a conflict (exit 1) for as long as the .remote copy is unmerged (in 5).
#  15. Sharing: undecided on a non-GitHub remote → exit 4; shareBriefs false → nothing sent; a
#      public GitHub repo (fake gh) → nothing sent; gh unable to tell → exit 4; private → sent.
#  16. A card with an unmerged .remote is refused while the other cards still go (exit 1).
#  17. A server-side refusal is reported as the remote's, never blamed on a local pre-push hook.
#  18. Four machines pushing different cards at the same moment: all four land.
#  19. `path` prints the main checkout's folder, also from a worktree.
#  20. A pre-push hook set through core.hooksPath (husky) is still named.
#  21. An INTERNAL GitHub repository shares like a private one.
#  22. The local exclude line is written once, and never when .gitignore already ignores ops-local/.
#
# Usage:  bash tests/task-briefs/run.sh [--quiet]
# Exit:   0 every check holds · 1 any check failed · 2 a script or git is missing.
set -uo pipefail
# Windows (Git Bash): Python ends its lines with CRLF, and `python3` is often the shop's empty stub beside a real `python`.
[[ ! ${OSTYPE:-} =~ ^(msys|cygwin) ]] || python3() {
  local p; p=$(type -P python3) || p=""
  case "$p" in "" | */WindowsApps/*) p=python ;; esac
  PYTHONUTF8=1 "$p" "$@" | tr -d '\r'; return "${PIPESTATUS[0]}"
}
export LC_ALL=C

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
TB="$ROOT/templates/repo-baseline/.claude/scripts/task-briefs.py"
QUIET=0; [ "${1:-}" = "--quiet" ] && QUIET=1
for f in "$TB" "$ROOT/scripts/task-briefs.py"; do
  [ -f "$f" ] || { echo "task-briefs test: missing $f"; exit 2; }
done
command -v git >/dev/null 2>&1 || { echo "task-briefs test: git is not on PATH"; exit 2; }
export GIT_AUTHOR_NAME=test GIT_AUTHOR_EMAIL=test@example.invalid
export GIT_COMMITTER_NAME=test GIT_COMMITTER_EMAIL=test@example.invalid

WORK="$(mktemp -d "${TMPDIR:-/tmp}/task-briefs-test.XXXXXX")"
trap 'rm -rf "$WORK"' EXIT
# The person's own git config (a hooks path, a default branch) must not reach the scratch repos.
export GIT_CONFIG_NOSYSTEM=1 HOME="$WORK"
pass=0; fail=0
ok()  { pass=$((pass + 1)); [ $QUIET -eq 1 ] || echo "  ok    $1"; }
bad() { fail=$((fail + 1)); echo "  FAIL  $1"; [ -n "${2:-}" ] && printf '%s\n' "$2" | sed 's/^/        /' | head -20; }
expect() { [ "$2" = "$3" ] && ok "$1" || bad "$1" "want: $3"$'\n'"got:  $2"; }

tb() { python3 "$TB" "$@" >"$WORK/out" 2>&1; echo $?; }
brief() { mkdir -p "$1/ops-local/refine/$2"; printf '%s\n' "$3" > "$1/ops-local/refine/$2/brief.md"; }
read_brief() { cat "$1/ops-local/refine/$2/brief.md" 2>/dev/null; }
on_branch() { git -C "$WORK/remote.git" show "task-briefs:$1" 2>/dev/null; }
share() { mkdir -p "$1/.claude"; printf '{"shareBriefs": %s}\n' "$2" > "$1/.claude/task-flow.json"; }

# ── 1. no remote ──────────────────────────────────────────────────────────────────────────────
L="$WORK/lonely"; git init -q "$L" && git -C "$L" commit -q --allow-empty -m init
brief "$L" A1 "plan one"
expect "no remote: push exits 0"                 "$(tb push A1 --repo="$L")"            "0"
expect "no remote: push says so"                 "$(grep -c "no remote 'origin'" "$WORK/out")" "1"
expect "no remote: pull exits 0"                 "$(tb pull --repo="$L")"               "0"
expect "no remote: the brief is untouched"       "$(read_brief "$L" A1)"                "plan one"

# ── 2. first push creates the branch ──────────────────────────────────────────────────────────
git init -q --bare "$WORK/remote.git" && git -C "$WORK/remote.git" symbolic-ref HEAD refs/heads/main
A="$WORK/a"; B="$WORK/b"
git init -q "$A" && git -C "$A" commit -q --allow-empty -m init
git -C "$A" remote add origin "$WORK/remote.git" && git -C "$A" push -q origin HEAD:refs/heads/main
git clone -q "$WORK/remote.git" "$B"
share "$A" true; share "$B" true
expect "pull before any push: exit 0"            "$(tb pull --repo="$B")"               "0"
expect "pull before any push: says none yet"     "$(grep -c 'no shared briefs yet' "$WORK/out")" "1"
brief "$A" A1 "plan one"
printf 'day page\n' > "$A/ops-local/refine/2026-11-28.md"
printf '{}\n' > "$A/ops-local/refine/A1/.notes"
expect "first push: exit 0"                      "$(tb push A1 --repo="$A")"            "0"
expect "first push: the brief is on the branch"  "$(on_branch A1/brief.md)"             "plan one"
expect "the branch holds only card files" \
  "$(git -C "$WORK/remote.git" ls-tree -r --name-only task-briefs | tr '\n' ' ')" "A1/brief.md "
expect "the commit says [skip ci]" \
  "$(git -C "$WORK/remote.git" log -1 --format=%s task-briefs | grep -c '\[skip ci\]')" "1"
expect "the branch shares no history with main" \
  "$(git -C "$WORK/remote.git" merge-base main task-briefs >/dev/null 2>&1; echo $?)" "1"

# ── 3. the second machine reads it, edits it, the first pulls the edit ─────────────────────────
expect "B pulls: exit 0"                         "$(tb pull --repo="$B")"               "0"
expect "B has A's plan"                          "$(read_brief "$B" A1)"                "plan one"
expect "B's git status never shows the briefs"   "$(git -C "$B" status --porcelain | grep -c ops-local)" "0"
brief "$B" A1 "plan one, approved by B"
expect "B pushes its edit"                       "$(tb push A1 --repo="$B")"            "0"
expect "A pulls: exit 0"                         "$(tb pull --repo="$A")"               "0"
expect "A has B's edit"                          "$(read_brief "$A" A1)"                "plan one, approved by B"

# ── 4. an unpushed local edit survives a pull ─────────────────────────────────────────────────
brief "$A" A1 "plan one, answers from A"
expect "pull with an unpushed edit: exit 0"      "$(tb pull --repo="$A")"               "0"
expect "pull reports it unpushed"                "$(grep -c '^unpushed: A1/brief.md' "$WORK/out")" "1"
expect "the local edit is kept"                  "$(read_brief "$A" A1)"                "plan one, answers from A"
expect "A pushes it"                             "$(tb push A1 --repo="$A")"            "0"
expect "the branch has A's edit"                 "$(on_branch A1/brief.md)"             "plan one, answers from A"

# ── 5. both edit the same file ────────────────────────────────────────────────────────────────
tb pull --repo="$B" >/dev/null
brief "$B" A1 "B's gate approval"
brief "$A" A1 "A's answer"
expect "B pushes first"                          "$(tb push A1 --repo="$B")"            "0"
expect "A's push before pulling is refused"      "$(tb push A1 --repo="$A")"            "1"
expect "the refusal says pull first"             "$(grep -c 'pull first' "$WORK/out")"  "1"
expect "the branch kept B's text"                "$(on_branch A1/brief.md)"             "B's gate approval"
expect "A's pull: conflict, exit 1"              "$(tb pull --repo="$A")"               "1"
expect "A keeps its own copy"                    "$(read_brief "$A" A1)"                "A's answer"
expect "the branch's copy is beside it"          "$(cat "$A/ops-local/refine/A1/brief.md.remote")" "B's gate approval"
expect "a second pull still reports it, exit 1"  "$(tb pull --repo="$A")"               "1"
expect "the second pull names the conflict"      "$(grep -c '^CONFLICT: A1/brief.md' "$WORK/out")" "1"
expect "push refused while .remote exists"       "$(tb push A1 --repo="$A")"            "1"
expect "the refusal names the .remote copy"      "$(grep -c 'unmerged A1/brief.md.remote' "$WORK/out")" "1"
brief "$A" A1 "A's answer + B's gate approval"
rm "$A/ops-local/refine/A1/brief.md.remote"
expect "after the merge, the push goes through"  "$(tb push A1 --repo="$A")"            "0"
expect "the branch has the merged text"          "$(on_branch A1/brief.md)"             "A's answer + B's gate approval"

# ── 6. a push never drops another machine's card ──────────────────────────────────────────────
brief "$A" A3 "card three from A"
tb push A3 --repo="$A" >/dev/null
brief "$B" B2 "card two from B"
expect "B pushes B2 without pulling"             "$(tb push B2 --repo="$B")"            "0"
expect "A3 is still on the branch"               "$(on_branch A3/brief.md)"             "card three from A"
expect "B2 is on the branch"                     "$(on_branch B2/brief.md)"             "card two from B"

# ── 7. nothing new → no commit ────────────────────────────────────────────────────────────────
before="$(git -C "$WORK/remote.git" rev-parse task-briefs)"
tb push B2 --repo="$B" >/dev/null
expect "pushing the same brief makes no commit"  "$(git -C "$WORK/remote.git" rev-parse task-briefs)" "$before"

# ── 8. usage ──────────────────────────────────────────────────────────────────────────────────
expect "a path as a key → exit 2"                "$(tb push ../x --repo="$A")"          "2"
expect "a key with no folder → exit 2"           "$(tb push NOPE --repo="$A")"          "2"
expect "push with no key → exit 2"               "$(tb push --repo="$A")"               "2"
expect "an unknown command → exit 2"             "$(tb sync --repo="$A")"               "2"
expect "--all with a key → exit 2"               "$(tb push --all A1 --repo="$A")"      "2"

# ── 9. unreachable remote ─────────────────────────────────────────────────────────────────────
U="$WORK/u"; git init -q "$U" && git -C "$U" commit -q --allow-empty -m init
git -C "$U" remote add origin "$WORK/missing.git"
share "$U" true
brief "$U" U1 "offline plan"
expect "unreachable: push exits 3"               "$(tb push U1 --repo="$U")"            "3"
expect "unreachable: pull exits 3"               "$(tb pull --repo="$U")"               "3"
expect "unreachable: the brief is untouched"     "$(read_brief "$U" U1)"                "offline plan"

# ── 12. a card's worktree: briefs land in the main checkout, never in the worktree ─────────────
git -C "$A" worktree add -q "$WORK/a-wt" -b card-wt 2>/dev/null
brief "$B" B4 "card four from B"
tb push B4 --repo="$B" >/dev/null
expect "pull from a worktree: exit 0"            "$(tb pull --repo="$WORK/a-wt")"       "0"
expect "the brief is in the main checkout"       "$(read_brief "$A" B4)"                "card four from B"
expect "the worktree has no ops-local/"          "$([ -e "$WORK/a-wt/ops-local" ] && echo yes || echo no)" "no"
expect "the worktree's git status is clean"      "$(git -C "$WORK/a-wt" status --porcelain | wc -l | tr -d ' ')" "0"

# ── 13. study.md travels; push --all sends every card folder ─────────────────────────────────
printf 'notes\n' > "$A/ops-local/refine/A3/study.md"
brief "$A" A5 "card five, written offline"
expect "push --all: exit 0"                      "$(tb push --all --repo="$A")"         "0"
expect "study.md is on the branch"               "$(on_branch A3/study.md)"             "notes"
expect "the offline card is on the branch"       "$(on_branch A5/brief.md)"             "card five, written offline"

# ── 14. a pre-push hook that refuses ──────────────────────────────────────────────────────────
printf '#!/bin/sh\necho "tests failed" >&2\nexit 1\n' > "$B/.git/hooks/pre-push"
chmod +x "$B/.git/hooks/pre-push"
tb pull --repo="$B" >/dev/null
brief "$B" B2 "card two, edited behind a hook"
before="$(git -C "$WORK/remote.git" rev-parse task-briefs)"
expect "a refusing hook: exit 3"                 "$(tb push B2 --repo="$B")"            "3"
expect "the message names the hook"              "$(grep -c 'pre-push hook refused' "$WORK/out")" "1"
expect "the branch is unchanged"                 "$(git -C "$WORK/remote.git" rev-parse task-briefs)" "$before"
rm "$B/.git/hooks/pre-push"

# ── 15. sharing: briefs never leave the machine unless that is settled ────────────────────────
S="$WORK/s"; git clone -q "$WORK/remote.git" "$S"
brief "$S" S1 "a private plan"
before="$(git -C "$WORK/remote.git" rev-parse task-briefs)"
expect "undecided, not GitHub: exit 4"           "$(tb push S1 --repo="$S")"            "4"
expect "undecided: says to ask the person"       "$(grep -c 'Ask the person' "$WORK/out")" "1"
share "$S" false
expect "shareBriefs false: exit 0"               "$(tb push S1 --repo="$S")"            "0"
expect "shareBriefs false: says not shared"      "$(grep -c '^NOT SHARED' "$WORK/out")" "1"
rm "$S/.claude/task-flow.json"
git -C "$S" remote set-url origin "https://github.com/acme/app.git"
git -C "$S" config "url.$WORK/remote.git.insteadOf" "https://github.com/acme/app.git"
fakegh() { printf '#!/bin/sh\n%s\n' "$1" > "$WORK/gh"; chmod +x "$WORK/gh"; }
fakegh 'echo PUBLIC'
expect "public GitHub repo: exit 0"              "$(TASK_BRIEFS_GH="$WORK/gh" tb push S1 --repo="$S")" "0"
expect "public GitHub repo: says public"         "$(grep -c 'repository is public' "$WORK/out")" "1"
fakegh 'exit 1'
expect "gh cannot tell: exit 4"                  "$(TASK_BRIEFS_GH="$WORK/gh" tb push S1 --repo="$S")" "4"
expect "nothing reached the branch"              "$(git -C "$WORK/remote.git" rev-parse task-briefs)" "$before"
fakegh 'echo PRIVATE'
expect "private GitHub repo: pushed"             "$(TASK_BRIEFS_GH="$WORK/gh" tb push S1 --repo="$S")" "0"
expect "the private plan is on the branch"       "$(on_branch S1/brief.md)"             "a private plan"

# ── 16. one blocked card never holds back the others ──────────────────────────────────────────
brief "$A" A6 "card six"
printf 'x\n' > "$A/ops-local/refine/A6/brief.md.remote"
brief "$A" A7 "card seven, offline"
expect "push --all with one blocked card: exit 1" "$(tb push --all --repo="$A")"        "1"
expect "the blocked card is named"               "$(grep -c 'unmerged A6/brief.md.remote' "$WORK/out")" "1"
expect "the other card still went"               "$(on_branch A7/brief.md)"             "card seven, offline"
expect "the blocked card did not"                "$(on_branch A6/brief.md)"             ""
rm "$A/ops-local/refine/A6/brief.md.remote"

# ── 17. a server refusal is not blamed on a local hook ────────────────────────────────────────
printf '#!/bin/sh\nexit 0\n' > "$B/.git/hooks/pre-push"; chmod +x "$B/.git/hooks/pre-push"
printf '#!/bin/sh\necho "ruleset: no new branches" >&2\nexit 1\n' > "$WORK/remote.git/hooks/pre-receive"
chmod +x "$WORK/remote.git/hooks/pre-receive"
tb pull --repo="$B" >/dev/null
brief "$B" B2 "card two, refused by the server"
expect "a server refusal: exit 3"                "$(tb push B2 --repo="$B")"            "3"
expect "it is not blamed on the local hook"      "$(grep -c 'pre-push hook' "$WORK/out")" "0"
expect "it says the remote refused"              "$(grep -c "origin refused the push" "$WORK/out")" "1"
rm "$B/.git/hooks/pre-push" "$WORK/remote.git/hooks/pre-receive"

# ── 18. machines pushing at the same moment all land ──────────────────────────────────────────
for n in 1 2 3 4; do
  git clone -q "$WORK/remote.git" "$WORK/p$n"; share "$WORK/p$n" true; brief "$WORK/p$n" "P$n" "parallel $n"
done
for n in 1 2 3 4; do python3 "$TB" push "P$n" --repo="$WORK/p$n" >"$WORK/p$n.out" 2>&1 & done
wait
all=""; for n in 1 2 3 4; do all="$all$(on_branch "P$n/brief.md")|"; done
expect "four parallel pushes all land"           "$all"                                 "parallel 1|parallel 2|parallel 3|parallel 4|"
[ "$all" = "parallel 1|parallel 2|parallel 3|parallel 4|" ] || cat "$WORK"/p?.out

# ── 19. path: the brief folder is the main checkout's, also from a worktree ──────────────────
main="$(cd "$A" && pwd -P)"; [[ ! ${OSTYPE:-} =~ ^(msys|cygwin) ]] || main="$(cygpath -ml "$main")" # as git names it there
expect "path from a worktree"                    "$(python3 "$TB" path A1 --repo="$WORK/a-wt")" "$main/ops-local/refine/A1"

# ── 20. a hook set through core.hooksPath (husky) is still named ─────────────────────────────
mkdir -p "$B/.husky"; printf '#!/bin/sh\nexit 1\n' > "$B/.husky/pre-push"; chmod +x "$B/.husky/pre-push"
git -C "$B" config core.hooksPath .husky
tb pull --repo="$B" >/dev/null
brief "$B" B2 "card two, behind husky"
expect "a core.hooksPath hook: exit 3"           "$(tb push B2 --repo="$B")"            "3"
expect "the message names the hook"              "$(grep -c 'pre-push hook refused' "$WORK/out")" "1"
git -C "$B" config --unset core.hooksPath; rm -r "$B/.husky"

# ── 21. an internal GitHub repository shares ──────────────────────────────────────────────────
brief "$S" S2 "an internal plan"
fakegh 'echo INTERNAL'
expect "internal GitHub repo: pushed"            "$(TASK_BRIEFS_GH="$WORK/gh" tb push S2 --repo="$S")" "0"
expect "the internal plan is on the branch"      "$(on_branch S2/brief.md)"             "an internal plan"

# ── 22. the local exclude: written once, never when something already ignores ops-local/ ──────
expect "the exclude line is written once"        "$(grep -c '^ops-local/$' "$B/.git/info/exclude")" "1"
G="$WORK/g"; git clone -q "$WORK/remote.git" "$G"; printf 'ops-local/\n' > "$G/.gitignore"
tb pull --repo="$G" >/dev/null
expect "already ignored: no exclude line added"  "$(grep -c '^ops-local/$' "$G/.git/info/exclude")" "0"

# ── 23. onlyMembers: a card is taken only when its members are exactly the account ──────────────
CARDS='[{"key":"C1","members":["me1"]},{"key":"C2","members":["me1","other"]},{"key":"C3","members":[]},{"key":"C4","members":["other"]},{"key":"C5"}]'
got="$(printf '%s' "$CARDS" | python3 "$TB" members --me=me1)"
expect "members: only the token's own card is taken" "$(printf '%s\n' "$got" | grep -c '^take ')" "1"
expect "members: C1 taken"                       "$(printf '%s\n' "$got" | grep -c '^take C1$')" "1"
expect "members: shared, empty, another, unread skipped" "$(printf '%s\n' "$got" | grep -cE '^skip C[2345] ')" "4"
got="$(printf '%s' "$CARDS" | python3 "$TB" members --only=me1,other)"
expect "members: a written list is taken as written" "$(printf '%s\n' "$got" | grep '^take ' | tr '\n' ' ')" "take C2 "
expect "members: no account named is a usage error" "$(printf '%s' "$CARDS" | python3 "$TB" members >/dev/null 2>&1; echo $?)" "2"

# ── 10. the two copies ────────────────────────────────────────────────────────────────────────
cmp -s "$TB" "$ROOT/scripts/task-briefs.py" && ok "project and global copies are identical" \
  || bad "scripts/task-briefs.py differs from templates/repo-baseline/.claude/scripts/task-briefs.py"

# ── 11. control ───────────────────────────────────────────────────────────────────────────────
before=$fail
expect "control (must fail)" "$(read_brief "$A" A1)" "something else" >/dev/null 2>&1
if [ $fail -eq $((before + 1)) ]; then fail=$before; ok "control: a wrong expectation fails"
else bad "control: a wrong expectation passed — the harness cannot fail"; fi

echo "task-briefs: $pass passed, $fail failed"
[ $fail -eq 0 ]
