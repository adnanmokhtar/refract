#!/usr/bin/env bash
# card-file.py: a card's one file, from the page that tells how to write it (commands/task.md § 1).
# Each case is the whole file with one thing wrong; the file as the page shows it, filled in, holds.
set -uo pipefail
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
card medium none; section_out "Where it reaches"; want 1 "medium names every place" 'does not answer "Places:"'
card small none; section_out Plan; want 1 "small has its plan" "has no step"
card small none; edit "1. [x] sum the pieces" "1. [ ] sum the pieces"; want 1 "an open step" "step 1 of the plan is still open"
card small none; edit "1. [x] the total" "1. [ ] the total"; want 1 "an open line" "line 1 of Done when is still open"
card small none; edit "1. [x] the total counts every piece — \`src/total.test.ts\`" "1. [-] the total"; want 1 "a line dropped in silence" "not in this round"
card small none; edit "\`src/total.test.ts\`" "seen: the sheet shows 3"; want 0 "seen by a person is a proof" "it holds"
card small none; edit "src/total.test.ts" "src/gone.test.ts"; want 1 "a proof that is not there" "not in the tree"
card small none; edit " — \`src/total.test.ts\`" ""; want 1 "a line with no proof" "names no test"
card small none; edit "→ no (the product owner 2026-12-23)" ""; want 1 "an unanswered question" "has no answer"
card small none; edit "- code-reviewer: 2 found, 2 fixed" ""; want 1 "nobody read it" "code-reviewer"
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

## Review"; tried 1 "what the plan believes is no test" '"partial" of Tried names no test in backticks: "the frozen line, unchanged"'
edit "the frozen line, unchanged" "\`src/gone.test.ts\`"; tried 1 "a test that is not there" "not in the tree"
edit "src/gone.test.ts" "src/total.ts"; tried 1 "the code is not its test" "names no test"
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
rm "$R/.claude/task-flow.json"; git -C "$R" checkout -q -- ai 2>/dev/null || true
echo '{"card": "bash check.sh", "cardPassed": "[ -f passed ]"}' > "$R/.claude/testing.json"
runs 1 "a PR on a commit its own check never passed" "has not passed on this commit: run \`bash check.sh\`" python3 "$S" check "$F" --base=main
touch "$R/passed"; if (cd "$R" && python3 "$S" check "$F" --base=main) | grep -q "own check"; then bad "a card whose check passed"; else ok; fi
rm "$R/passed" "$R/.claude/testing.json"
fresh fix/paid; edit "Sensitive: none" "Sensitive: money — the total"; runs 1 "the branch's own card is found" "twice" python3 "$S" tried --branch
git -C "$R" switch -qc chore/no-card; echo more > "$R/src/c.ts"; git -C "$R" add src/c.ts
runs 0 "a branch with no card is let through" "" python3 "$S" ready --staged
runs 0 "and has nothing to try" "" python3 "$S" tried --branch

echo "card-file: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
