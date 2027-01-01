#!/usr/bin/env bash
# card-file.py: a card's one file, from the page that tells how to write it (commands/task.md § 1).
# Each case is the whole file with one thing wrong; the file as the page shows it, filled in, holds.
set -uo pipefail
# Windows (Git Bash): Python ends its lines with CRLF, and `python3` is often the shop's empty stub beside a real `python`.
[[ ! ${OSTYPE:-} =~ ^(msys|cygwin) ]] || python3() {
  local p; p=$(type -P python3) || p=""
  case "$p" in "" | */WindowsApps/*) p=python ;; esac
  PYTHONUTF8=1 "$p" "$@" | tr -d '\r'; return "${PIPESTATUS[0]}"
}
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
S="$ROOT/scripts/card-file.py"
T="$(mktemp -d)" # a few small files, left to the system's own cleaning
pass=0; fail=0
ok()  { pass=$((pass+1)); }
bad() { fail=$((fail+1)); echo "FAIL: $*"; }
R="$T/repo"; F="$R/ai/tasks/K1.md"
mkdir -p "$R/ai/tasks" "$R/src"
git -C "$R" init -q -b main; git -C "$R" config user.name "Sara Tester"; git -C "$R" config user.email "sara@example.com"
git -C "$R" config commit.gpgsign false
echo one > "$R/src/total.test.ts"; git -C "$R" add -A; git -C "$R" commit -qm start; git -C "$R" switch -qc fix/total

card() { # card <size> <sensitive>: a filled file that holds
  cat > "$F" <<MD
# K1 — The total counts every piece

Card: https://trello.com/c/abc
Size: $1 — one known place
Sensitive: $2
Branch: fix/total
Started: 2026-12-24 10:00

## Done when
1. [x] the total counts every piece — \`src/total.test.ts\`

## Where it reaches
- Places: the order page, the sheet
- Roles: the owner and the marketer
- Design file: none

## Before the code
- Home: the total is summed in \`src/total.ts\`; the page and the sheet read it there
- Cases: twice, edit → summed again; partial, return → the pieces kept; refused → 0
  cannot happen, a total is only read: copy, cancel, failed half way, two at once, old records, each kind, other country, not loaded
- Cost: one read, whatever the rows
- Access: the owner; another shop gets nothing
- Simplest: the sum the sheet has; nothing new
- Like: none

## Questions
- Q1 Count a returned piece? → no (the product owner 2026-12-23)

## Plan
1. [x] sum the pieces

## Review
- plan-critic: 1 found, 1 fixed
- code-reviewer: 2 found, 2 fixed

## Before production
None: no saved figure moves

## What happened
For the user: the total is right
Notes: none
Time: understand 5 · code 12 · after 8
Came back: no
MD
}
want() { # want <rc> <name> <text the output holds> [args…]
  local rc=0 out; out="$(python3 "$S" check "$F" "${@:4}" 2>&1)" || rc=$?
  if [[ $rc -eq $1 ]] && { [[ -z "$3" ]] || grep -qF -- "$3" <<<"$out"; }; then ok; else bad "$2: rc $rc — $out"; fi
}
edit() { python3 - "$F" "$1" "$2" <<'PY'
import sys
p, a, b = sys.argv[1:]; s = open(p).read(); assert a in s, a; open(p, "w").write(s.replace(a, b, 1))
PY
}
section_out() { python3 - "$F" "$1" <<'PY'
import re, sys
p, name = sys.argv[1:]; s = open(p).read(); open(p, "w").write(re.sub(r"## %s\n.*?(?=\n## |\Z)" % re.escape(name), "", s, flags=re.S))
PY
}
commit() { git -C "$R" add -A; git -C "$R" commit -qm "$1"; }
for size in line small medium large; do card "$size" none; want 0 "a $size card holds" "it holds"; done
# a line is a few lines of file: no plan, no reach, no reader
card line none; for s in "Where it reaches" Questions Plan Review "Before production"; do section_out "$s"; done
want 0 "a line card needs only what it does and what happened" "it holds"
card small none; section_out "Where it reaches"; want 0 "a small card answers no reach" "it holds"
card small none; edit "- Home: the total" "- House: the total"; want 1 "small says where its rule lives" 'does not answer "Home:"'
card small none; edit "- Cost: one read, whatever the rows" ""; edit "copy, cancel, " ""; want 0 "a small card answers two lines, its own cases" "it holds"
for q in Home Cases Cost Access Simplest Like; do card medium none; edit "- $q:" "- Other:"; want 1 "medium answers $q" "does not answer \"$q:\""; done
card medium none; edit "copy, cancel, " ""; want 1 "a case left out is named" "for: copy, cancel"
card medium none; edit "- plan-critic: 1 found, 1 fixed" ""; want 1 "a medium plan is read first" "plan-critic"
# a card started with the shape before these questions keeps it
card medium none; section_out "Before the code"; edit "- Design file: none" "- Design file: none
- Second action: editing the count twice"; edit "- plan-critic: 1 found, 1 fixed" ""; want 0 "an older card in its own shape" "it holds"
edit "Started: 2026-12-24" "Started: 2026-12-27"; want 1 "not a new one" 'does not answer "Home:"'
# from 2026-12-29 every card but a line says what it is for, and what a specialist would change
for size in small medium; do
  card "$size" none; edit "Started: 2026-12-24" "Started: 2026-12-29"; want 1 "a $size card says its goal" 'does not answer "Goal:"'
  edit "- Home: the total" "- Goal: the owner pays each marketer the right total
- Better: as asked
- Home: the total"; want 1 "a bare \"as asked\" is no answer" 'does not answer "Better:"'
  edit "- Better: as asked" "- Better: the sheet sums the same total, so it is mended too"; want 0 "a $size card thought through" "it holds"
done
card medium none; section_out "Where it reaches"; want 1 "medium names every place" 'does not answer "Places:"'
card small none; section_out Plan; want 1 "small has its plan" "has no step"
card small none; edit "1. [x] sum the pieces" "1. [ ] sum the pieces"; want 1 "an open step" "step 1 of the plan is still open"
card small none; edit "1. [x] the total" "1. [ ] the total"; want 1 "an open line" "line 1 of Done when is still open"
card small none; edit "1. [x] the total counts every piece — \`src/total.test.ts\`" "1. [-] the total"; want 1 "a line dropped in silence" "not in this round"
card small none; edit "\`src/total.test.ts\`" "seen: the sheet shows 3"; want 0 "seen by a person is a proof" "it holds"
card small none; edit "src/total.test.ts" "src/gone.test.ts"; want 1 "a proof that is not there" "not in the tree"
card small none; edit " — \`src/total.test.ts\`" ""; want 1 "a line with no proof" "names no test"
card small none; edit "→ no (the product owner 2026-12-23)" ""; want 1 "an unanswered question" "has no answer"
card medium none; edit "- code-reviewer: 2 found, 2 fixed" ""; want 1 "nobody read it" "code-reviewer"
card small none; edit "- code-reviewer: 2 found, 2 fixed" ""
if python3 "$S" check "$F" | grep -q "code-reviewer"; then bad "a small card with nothing sensitive waits for no general reader"; else ok; fi
card large none; edit "- plan-critic: 1 found, 1 fixed" ""; want 1 "a large plan is read first" "plan-critic"
card small none; edit "Size: small — one known place" "Size: small"; want 1 "the size says why" '"Size:"'
card small "money — the total of an order"; want 1 "a money figure has its reader" "domain-model-auditor"
edit "- code-reviewer: 2 found, 2 fixed" "- code-reviewer: 2 found, 2 fixed
- domain-model-auditor: 0 found, 0 fixed"; want 0 "and one is enough: the card stays small" "it holds"
# what happens to a figure of money after it is made is tried before the reviewers read it
tried() { # tried <rc> <name> <text>
  local rc=0 out; out="$(python3 "$S" tried "$F" 2>&1)" || rc=$?
  if [[ $rc -eq $1 ]] && grep -qF -- "$3" <<<"$out"; then ok; else bad "$2: rc $rc — $out"; fi
}
card large "money — the total of an order"; tried 0 "a card started before the rule" "ready for its reviewers"
edit "Started: 2026-12-24" "Started: 2026-12-27"; tried 1 "no later case is tried" "or why it cannot happen: twice, edit, copy, partial, cancel, return, old records"
want 1 "and the PR waits for it too" '"## Tried" does not name'
edit "## Review" "## Tried
- twice, edit, copy → \`src/total.test.ts\`
- partial, return → the frozen line, unchanged
- cancel, old records → cannot happen: a total is only read

## Review"; tried 1 "what the plan believes is no test" '"partial" of Tried names no path of a test file in backticks: "the frozen line, unchanged"'
edit "the frozen line, unchanged" "\`src/gone.test.ts\`"; tried 1 "a test that is not there" "not in the tree"
edit "src/gone.test.ts" "src/total.ts"; tried 1 "the code is not its test" "names no path of a test file"
edit "return → \`src/total.ts\`" "return → \`src/total.test.ts\`"; tried 0 "each case has its test" "ready for its reviewers"
mkdir -p "$R/.claude"; echo '{"tried": ["store re-send"]}' > "$R/.claude/task-flow.json"; tried 1 "the project's own case" "cannot happen: store re-send"; rm "$R/.claude/task-flow.json"
card large none; edit "Started: 2026-12-24" "Started: 2026-12-27"; tried 0 "a card that moves no money" "ready for its reviewers"
card small "a label on the wallet page"; want 1 "a sensitivity that is no kind" '"Sensitive:"'
card small none; section_out "Before production"; want 1 "what waits before production is said" "Before production"
card small none; edit "Time: understand 5 · code 12 · after 8" "Time:"; want 1 "the time is written" 'no "Time:" line'
card small none; edit "the total is right" "Sara sees the total"; want 1 "no person's name" "a person's name"
card small none; edit "the total is right" "<what changed>"; want 1 "no placeholder" "template's <what changed>"
# the branch says it: a migration is the schema whatever the file claims
mkdir -p "$R/src/migrations"; echo x > "$R/src/migrations/Migration1.ts"; git -C "$R" add src; git -C "$R" commit -qm m
card small none; want 1 "a migration makes the card sensitive" "Sensitive: schema" --base=main
# the page's own template has every header line and section the check asks for; what is left open is its values
awk '/^```markdown$/{f=1;next} /^```$/{f=0} f' "$ROOT/commands/task.md" > "$R/page.md"
said="$(python3 "$S" check "$R/page.md")"
if grep -q '^## Done when$' "$R/page.md" && grep -q '^OPEN ' <<<"$said" && ! grep -qE 'OPEN (no "[#B]|"Size|"Sensitive|"## (Plan|Where|What happened))' <<<"$said"; then ok; else bad "the page's template is not the shape the check knows: $said"; fi
if [[ $(wc -w < "$ROOT/commands/task.md") -le 1600 ]]; then ok; else bad "commands/task.md grew past 1600 words: it is the one page every card reads"; fi
if cmp -s "$S" "$ROOT/templates/repo-baseline/.claude/scripts/card-file.py"; then ok; else bad "card-file.py: the project copy differs"; fi
if cmp -s "$ROOT/templates/snippets/change-team.md" "$ROOT/templates/repo-baseline/.claude/templates/snippets/change-team.md"; then ok; else bad "change-team.md: the project copy differs"; fi
# ---- the order: understood, asked, planned, then built -------------------------------------------
# A branch of its own: the file is committed first, by itself, and a commit of code before that is refused.
runs() { # runs <rc> <name> <text> <command…>, from the repository
  local rc=0 out; out="$(cd "$R" && "${@:4}" 2>&1)" || rc=$?
  if [[ $rc -eq $1 ]] && { [[ -z "$3" ]] || grep -qF -- "$3" <<<"$out"; }; then ok; else bad "$2: rc $rc — $out"; fi
}
fresh() { # fresh <branch>: from main, the card's file written with its lines still open
  git -C "$R" add -A; git -C "$R" commit -qm wip; git -C "$R" switch -q main; git -C "$R" switch -qc "$1"
  mkdir -p "$R/ai/tasks"; card large none; edit "Branch: fix/total" "Branch: $1"; edit "Started: 2026-12-24" "Started: 2026-12-27"
  edit "1. [x] the total" "1. [ ] the total"; edit "1. [x] sum" "1. [ ] sum"; section_out "What happened"
}
fresh fix/order
runs 0 "an open line and an open step are ready to build" "ready to build" python3 "$S" ready "$F"
edit "- plan-critic: 1 found, 1 fixed" "- "; runs 1 "a large card has its critic before the code" "plan-critic" python3 "$S" ready "$F"
echo code > "$R/src/a.ts"; git -C "$R" add src/a.ts
runs 1 "code with the file uncommitted" "not committed yet" python3 "$S" ready --staged
git -C "$R" reset -q; git -C "$R" add ai; runs 0 "the file by itself" "" python3 "$S" ready --staged
git -C "$R" commit -qm plan; git -C "$R" add src/a.ts
runs 1 "code on a plan its critic has not read" "plan-critic" python3 "$S" ready --staged
git -C "$R" commit -qm code; runs 1 "the PR check sees the code came first" "the code came before the plan" python3 "$S" check "$F" --base=main
edit "Started:" "Built before its plan: half of it was there
Started:"; if (cd "$R" && python3 "$S" check "$F" --base=main) | grep -q "came before"; then bad "a card that says why"; else ok; fi
fresh fix/planned; commit plan; echo code > "$R/src/b.ts"; git -C "$R" add src/b.ts
runs 0 "code after the plan" "" python3 "$S" ready --staged; git -C "$R" commit -qm code
if (cd "$R" && python3 "$S" check "$F" --base=main) | grep -q "came before"; then bad "a planned card"; else ok; fi
runs 0 "the stages' hours come from git" "understand and plan 10:00" python3 "$S" times "$F" --base=main
# ---- the project's own commands: its rules on the files named, and the map of what a change touches
mkdir -p "$R/.claude"; card large none
echo '{"cases": ["the till"]}' > "$R/.claude/task-flow.json"; runs 1 "the project's own case" "for: the till" python3 "$S" ready "$F"
edit "twice, edit" "twice, the till, edit"; echo '{"rulesFor": "echo rules of", "touches": "bash map.sh"}' > "$R/.claude/testing.json"
echo 'for n in "$@"; do echo "- Door: POST $n"; done' > "$R/map.sh"
runs 1 "the rules of the files named are shown" "rules of src/total.test.ts src/total.ts" python3 "$S" ready "$F"
runs 1 "a large card names what it changes" "Asked:" python3 "$S" ready "$F"
edit "## Questions" "## What it touches
Asked: \`orders\`

## Questions"
runs 1 "the map is not run yet" "is empty" python3 "$S" ready "$F"
runs 0 "the map writes its lines" "answer each line" python3 "$S" touches "$F"
runs 1 "a line with no answer" 'does not answer (changed too, not affected and why, or Q<n>): "Door: POST orders' python3 "$S" ready "$F"
edit "- Door: POST orders → " "- Door: POST orders → changed too"; runs 0 "answered" "ready to build" python3 "$S" ready "$F"
edit "Asked: \`orders\`" "Asked: \`orders\` \`carts\`"; runs 0 "a second name" "answer each" python3 "$S" touches "$F"
if [[ $(grep -c "^- Door: POST orders → changed too$" "$F") = 1 && $(grep -c "^- Door:" "$F") = 2 ]]; then ok; else bad "an answer already written stays, once"; fi
# ---- before the code: the kind of work, from the files named, and what its reader will ask
echo '{"team": {"performance-reviewer": "total\\.ts$"}}' > "$R/.claude/testing.json"; card small none
runs 0 "the plan hears its reader's questions" "A read. performance-reviewer asks this after the code" python3 "$S" ready "$F"
if python3 "$S" ready "$F" | grep -q "A screen. "; then bad "a kind the files are not"; else ok; fi
edit "Started: 2026-12-24" "Started: 2027-01-02"
edit "- Cost: one read, whatever the rows
- Access: the owner; another shop gets nothing" "- Goal: the owner trusts the total he reads
- Better: as asked: the sheet has the sum already"
runs 1 "a small card with a read says what it costs" 'does not answer "Cost:": the files it names are of that kind' python3 "$S" ready "$F"
edit "- Goal:" "- Cost: thirty rows by their index, more with the days asked for
- Goal:"
runs 0 "answered" "ready to build" python3 "$S" ready "$F"
edit "Sensitive: none" "Sensitive: permission — who may open it"; runs 1 "a door says who may" 'does not answer "Access:"' python3 "$S" ready "$F"
card line none; if python3 "$S" ready "$F" | grep -q "performance-reviewer asks"; then bad "a line is asked nothing"; else ok; fi
# ---- a changed read is measured
measured() { (cd "$R" && python3 "$S" check "$F" --base=main) | grep -c -- '- measured: <read>' || true; }
echo '{"measure": {"files": "^src/b\\.ts$", "say": "bash measure.sh"}}' > "$R/.claude/testing.json"; card small none
[[ $(measured) = 0 ]] && ok || bad "an older card is not asked for a measure"
edit "Started: 2026-12-24" "Started: 2027-01-02"
[[ $(measured) = 1 ]] && ok || bad "a changed read with no measure"
edit "## Review" "## Review
- measured: looked fine"; [[ $(measured) = 1 ]] && ok || bad "words are no measure"
edit "- measured: looked fine" "- measured: GET /b: pages read 40 → 41"; [[ $(measured) = 0 ]] && ok || bad "measured"
edit "- measured: GET /b: pages read 40 → 41" "- measured: not needed: only a name changed"; [[ $(measured) = 0 ]] && ok || bad "not needed, and why"
card large none; echo '{"cases": ["the till"]}' > "$R/.claude/task-flow.json"
edit "twice, edit" "twice, the till, edit"; edit "## Questions" "## What it touches
Asked: \`orders\`
- Door: POST orders → changed too

## Questions"
# ---- after the code: what it really reaches, against what the card names
echo '{"reached": "bash reached.sh"}' > "$R/.claude/testing.json"
echo 'grep -q "Screen: reports →" "$2" || echo "- reports: Screen: the day report"' > "$R/reached.sh"
runs 0 "an older card is not asked for its tail" "holds" python3 "$S" check "$F" --base=main
edit "Started: 2026-12-24" "Started: 2026-12-29"
runs 1 "a part the code reaches and nobody said" "the code reaches a part the card does not name" python3 "$S" check "$F" --base=main
edit "- Door: POST orders → changed too" "- Door: POST orders → changed too
- Screen: reports → changed too"
runs 1 "changed too, with nothing to show" '"changed too" names no "line <n>"' python3 "$S" check "$F" --base=main
sed -i.bak 's/→ changed too$/→ changed too: line 1/' "$F"; rm -f "$F.bak"
if (cd "$R" && python3 "$S" check "$F" --base=main) | grep -qE "does not name|changed too"; then bad "every part answered with its line"; else ok; fi
echo 'echo "fatal: bad revision" >&2; exit 128' > "$R/reached.sh"
runs 1 "a map that fails is said, never read as nothing" "could not be read: fatal: bad revision" python3 "$S" check "$F" --base=main
# An editor's hooks run without the shell's PATH: the newest node of the person's version manager is found.
if [[ ! ${OSTYPE:-} =~ ^(msys|cygwin) ]]; then # Windows keeps node on the machine's own PATH
H=$(mktemp -d); for v in v9.1.0 v22.3.0; do mkdir -p "$H/.nvm/versions/node/$v/bin"
printf '#!/bin/sh\necho "- by %s: Screen: x"\n' "$v" > "$H/.nvm/versions/node/$v/bin/node"; chmod +x "$H/.nvm/versions/node/$v/bin/node"; done
echo '{"reached": "node reached.mjs"}' > "$R/.claude/testing.json"
mkdir "$H/bin"; for t in python3 git bash; do ln -s "$(command -v $t)" "$H/bin/$t"; done
runs 1 "node is found where the shell's PATH is not" "by v22.3.0" env HOME="$H" PATH="$H/bin:/usr/bin:/bin" python3 "$S" check "$F" --base=main
fi
rm "$R/.claude/testing.json" "$R/reached.sh"
rm "$R/.claude/task-flow.json"; git -C "$R" checkout -q -- ai 2>/dev/null || true
echo '{"card": "bash check.sh", "cardPassed": "[ -f passed ]"}' > "$R/.claude/testing.json"
runs 1 "a PR on a commit its own check never passed" "has not passed on this commit: run \`bash check.sh\`" python3 "$S" check "$F" --base=main
touch "$R/passed"; if (cd "$R" && python3 "$S" check "$F" --base=main) | grep -q "own check"; then bad "a card whose check passed"; else ok; fi
rm "$R/passed" "$R/.claude/testing.json"
fresh fix/paid; edit "Sensitive: none" "Sensitive: money — the total"; runs 1 "the branch's own card is found" "twice" python3 "$S" tried --branch
git -C "$R" switch -qc chore/no-card; echo more > "$R/src/c.ts"; git -C "$R" add src/c.ts
runs 0 "a branch with no card is let through" "" python3 "$S" ready --staged
runs 0 "and has nothing to try" "" python3 "$S" tried --branch

# ---- a choice made alone says what it costs if it was the wrong one
price() { (cd "$R" && python3 "$S" check "$F" 2>&1 || true) | grep -c "not its price" || true; }
fresh fix/chose; card small none; edit "Notes: none" "Notes: the older rows keep their name"
if [[ $(price) -eq 0 ]]; then ok; else bad "a card started before is not asked"; fi
edit "2026-12-24 10:00" "2027-01-02 10:00"
if [[ $(price) -eq 1 ]]; then ok; else bad "a choice with no price is told"; fi
edit "the older rows keep their name" "the older rows keep their name → if wrong: one script renames 40 rows"
if [[ $(price) -eq 0 ]]; then ok; else bad "a choice with its price holds"; fi

# ---- the time of a card is minutes, or why there are none
timed() { (cd "$R" && python3 "$S" check "$F" 2>&1 || true) | grep -c "holds no minutes" || true; }
fresh fix/timed; card small none; edit "Time: understand 5 · code 12 · after 8" "Time: from the start above; no person's time"
if [[ $(timed) -eq 0 ]]; then ok; else bad "a card started before is not asked for minutes"; fi
edit "2026-12-24 10:00" "2027-01-02 10:00"
if [[ $(timed) -eq 1 ]]; then ok; else bad "a time with no minutes is told"; fi
edit "from the start above; no person's time" "not recorded: another machine built it"
if [[ $(timed) -eq 0 ]]; then ok; else bad "minutes nobody has are said so"; fi

# ---- the team: who reads a change is what it touches, and the check asks each for its line
fresh fix/team; mkdir -p "$R/src/ui" "$R/src/api" "$R/.claude/agents"; card medium none
edit "2026-12-24 10:00" "2026-12-28 10:00"; commit plan
echo a > "$R/src/ui/Cart.tsx"; echo b > "$R/src/api/orders.queries.ts"; echo c > "$R/src/ui/Cart.test.tsx"; git -C "$R" add src; git -C "$R" commit -qm code
runs 0 "a screen has its two readers" "- ux-reviewer: 1 files: src/ui/Cart.tsx" python3 "$S" team "$F" --base=main
runs 0 "a query has its reader" "- performance-reviewer: 1 files: src/api/orders.queries.ts" python3 "$S" team "$F" --base=main
runs 0 "a reader is given its change in one file" "Their change: .claude/evidence/diffs/performance-reviewer.diff" python3 "$S" team "$F" --base=main
if grep -q '^+b$' "$R/.claude/evidence/diffs/performance-reviewer.diff" && ! grep -q Cart "$R/.claude/evidence/diffs/performance-reviewer.diff"; then ok; else bad "the file holds its own files' change and no other"; fi
if [ -z "$(git -C "$R" status --porcelain -- .claude/evidence)" ]; then ok; else bad "the change's file is never committed"; fi
runs 0 "somebody uses the product" "- app-tester: the product" python3 "$S" team "$F" --base=main
runs 0 "one not installed is said" "NOT INSTALLED" python3 "$S" team "$F" --base=main
runs 1 "a reader the project lacks is said" '"UNREVIEWED(ux-reviewer)"' python3 "$S" check "$F" --base=main
touch "$R/.claude/agents/ux-reviewer.md"; runs 1 "a reader left out in silence" 'no "- ux-reviewer: <n> found' python3 "$S" check "$F" --base=main
edit "- code-reviewer: 2" "- ux-reviewer: not sent, the 10 minutes ran out
- code-reviewer: 2"
runs 1 "a number in the line is no review" 'no "- ux-reviewer: <n> found' python3 "$S" check "$F" --base=main
edit "- ux-reviewer: not sent, the 10 minutes ran out" "- ux-reviewer: not needed: a renamed file"
if (cd "$R" && python3 "$S" check "$F" --base=main) | grep -q "ux-reviewer"; then bad "a reader left out with its reason"; else ok; fi
team_of() { (cd "$R" && python3 "$S" team --base=main "$@"); }
if team_of --size=small | grep -q "ui-reviewer\|performance"; then bad "a small change has a small team"; else ok; fi
if team_of --size=small --sensitive=money | grep "^- domain-model-auditor:" | grep -q "src/api/orders.queries.ts"; then ok; else bad "money has its reader at any size"; fi
if team_of --size=small --sensitive=money | grep -q "^- code-reviewer"; then bad "a small sensitive change has one reader of its code"; else ok; fi
if team_of --size=small --sensitive=money | grep -q "It is the only reader"; then ok; else bad "the one reader is told it is alone"; fi
if team_of --size=small | grep -q "Nobody else reads this code"; then ok; else bad "a small change is read again by who built it"; fi
if team_of --size=line | grep -q "nobody reads it"; then ok; else bad "a line has no team"; fi
if team_of --size=medium | grep -q "ui-reviewer"; then bad "on a medium change code-reviewer reads the screen's code"; else ok; fi
if team_of --size=large | grep -q "ui-reviewer"; then ok; else bad "a large change's screens have their own reader"; fi
if team_of --size=large | grep "code-reviewer:" | grep -q "Cart.tsx"; then bad "on a large change a file has one reader"; else ok; fi
echo '{"team": {"performance-reviewer": "/ui/"}}' > "$R/.claude/testing.json"
if team_of --size=medium | grep -q "performance-reviewer: 1 files: src/ui/Cart.tsx"; then ok; else bad "the project says where its files live"; fi
echo '{"app": "up", "team": {"app-tester": "^src/"}}' > "$R/.claude/testing.json"
echo d > "$R/src/total.ts"; git -C "$R" add src; git -C "$R" commit -qm total
if team_of --size=large | grep "code-reviewer:" | grep -q "src/total.ts"; then ok; else bad "the tester's files still have a reader on a large change"; fi
rm "$R/.claude/testing.json"
if team_of --size=line --sensitive=money | grep -q "domain-model-auditor"; then ok; else bad "a line of money has its reader"; fi
runs 2 "a size nobody knows" "not a size or a kind: huge" python3 "$S" team --size=huge --base=main
runs 2 "a kind nobody knows" "not a size or a kind: cash" python3 "$S" team --size=small --sensitive=cash --base=main
if team_of --size=Small --sensitive=Money | grep -q "domain-model-auditor"; then ok; else bad "capitals say the same"; fi
runs 1 "a base that is not there" "no file changed since nope" python3 "$S" team "$F" --base=nope
echo e > "$R/src/api/late.queries.ts"
if team_of --size=medium | grep "performance-reviewer" | grep -q "late.queries.ts"; then ok; else bad "with no card, what is not committed counts"; fi
mkdir -p "$R/migrations" "$R/src/auth"; echo m > "$R/migrations/1.ts"; echo g > "$R/src/auth/sign-in.ts"; echo t > "$R/src/test-connection.use-case.ts"
git -C "$R" add src migrations; git -C "$R" commit -qm more
if team_of --size=small --sensitive=schema | grep "schema-reviewer" | grep -q "migrations/1.ts"; then ok; else bad "a small schema change shows its migration"; fi
if team_of --size=medium | grep "security-auditor" | grep -q "src/auth/sign-in.ts"; then ok; else bad "a file of the sign-in folder has the security reader"; fi
mkdir -p "$R/src/outbox"; echo q > "$R/src/outbox/relay.ts"; echo w > "$R/src/pay.webhook.ts"; echo v > "$R/src/ui/WebhookList.tsx"
if team_of --size=medium | grep "^- resilience-reviewer: 2 files" | grep "src/outbox/relay.ts" | grep -q "src/pay.webhook.ts"; then ok; else bad "a queue and a webhook have the reader of failure paths, a screen named after one has not"; fi
if team_of --size=small | grep -q "resilience-reviewer"; then bad "a small change has no reader of failure paths"; else ok; fi
rm -r "$R/src/outbox"; rm "$R/src/pay.webhook.ts" "$R/src/ui/WebhookList.tsx"
if team_of --size=large | grep "test-reviewer" | grep -q "use-case"; then bad "code whose name opens with test is code"; else ok; fi
git -C "$R" switch -qc fix/gone; git -C "$R" rm -q src/auth/sign-in.ts; git -C "$R" commit -qm gone
if (cd "$R" && python3 "$S" team --size=medium --base=fix/team) | grep "security-auditor" | grep -q "sign-in.ts (deleted)"; then ok; else bad "a deleted guard is read"; fi
git -C "$R" switch -q fix/team
edit "Sensitive: none" "Sensitive: money, permission — the total and who sees it"
runs 0 "two kinds before one dash" "- domain-model-auditor" python3 "$S" team "$F" --base=main
runs 0 "both of them" "- security-auditor" python3 "$S" team "$F" --base=main
git -C "$R" commit -qam "the card"
# Work asked for in plain words: no card and no size, the branch says both.
reads() { git -C "$R" switch -qc "fix/plain-$1" main; mkdir -p "$R/$(dirname "$2")"; seq "$3" > "$R/$2"; git -C "$R" add "$2"; git -C "$R" commit -qm plain
  if team_of | grep -q "$4"; then ok; else bad "$5"; fi; git -C "$R" switch -q fix/team; }
reads line src/label.ts 3 "Read as line, nothing sensitive" "three lines of one file are a line"
reads figure src/wallet/fee.ts 3 "if a figure can come out different" "a line in a money file asks whether its figure moves"
reads small src/order.ts 40 "Nobody else reads this code" "a small change in plain words is read again by who built it"
reads money src/wallet/balance.ts 40 "^- domain-model-auditor" "a wallet's file is money"
reads tool .claude/skills/pricing-scan/scripts/scan.ts 40 "Read as small, nothing sensitive" "a tool's own folder is nobody's money"
reads schema db/migrations/2.ts 40 "^- schema-reviewer" "a migration is a change of the schema"
git -C "$R" switch -qc fix/plain-wide main; for i in 1 2 3 4 5 6 7 8 9 10 11; do echo x > "$R/src/part$i.ts"; done
if team_of | grep -q "Read as medium"; then ok; else bad "what is not committed counts in the size"; fi
rm "$R"/src/part*.ts; git -C "$R" switch -q fix/team

# What the change says counts beside where it is: a contact newly shown, a figure newly read; one only moved does not.
says() { git -C "$R" switch -qC "fix/said" main; echo "$2" > "$R/src/list.ts"; git -C "$R" add src; git -C "$R" commit -qm before; git -C "$R" branch -f was
  echo "$3" > "$R/src/list.ts"; if (cd "$R" && python3 "$S" team --base=was) | grep -q "$4"; then ok; else bad "$1"; fi; git -C "$R" switch -qf fix/team; }
says "a phone newly shown is a matter of access" "const row = { name: r.name };" "const row = { name: r.name, phone: r.customerPhone };" "^- security-auditor"
says "a figure newly read is money" "const row = [r.name];" "const row = [r.name, chargedShippingCents];" "^- domain-model-auditor"
says "a figure that was there is not" "const row = [r.totalCents];" "const row = [r.totalCents, r.name];" "nothing sensitive"
says "a comment is no figure" "const row = 1;" "// the totalCents is elsewhere" "nothing sensitive"

# ---- unread: a session that wrote a sensitive change and sent nobody hears it once
git -C "$R" switch -qC fix/unread main; echo 'export const q = r.customerPhone;' > "$R/src/contact.ts"; touch "$R/.claude/agents/security-auditor.md"; T="$R/../said.jsonl"
said() { printf '{"message":{"content":[{"type":"tool_use","name":"%s","input":%s}]}}\n' "$1" "$2" >> "$T"; }
left() { (cd "$R" && python3 "$S" unread --base=main --transcript="$T"); }
: > "$T"; said Read '{"file_path":"src/contact.ts"}'
if [ -z "$(left)" ]; then ok; else bad "another session's work asks nothing of this one"; fi
said Edit '{"file_path":"src/contact.ts"}'
if [[ "$(left)" == *"- security-auditor: src/contact.ts"* ]]; then ok; else bad "the specialist nobody sent is named"; fi
said Agent '{"subagent_type":"security-auditor"}'
if [ -z "$(left)" ]; then ok; else bad "a specialist sent is not asked for again"; fi
: > "$T"; said Bash '{"command":"python3 - <<E\nopen(\"src/contact.ts\",\"w\").write(x)\nE"}'
if [[ "$(left)" == *security-auditor* ]]; then ok; else bad "a file written by a command counts"; fi
git -C "$R" clean -qf src; git -C "$R" switch -qf fix/team

# Somebody uses it: a change above a line, of a product that opens, whatever built it.
git -C "$R" switch -qC fix/unused main; seq 40 > "$R/src/list.ts"; echo '{"app": "up"}' > "$R/.claude/testing.json"; touch "$R/.claude/agents/app-tester.md"
: > "$T"; said Write '{"file_path":"src/list.ts"}'
if [[ "$(left)" == *"nobody has used it"*"- app-tester: the product, as its user"*"Not finished building"* ]]; then ok; else bad "a change nobody used is said: $(left)"; fi
said Agent '{"subagent_type":"exploratory-tester"}'; if [ -z "$(left)" ]; then ok; else bad "a tester sent is not asked for again"; fi
: > "$T"; said Write '{"file_path":"src/list.ts"}'; git -C "$R" add src/list.ts; git -C "$R" commit -qm list
if [[ "$(left)" == *app-tester* && "$(left)" != *"Not finished"* ]]; then ok; else bad "committed, it is asked as a finished change"; fi
echo '{}' > "$R/.claude/testing.json"; if [ -z "$(left)" ]; then ok; else bad "no app and no screen: nothing to open"; fi
mkdir -p "$R/ai"; echo rules > "$R/ai/business-rules.md"; echo '{"app": "up"}' > "$R/.claude/testing.json"
if [[ "$(left)" == *"written in \`ai/business-rules.md\`"* ]]; then ok; else bad "the rules file is named"; fi
rm "$R/.claude/testing.json" "$R/ai/business-rules.md"; git -C "$R" switch -qf fix/team

# ---- the tester closes a card, and a changed rule is written where it is read
fresh fix/walked; card small none; edit "2026-12-24 10:00" "2026-12-30 10:00"; edit "- Home:" "- Goal: the owner trusts the total he reads
- Better: nothing better than the sum the sheet has
- Home:"; commit plan
mkdir -p "$R/src/ui"; echo a > "$R/src/ui/Total.tsx"; git -C "$R" add src; git -C "$R" commit -qm code; mkdir -p "$R/.claude/agents"; touch "$R/.claude/agents/ux-reviewer.md" "$R/.claude/agents/app-tester.md"
edit "- code-reviewer: 2" "- ux-reviewer: 0 found, 0 fixed
- app-tester: not needed: small
- code-reviewer: 2"
runs 1 "a screen nobody used" "it changes a screen (src/ui/Total.tsx)" python3 "$S" check "$F" --base=main
edit "- app-tester: not needed: small" "- app-tester: 1 found, 1 fixed"
runs 1 "a walk with no length" 'does not say "walked <n> of <n>"' python3 "$S" check "$F" --base=main
edit "- app-tester: 1 found, 1 fixed" "- app-tester: 1 found, 1 fixed, walked 9 of 11: the print and the phone not reached"
quiet() { if (cd "$R" && python3 "$S" check "$F" --base=main) | grep -q "$2"; then bad "$1"; else ok; fi; }
quiet "a walk with its length holds" "app-tester"
quiet "a project with no rules file is asked nothing" "Rules:"
mkdir -p "$R/ai"; echo rules > "$R/ai/business-rules.md"
runs 1 "what became of the rules is said" 'has no "Rules:" line' python3 "$S" check "$F" --base=main
edit "Came back: no" "Came back: no
Rules: none"
runs 1 "none with no reason" "does not say why" python3 "$S" check "$F" --base=main
edit "Rules: none" "Rules: a returned piece is out of the total"
runs 1 "a rule changed and not written" "did not change on this branch" python3 "$S" check "$F" --base=main
git -C "$R" add ai/business-rules.md; git -C "$R" commit -qm rules
quiet "a rule written in the change holds" "Rules"
edit "Rules: a returned piece is out of the total" "Rules: none changed: the total only shows what was wrong"
quiet "none with its reason holds" "Rules"

# ---- an answer a person gave is a rule of the business: written with the rules, or said why it is none
sed -i.bak 's/^Started: .*/Started: 2027-01-01 10:00/' "$F"; rm -f "$F.bak"
runs 1 "an answer that changed no rule" 'answered by a person (Q1)' python3 "$S" check "$F" --base=main
edit "only shows what was wrong" "only shows what was wrong, Q1 is this order alone"
quiet "an answer said to be no rule holds" "answered by a person"
edit "only shows what was wrong, Q1 is this order alone" "only shows what was wrong"
edit "(the product owner 2026-12-23)" "(settled from the card)"
quiet "a question settled from the files asks nothing" "answered by a person"

# ---- a card that came back says what now keeps it from coming back
edit "Came back: no" "Came back: 1 — the marketer's page had no reason"
runs 1 "a return that leaves nothing behind" 'does not say what now holds it' python3 "$S" check "$F" --base=main
edit "had no reason" "had no reason → \`src/gone.test.ts\`"
runs 1 "a return held by a test that is not there" "src/gone.test.ts, which is not in the tree" python3 "$S" check "$F" --base=main
edit "\`src/gone.test.ts\`" "nothing lasting: a slip of one line, no other place has it"
quiet "a return with its reason holds" "Came back"
edit "Came back: 1 — the marketer's page had no reason → nothing lasting: a slip of one line, no other place has it" "Came back: no"

# ---- a rule that names a changed file is read beside the change, and a new rule names its file
git -C "$R" add -A; git -C "$R" commit -qm wip; git -C "$R" switch -q main; mkdir -p "$R/ai" "$R/src"
printf '# Rules\n\n- A guest pays before he leaves —\n  `src/stay.ts` held by `src/stay.test.ts`.\n- A bird sings — `src/bird.ts`.\n' > "$R/ai/business-rules.md"
echo 1 > "$R/src/stay.ts"; echo 1 > "$R/src/bird.ts"; echo 1 > "$R/src/stay.test.ts"; git -C "$R" add ai/business-rules.md src; git -C "$R" commit -qm "rules"
fresh fix/stands; card small none; edit "2026-12-24 10:00" "2027-01-01 10:00"; edit "Came back: no" "Came back: no
Rules: none changed: Q1 was written before, only the wording moved"; commit plan
echo 2 > "$R/src/stay.ts"; git -C "$R" add src; git -C "$R" commit -qm code
runs 0 "the reader is told the rule left as it was" "line 3: A guest pays" python3 "$S" team "$F" --base=main
runs 1 "a rule nobody read beside its change" 'end "Rules:" with "1 still true"' python3 "$S" check "$F" --base=main
edit "only the wording moved" "only the wording moved, 1 still true"
git -C "$R" switch -qc fix/its-test main; echo 2 > "$R/src/stay.test.ts"; git -C "$R" commit -qam "its test alone"
runs 0 "a rule whose test changed is read too" "line 3: A guest pays" python3 "$S" team --base=main
git -C "$R" switch -q fix/stands
quiet "a rule that was read holds" "still true"
printf -- '- A cat sleeps.\n- A dog barks, no code.\n- A cow eats — `src/gone.ts`.\n' >> "$R/ai/business-rules.md"; git -C "$R" add ai; git -C "$R" commit -qm "new rules"
runs 1 "a new rule names its file" "business-rules.md:6 names no file" python3 "$S" check "$F" --base=main
runs 1 "a new rule names a file that is there" "business-rules.md:8 gone: src/gone.ts" python3 "$S" check "$F" --base=main
quiet "a rule no code decides says so" "business-rules.md:7"
printf '# Rules\n\n- A guest pays as he comes — `src/stay.ts` held by `src/stay.test.ts`.\n- A bird sings — `src/bird.ts`.\n' > "$R/ai/business-rules.md"; git -C "$R" add ai; git -C "$R" commit -qm "mended"
edit "none changed: Q1 was written before, only the wording moved, 1 still true" "a guest pays as he comes"
quiet "a rule mended in the change is not asked again" "still true"
edit "- Home:" "- Home: \`src/stay.ts\`,"
git -C "$R" rm -q src/bird.ts; git -C "$R" commit -qm "no bird"
runs 1 "a rule whose file this change took away" "gone: src/bird.ts" python3 "$S" check "$F" --base=main
runs 1 "the plan is told the rules on the files it names" "line 3: A guest pays as he comes" python3 "$S" ready "$F"
git -C "$R" add -A; git -C "$R" commit -qm wip; git -C "$R" switch -q main; git -C "$R" rm -q ai/business-rules.md; git -C "$R" commit -qm "no rules"

# ---- a door beside the usual one: named by the project, met by a file or by a changed line
fresh fix/door; mkdir -p "$R/.claude"; card small none; edit "2026-12-24 10:00" "2026-12-31 10:00"; commit plan
echo "go('/')" > "$R/src/leave.ts"; git -C "$R" add src; git -C "$R" commit -qm code
echo '{"alsoWalk": {"own domain": {"say": "open it as own.test", "files": "/auth/", "lines": "go\\("}}}' > "$R/.claude/testing.json"
runs 0 "a changed line names the other door" "- own domain: open it as own.test" python3 "$S" team "$F" --base=main
runs 1 "a door nobody opened" 'no "- own domain: walked <n> of <n>"' python3 "$S" check "$F" --base=main
edit "- code-reviewer: 2" "- own domain: walked 3 of 3
- code-reviewer: 2"
quiet "a door that was walked holds" "own domain"
edit "- own domain: walked 3 of 3" "- own domain: not needed: the page has no address of its own"
quiet "a door left out with its reason holds" "own domain"
edit "- own domain: not needed: the page has no address of its own" "- own domain: fine"
runs 1 "a word is no walk" 'no "- own domain: walked' python3 "$S" check "$F" --base=main
echo '{"alsoWalk": {"own domain": {"say": "x", "files": "/auth/"}}}' > "$R/.claude/testing.json"
if (cd "$R" && python3 "$S" team "$F" --base=main) | grep -q "own domain"; then bad "a change that cannot break there is asked nothing"; else ok; fi

# ---- what a person said once: it speaks from the card's words before the code, from the change after it
echo '{"leaving": {"do": "say goodbye in both languages", "asks": "leave the page|دخول", "lines": "go\\("}}' > "$R/.claude/remember.json"
runs 0 "a changed line wakes what was said" "- leaving: say goodbye in both languages" python3 "$S" team "$F" --base=main
runs 1 "what was said is not answered" 'no "- leaving: <what was done' python3 "$S" check "$F" --base=main
edit "- own domain: fine" "- leaving: both languages say it"
quiet "what was said is answered" "leaving: <"
echo '{"leaving": {"do": "say goodbye in both languages", "files": "/auth/"}}' > "$R/.claude/remember.json"
quiet "what this change does not touch is not asked" "leaving: <"
echo '{"leaving": {"do": "say goodbye in both languages", "asks": "small|line"}}' > "$R/.claude/remember.json"
out="$(cd "$R" && python3 "$S" ready "$F")"; [[ "$out" == *"- leaving: say goodbye"* ]] && ok || bad "the card's words wake it before the code"

echo "card-file: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
