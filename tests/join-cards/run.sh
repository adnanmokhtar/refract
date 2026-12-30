#!/usr/bin/env bash
# join-cards.py: two cards onto an integration branch, on a real repository with a bare origin and a stand-in `gh`.
set -uo pipefail
# Windows (Git Bash): Python ends its lines with CRLF, and `python3` is often the shop's empty stub beside a real `python`.
[[ ! ${OSTYPE:-} =~ ^(msys|cygwin) ]] || python3() {
  local p; p=$(type -P python3) || p=""
  case "$p" in "" | */WindowsApps/*) p=python ;; esac
  PYTHONUTF8=1 "$p" "$@" | tr -d '\r'; return "${PIPESTATUS[0]}"
}
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
S="$ROOT/scripts/join-cards.py"
T="$(cd "$(mktemp -d)" && pwd -P)" # a few small files, left to the system's own cleaning
pass=0; fail=0
ok()  { pass=$((pass+1)); }
bad() { fail=$((fail+1)); echo "FAIL: $*"; }
want() { # want <rc> <name> <text the output holds> <command…>
  local rc=0 out; out="$(cd "$R" && "${@:4}" 2>&1)" || rc=$?
  if [[ $rc -eq $1 ]] && { [[ -z "$3" ]] || grep -qF -- "$3" <<<"$out"; }; then ok; else bad "$2: rc $rc — $out"; fi
}
case "${OSTYPE:-}" in msys* | cygwin*) T="$(cygpath -m "$T")" ;; esac # a path Python opens too
R="$T/repo"; W="$T/worktrees"; J="$W/two-into-staging"
export GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@t GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@t GIT_CONFIG_GLOBAL="$T/gitconfig"
printf '[core]\n\tautocrlf = false\n' > "$T/gitconfig" # the files are compared byte for byte
mkdir -p "$T/bin" "$R/.claude" "$R/src/migrations" "$R/ai/tasks"
# gh: every card has its PR into main unless $T/no-pr names it; what it is asked is kept
cat > "$T/bin/gh" <<SH
#!/usr/bin/env bash
echo "\$*" >> "$T/gh.log"
case "\$*" in
  "pr list --head merge/"*) [ ! -f "$T/open" ] || cat "$T/open" ;;
  "pr list --head "*) [ "\$4" = "\$(cat "$T/no-pr" 2>/dev/null)" ] || echo 7 ;;
  "pr create"*) echo https://example.test/pr/9 ;;
esac
SH
chmod +x "$T/bin/gh"; PATH="$(cd "$T/bin" && pwd):$PATH"; export PATH
git init -q --bare "$T/origin.git"; git -C "$R" init -q -b main; git -C "$R" remote add origin "$T/origin.git"
cat > "$R/.claude/task-flow.json" <<JSON
{"taskFile": "ai/tasks/<key>.md", "git": {"branchFrom": "origin/main", "worktree": "$W/<slug>", "prTo": ["staging", "main"]}}
JSON
cat > "$R/.claude/testing.json" <<JSON
{"joined": "echo test >> $T/tests.log; test ! -f $T/meanwhile || bash $T/meanwhile; test ! -f $T/red", "prepare": "echo ready >> $T/prepared.log", "envFiles": [".env"],
 "generated": {"paths": ["gen.txt"], "write": "cat src/*.txt > gen.txt"}}
JSON
echo .env > "$R/.gitignore"; echo KEY=1 > "$R/.env"
printf 'top\n\n\n  limit: 10,\nend\n' > "$R/count.ts"; echo a > "$R/src/a.txt"; cat "$R"/src/*.txt > "$R/gen.txt"; echo shared > "$R/shared.ts"
card() { mkdir -p "$R/ai/tasks" "$R/src/migrations"; printf '# %s — x\n\nBranch: %s\n\n## Done when\n1. [x] x\n' "$1" "$2" > "$R/ai/tasks/$1.md"; }
commit() { git -C "$R" add -A; git -C "$R" commit -qm "$1"; git -C "$R" push -q origin HEAD; }
commit start; git -C "$R" switch -qc staging; git -C "$R" push -q origin staging
raise() { python3 - "$R/count.ts" "$1" "$2" <<'PY'
import sys
p, reason, to = sys.argv[1:]; s = open(p).read(); open(p, "w").write(s.replace("  limit: 10,", "  // %s\n  limit: %s," % (reason, to)))
PY
}
# one: a later migration, the raised number; two: an earlier one, the same number, the shared file
git -C "$R" switch -qc feat/one main; card one feat/one; raise "one: two more" 12; echo b > "$R/src/b.txt"; cat "$R"/src/*.txt > "$R/gen.txt"
echo x > "$R/src/migrations/M20260202.ts"; commit one
git -C "$R" switch -qc feat/two main; card two feat/two; raise "two: three more" 13; echo c > "$R/src/c.txt"; cat "$R"/src/*.txt > "$R/gen.txt"
echo x > "$R/src/migrations/M20260101.ts"; echo two >> "$R/shared.ts"; commit two
# staging touched the shared file too, and main moved since staging last held it
git -C "$R" switch -q staging; sed -i.bak '1i\
staging
' "$R/shared.ts" 2>/dev/null; rm -f "$R/shared.ts.bak"; commit staging
git -C "$R" switch -q main; echo news > "$R/news.md"; commit news
j() { python3 "$S" staging feat/one feat/two --name=two "$@"; }

want 1 "it stops at the pair nobody read, the target counted" "nobody read the pair staging x feat/two" j
want 0 "the target holds the release branch first" "" git -C "$J" merge-base --is-ancestor origin/main HEAD
order="$(git -C "$J" log --first-parent --reverse --format=%s | grep "into merge/" | cut -d' ' -f2 | tr '\n' ' ')"
[[ "$order" == "main feat/two feat/one " ]] && ok || bad "migration order: $order"
[[ "$(sed -n '/limit/p' "$J/count.ts")" == "  limit: 15," && "$(grep -c '// one\|// two' "$J/count.ts")" == 2 ]] && ok || bad "both raises stay: $(cat "$J/count.ts")"
[[ "$(tr -d '\n' < "$J/gen.txt")" == abc ]] && ok || bad "the generated file is made again: $(cat "$J/gen.txt")"
[[ -f "$J/.env" && "$(wc -l < "$T/prepared.log")" -eq 1 ]] && ok || bad "the worktree is ready"
want 1 "no PR opens from it yet" "nobody read the pair" python3 "$S" check merge/two-into-staging
want 1 "a pair that is not there" "pair(s)" python3 "$S" read two 9 nothing
for n in 1 2 3; do (cd "$R" && python3 "$S" read two $n "nothing") >/dev/null 2>&1; done
want 0 "the same line again opens the PR" "ready, and not merged: https://example.test/pr/9" j
[[ "$(wc -l < "$T/tests.log")" -eq 1 ]] && ok || bad "a test that passed on this content ran again"
grep -q "M20260101.ts, M20260202.ts" "$T/gh.log" && ok || bad "the PR names the database changes"
want 0 "its PR may open" "" python3 "$S" check merge/two-into-staging
want 0 "the hours of each stage" "joined test: passed" python3 "$S" times two

# a fix pushed on one card: taken in, tested, and the pair it changed is read again
git -C "$R" switch -q feat/two; echo more >> "$R/shared.ts"; commit fix; touch "$T/red"
want 1 "a red test stops it" "the joined test is red" j
want 1 "and its PR" "has not passed on this content" python3 "$S" check merge/two-into-staging
rm "$T/red"; want 1 "a pair that changed is read again" "nobody read the pair staging x feat/two" j
want 1 "a card with no PR of its own" "nobody read" j
(cd "$R" && for n in 1 2 3; do python3 "$S" read two $n "nothing"; done) >/dev/null 2>&1
echo feat/one > "$T/no-pr"; want 1 "a card with no PR into the release branch" "feat/one has no pull request into main" j; rm "$T/no-pr"

# the target moves: beside the cards it changes nothing, in a file of theirs it is taken in first
git -C "$R" switch -q staging; echo z > "$R/other.md"; commit beside
want 0 "the target moved beside the cards" "ready, and not merged" j
# the pairs are read while the test runs, as the first line asks, and the PR that is open says what is so now
git -C "$R" switch -q feat/two; echo again >> "$R/shared.ts"; commit again
echo "cd '$R'; for n in 1 2 3; do python3 '$S' read two \$n 'read meanwhile'; done" > "$T/meanwhile"; echo https://example.test/pr/9 > "$T/open"
want 0 "a pair read while the test runs stays read" "ready, and not merged" j
grep -q "pr edit https://example.test/pr/9 --body Joined" "$T/gh.log" && grep -q "read meanwhile" "$T/gh.log" && ok || bad "the open PR tells the last join"
want 0 "and its hours are kept" "pairs read: 2 pair(s)" python3 "$S" times two
rm "$T/meanwhile"
# two meanings in one place are left for a reader
git -C "$R" switch -q staging; sed -i.bak 's/^two$/three/;s/^shared$/shared by staging/' "$R/shared.ts"; rm -f "$R/shared.ts.bak"; commit clash
want 1 "a conflict with two meanings" "two meanings met in" j
printf 'staging\nshared by staging\n||||||| 1a2b3c4\ntwo\nmore\nagain\n' > "$J/shared.ts"; git -C "$J" add shared.ts
want 1 "a mark of the merge left in a settled file" "a mark of the merge is still in" j
printf 'staging\nshared by staging\ntwo\nmore\nagain\n' > "$J/shared.ts"; git -C "$J" add shared.ts
want 1 "once settled it goes on, and the pair is read again" "nobody read the pair" j

# a card whose worktree is here passes its own check before it is joined, a fix pushed on it later too
git -C "$R" switch -q main; git -C "$R" worktree add -q -b feat/three "$W/three" main
python3 - "$R/.claude/testing.json" "$T" <<'PY'
import json, sys
p, t = sys.argv[1:]; d = json.load(open(p))
d.update(card=f"echo check >> {t}/card.log; test ! -f {t}/card-red", cardPassed=f"test -f {t}/card-passed"); json.dump(d, open(p, "w"))
PY
three() { echo "$1" >> "$W/three/three.md"; git -C "$W/three" add -A; git -C "$W/three" commit -qm "$1"; [ -n "${2:-}" ] || git -C "$W/three" push -q origin HEAD; }
k() { python3 "$S" staging feat/three --name=three; }
three first; touch "$T/card-red"
want 1 "a card red on its own check is not joined" "feat/three does not pass its own check" k
[[ ! -f "$W/three-into-staging/three.md" && "$(wc -l < "$T/card.log")" -eq 1 ]] && ok || bad "it was joined before its check"
rm "$T/card-red"; want 0 "once green it is" "ready, and not merged" k
want 0 "and its check is in the hours" "card's own check: feat/three: passed" python3 "$S" times three
touch "$T/card-passed"; three fix; want 0 "a check that passed on this commit is not run again" "ready, and not merged" k
[[ "$(wc -l < "$T/card.log")" -eq 2 ]] && ok || bad "the check ran again: $(wc -l < "$T/card.log")"
# a batch brought the card to the release branch under its own PR: the card needs none there
echo feat/three > "$T/no-pr"; want 1 "a card in no target needs its own PR" "feat/three has no pull request into main" k
git -C "$R" merge -q --ff-only feat/three; git -C "$R" push -q origin main
want 0 "a card the release branch holds needs none" "ready, and not merged" k; rm "$T/no-pr"
three pushed; git -C "$W/three" reset -q --keep HEAD~1; want 1 "a worktree behind what is pushed is not what is joined" "is not at what feat/three holds" k

# two red cards are told in one round
rm -f "$T/card-passed"; git -C "$W/three" merge -q --ff-only origin/feat/three; git -C "$R" worktree add -q -b feat/four "$W/four" main; echo 4 > "$W/four/four.md"; git -C "$W/four" add -A; git -C "$W/four" commit -qm four; git -C "$W/four" push -q origin HEAD; touch "$T/card-red"
both() { python3 "$S" staging feat/three feat/four --name=both 2>&1 | grep -c "does not pass its own check"; }
want 1 "every red card is told in one round" 2 both; rm "$T/card-red"

want 1 "a branch that is not pushed" "is not pushed" python3 "$S" staging feat/nowhere --name=other
# joined by hand
git -C "$R" switch -qc merge/hand-into-staging origin/staging; git -C "$R" merge -q origin/feat/one --no-edit >/dev/null; card two feat/two; git -C "$R" add -A; git -C "$R" commit -qm hand
want 1 "two cards joined by hand open no PR" "join-cards.py did not join them" python3 "$S" check merge/hand-into-staging
git -C "$R" switch -qc merge/one-into-staging origin/staging; git -C "$R" merge -q origin/feat/one --no-edit >/dev/null
want 0 "one card's own merge branch is no batch" "" python3 "$S" check merge/one-into-staging
want 0 "a branch that joins nothing" "" python3 "$S" check chore/any
cmp -s "$S" "$ROOT/templates/repo-baseline/.claude/scripts/join-cards.py" && ok || bad "join-cards.py: the project copy differs"
echo "join-cards: $pass passed, $fail failed"
[[ $fail -eq 0 ]]
