#!/usr/bin/env bash
# tests/task-file/run.sh — pins task-file.py: a task keeps ONE file in the project, from its plan
# to its end (templates/snippets/task-file.md).
#
#   1. path: ai/tasks/<key>.md by default; "taskFile" in .claude/task-flow.json moves it.
#   2. new writes the skeleton once, and never over a file that exists.
#   3. check: the skeleton fails on its placeholders; a full plan and a five-line small plan hold;
#      each missing piece fails alone (a section, a search behind a change, a check on a step, a
#      role in "By", a date on an answer, a kind-of sentence, a role and date in "Approved");
#      a pipe inside backticks or written \| stays in its table cell.
#   4. No person's name, email, phone number or key-shaped string: a committer's name, a name in
#      the machine's local list, and each of the others fail.
#   5. plan-commit: the plan stage writes only the file — another changed file, or a commit since
#      `from` that touched another path, refuses; a clean plan is one commit of the file alone.
#   6. tick: refuses uncommitted work and an earlier open step; a tick carries its time, the commit
#      and the proof, moves State to building, and is committed at once.
#   7. where: one line with the next step; the work after the last tick is named; a ticked commit
#      that is not in the branch exits 1.
#   8. skipped and redo: a skip carries its reason; redo reopens the step and writes the lesson.
#   9. check --stage=close: an open step, a missing What happened line, a rule sent to a file that
#      is not there, or a lesson of no known kind fails; the finished file holds.
#  10. index: one line per task from every branch, the newest version winning; lessons by kind,
#      a file named by two tasks marked repeated; neither page shows in git status.
#  13. record: the list's Actions, Gaps and What already exists join the file before Steps, once,
#      committed; uncommitted work or a list with none of them refuses; the copy passes
#      requirements-check.py --change-record, which judges an asked gap as the list does; the
#      Arabic Actions heading the checker reads is recorded too; the copy carries the list's start
#      date, and a list with none of the sections records nothing (exit 0).
#  11. The project copy and the global copy are byte-identical.
#  12. Control: a wrong expectation must fail.
#
# Usage:  bash tests/task-file/run.sh
# Exit:   0 every check holds · 1 any check failed.
set -uo pipefail
export LC_ALL=C.UTF-8 2>/dev/null || export LC_ALL=C
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
S="$ROOT/scripts/task-file.py"
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
pass=0; fail=0
ok()  { pass=$((pass+1)); }
bad() { fail=$((fail+1)); echo "FAIL: $*"; }
run() { python3 "$S" "$@" 2>&1; }
expect() { # expect <want-rc> <name> <grep or ''> -- <args…>
  local want="$1" name="$2" pat="$3"; shift 4
  local out rc; out="$(cd "$R" && run "$@")"; rc=$?
  if [[ $rc -ne $want ]]; then bad "$name: rc $rc, want $want — $out"; return; fi
  if [[ -n "$pat" ]] && ! grep -qE -- "$pat" <<<"$out"; then bad "$name: output lacks /$pat/ — $out"; return; fi
  ok
}
repo() { # a fresh repository, committed by a person whose name must never reach a task file
  R="$T/$1"; mkdir -p "$R"; git -C "$R" init -q -b main
  git -C "$R" config user.name "Sara Tester"; git -C "$R" config user.email "sara@example.com"
  git -C "$R" config commit.gpgsign false
  echo "one" > "$R/app.txt"; git -C "$R" add -A; git -C "$R" commit -qm start
}
plan() { # plan <file> <from-sha> [steps…]: a full plan that holds
  mkdir -p "$(dirname "$1")"
  { printf '%s\n' "# K1 — The sheet writes one quantity" "" "Card: https://trello.com/c/abc" "Size: full" \
      "State: planned" "Branch: fix/one-quantity" "Planned: 2026-12-19 from $2" "" \
      "## Asked" "The full sheet writes 1 | 1 | 1 for an offer of three pieces; it should write 3." "" \
      "## What it is" "The sheet's quantity is a kind of order total, differing only in being per line." "" \
      "## Questions" "| # | Question | Answer | By | On |" "|---|---|---|---|---|" \
      "| Q1 | Gather identical pieces? | yes | the product owner | 2026-12-07 |" "" \
      "## Changes" "| Where | Found by | What changes |" "|---|---|---|" \
      "| \`app.txt\` | \`grep -rn quantity\` | the sum of the pieces |" "" \
      "## Not changing" "- the column order" "" "## Risks" "- a formula that read 1 | 1 | 1" "" "## Steps"
    shift 2; if [[ $# -eq 0 ]]; then set -- "1. [ ] write the sum — check: \`grep 3 app.txt\`" \
      "2. [ ] gather the pieces — check: \`grep x3 app.txt\`" "3. [ ] the reporter's steps — check: the sheet shows 3"; fi
    printf '%s\n' "$@"; } > "$1"
}

before_lessons() { # before_lessons <file> <line…>: lines put above "## What we learned"
  local f="$1"; shift; printf '%s\n' "$@" > "$T/insert"
  awk -v ins="$T/insert" '/^## What we learned$/ { while ((getline l < ins) > 0) print l } { print }' "$f" > "$f.new" && mv "$f.new" "$f"
}
after_lessons() { # after_lessons <file> <line>: a lesson added under "## What we learned"
  awk -v l="$2" '{ print } /^## What we learned$/ { print l }' "$1" > "$1.new" && mv "$1.new" "$1"
}

# 1
repo p1
expect 0 "default path" "^ai/tasks/K1\.md$" -- path K1
mkdir -p "$R/.claude"; echo '{"taskFile": "ai/cards/<key>.md"}' > "$R/.claude/task-flow.json"
expect 0 "taskFile moves it" "^ai/cards/K1\.md$" -- path K1
# 2
repo p2
expect 0 "new writes the skeleton" "ai/tasks/K1.md" -- new K1 --title "One quantity" --card https://trello.com/c/abc
grep -qE '^Planned: [0-9-]+ from [0-9a-f]{7,}$' "$R/ai/tasks/K1.md" && ok || bad "skeleton has no Planned … from <sha>"
expect 1 "new never over a file" "exists" -- new K1 --title again
# 3
expect 1 "skeleton fails on its placeholders" "template's <action>" -- check ai/tasks/K1.md
expect 1 "skeleton fails on its empty sections" '"## Asked" is empty' -- check ai/tasks/K1.md
repo p3; SHA=$(git -C "$R" rev-parse --short HEAD); F="$R/ai/tasks/K1.md"
plan "$F" "$SHA"; expect 0 "a full plan holds" "holds" -- check ai/tasks/K1.md
printf '%s\n' "# K2 — Rename a label" "" "Size: small" "State: planned" "Planned: 2026-12-19 from $SHA" \
  "## Asked" "The button says Submit; it should say Save changes." "## Steps" \
  "1. [ ] rename it in both locales — check: \`grep 'Save changes' app.txt\`" > "$R/ai/tasks/K2.md"
expect 0 "a small plan of a few lines holds" "holds" -- check ai/tasks/K2.md
broken() { # broken <name> <grep> <sed expression>
  plan "$F" "$SHA"; sed -i.bak -e "$3" "$F" && rm -f "$F.bak"; expect 1 "$1" "$2" -- check ai/tasks/K1.md
}
broken "a missing section" 'no "## Risks"' '/^## Risks/,/^$/d'
broken "a change with no search" 'does not say the search' 's/| `grep -rn quantity` |/| |/'
broken "a step with no check" 'step 2 has no check' 's/^2\. \[ \] gather the pieces — check: .*/2. [ ] gather the pieces/'
broken "a name in By" '"By" says "Sara"' 's/| the product owner |/| Sara |/'
broken "an answer with no date" 'Q1 has no date' 's/| 2026-12-07 |/| soon |/'
broken "no kind-of sentence" 'kind of' 's/is a kind of order total/is the order total/'
broken "a tick with no proof" 'ticked without' 's/^1\. \[ \]/1. [x]/'
broken "a step out of order" 'out of order' 's/^3\. \[ \]/4. [ ]/'
broken "an approval with no role or date" '"Approved:" is not' 's/^Planned: \(.*\)$/Planned: \1\
Approved: yesterday/'
plan "$F" "$SHA"; sed -i.bak 's/| `grep -rn quantity` |/| `grep -rn "q || 1"` |/; s/| the sum of the pieces |/| 1 \\| 1 \\| 1 becomes 3 |/' "$F" && rm -f "$F.bak"
expect 0 "a pipe inside backticks, or written \\|, stays in its cell" "holds" -- check ai/tasks/K1.md
# 4
broken "a committer's name" "a person's name \(Sara\)" 's/^- the column order/- the column order, as Sara asked/'
broken "an email" 'an email address' 's/^- the column order/- the column order (ask lead@shop.test)/'
broken "a phone number" 'a phone number' 's/^- the column order/- the column order, customer 01012345678/'
KEY="gh""p_$(printf 'A%.0s' {1..24})"
broken "a key-shaped string" 'key-shaped' "s/^- the column order/- the column order $KEY/"
echo "Mona" > "$R/.git/info/task-file-names"
broken "a name in the local list" "a person's name \(Mona\)" 's/^- the column order/- the column order, per Mona/'
rm "$R/.git/info/task-file-names"
# 5
repo p5; SHA=$(git -C "$R" rev-parse --short HEAD); F="$R/ai/tasks/K1.md"; plan "$F" "$SHA"
echo "two" > "$R/app.txt"
expect 1 "plan-commit refuses another changed file" "also changed: app.txt" -- plan-commit ai/tasks/K1.md
git -C "$R" commit -qam "code before the plan"
expect 1 "plan-commit refuses a commit since from" "touched other paths before the plan: app.txt" -- plan-commit ai/tasks/K1.md
repo p5b; SHA=$(git -C "$R" rev-parse --short HEAD); F="$R/ai/tasks/K1.md"; plan "$F" "$SHA"
expect 0 "plan-commit commits the file alone" "plan committed" -- plan-commit ai/tasks/K1.md
[[ "$(git -C "$R" show --format= --name-only HEAD)" == "ai/tasks/K1.md" ]] && ok || bad "the plan commit holds another file"
# 6
echo "3" > "$R/app.txt"
expect 1 "tick refuses uncommitted work" "commit step 1's work first" -- tick ai/tasks/K1.md 1 --proof "3 written"
expect 1 "tick refuses an earlier open step" "before step 2 are still open" -- tick ai/tasks/K1.md 2 --proof x
git -C "$R" commit -qam "feat: write the sum"; CODE=$(git -C "$R" rev-parse --short HEAD)
expect 0 "tick" "1 of 3 steps done \(step 1: $CODE" -- tick ai/tasks/K1.md 1 --proof "grep found 3"
grep -qE "^1\. \[x\] write the sum — check: .* — done [0-9-]+ [0-9:]+ · $CODE · grep found 3$" "$F" && ok || bad "the tick line: $(grep '^1\.' "$F")"
grep -q '^State: building$' "$F" && ok || bad "State did not move to building"
[[ -z "$(git -C "$R" status --porcelain)" ]] && ok || bad "the tick was not committed: $(git -C "$R" status --porcelain)"
# 7
expect 0 "where" "^K1: 1 of 3 steps done .*; next: step 2 — gather the pieces$" -- where ai/tasks/K1.md
echo "3 x3" > "$R/app.txt"; git -C "$R" commit -qam "feat: gather"
expect 0 "where names the work after the last tick" "in hand: commit [0-9a-f]+ after the last tick \(app.txt\)" -- where ai/tasks/K1.md
echo "4 x3" > "$R/app.txt"
expect 0 "where names uncommitted work" "in hand: uncommitted app.txt" -- where ai/tasks/K1.md
git -C "$R" checkout -q app.txt
sed -i.bak "s/ · $CODE · / · deadbee · /" "$F" && rm -f "$F.bak"
expect 1 "where refuses a ticked commit not in the branch" "deadbee is not in this branch" -- where ai/tasks/K1.md
git -C "$R" checkout -q "ai/tasks/K1.md"
# 8
expect 0 "tick step 2" "2 of 3" -- tick ai/tasks/K1.md 2 --proof "x3 shown"
expect 0 "skip step 3" "3 of 3" -- tick ai/tasks/K1.md 3 --skipped "no running sheet here"
grep -qE '^3\. \[-\] .* — skipped [0-9-]+ [0-9:]+ · no running sheet here$' "$F" && ok || bad "the skip line: $(grep '^3\.' "$F")"
expect 0 "redo" "2 of 3 steps done" -- redo ai/tasks/K1.md 3 --why "the sheet was never opened"
grep -q '^- redone: step 3 — the sheet was never opened$' "$F" && ok || bad "redo wrote no lesson"
grep -qE '^3\. \[ \] the reporter.s steps — check: the sheet shows 3$' "$F" && ok || bad "redo did not reopen: $(grep '^3\.' "$F")"
expect 0 "tick step 3 again" "3 of 3" -- tick ai/tasks/K1.md 3 --proof "the sheet shows 3"
# 9
expect 1 "close: no What happened" 'no "Done:" line' -- check ai/tasks/K1.md --stage=close
sed -i.bak 's/^State: building$/State: done/' "$F" && rm -f "$F.bak"
before_lessons "$F" "## What happened" "Done: 2026-12-19" "For the user: the sheet's quantity sums the pieces" \
  "Differs from the plan: none" "Rules: an offer counts its pieces → \`app.txt\`" ""
expect 0 "close holds" "holds \(close\)" -- check ai/tasks/K1.md --stage=close
cp "$F" "$T/done.md"
sed -i.bak 's/→ `app.txt`/→ `rules\/missing.md`/' "$F" && rm -f "$F.bak"
expect 1 "close: a rule sent to a file not in the tree" "rules/missing.md" -- check ai/tasks/K1.md --stage=close
cp "$T/done.md" "$F"; after_lessons "$F" "- surprise: it rained"
expect 1 "close: a lesson of no known kind" "is not \"- <" -- check ai/tasks/K1.md --stage=close
cp "$T/done.md" "$F"; sed -i.bak 's/^3\. \[x\] \(.*\) — check: \(.*\) — done .*$/3. [ ] \1 — check: \2/' "$F" && rm -f "$F.bak"
expect 1 "close: an open step" "step\(s\) 3 still open" -- check ai/tasks/K1.md --stage=close
# 10
cp "$T/done.md" "$F"
after_lessons "$F" "- asked-though-written: was the column order fixed — answered in \`docs/sheets.md\` § 2"
git -C "$R" add -A; git -C "$R" commit -qm "docs(task): K1 done"
git -C "$R" checkout -qb fix/other
plan "$R/ai/tasks/K3.md" "$(git -C "$R" rev-parse --short HEAD)" "1. [ ] one step — check: \`true\`"
sed -i.bak 's/^# K1 —/# K3 —/; s/^State: planned/State: building/' "$R/ai/tasks/K3.md" && rm -f "$R/ai/tasks/K3.md.bak"
printf '%s\n' "" "## What we learned" "- asked-though-written: the order of columns — answered in \`docs/sheets.md\` § 2" >> "$R/ai/tasks/K3.md"
git -C "$R" add -A; git -C "$R" commit -qm "docs(task): plan K3"
git -C "$R" checkout -q main
expect 0 "index" "2 task\(s\)" -- index
grep -qE '^\| K1 \| The sheet writes one quantity \| 2026-12-19 \| done \| the sheet.s quantity sums the pieces \|' "$R/ai/tasks/_index.md" \
  && ok || bad "index line for K1: $(cat "$R/ai/tasks/_index.md")"
grep -qE '^\| K3 \| .* \| building \|' "$R/ai/tasks/_index.md" && ok || bad "a card on another branch is not in the index"
grep -qE '^- repeated: `docs/sheets.md` — 2 tasks \(K1, K3\)$' "$R/ai/tasks/_lessons.md" && ok || bad "repeated lesson not marked: $(cat "$R/ai/tasks/_lessons.md")"
[[ -z "$(git -C "$R" status --porcelain)" ]] && ok || bad "the generated pages show in git status: $(git -C "$R" status --porcelain)"
git -C "$R" checkout -q fix/other; sed -i.bak 's/^State: building/State: parked/' "$R/ai/tasks/K3.md" && rm -f "$R/ai/tasks/K3.md.bak"
sleep 1; git -C "$R" commit -qam "docs(task): K3 parked"; git -C "$R" checkout -q main
expect 0 "index again" "" -- index
grep -qE '^\| K3 \| .* \| parked \|' "$R/ai/tasks/_index.md" && ok || bad "the newest version did not win: $(grep K3 "$R/ai/tasks/_index.md")"
# 13 record: the list's Actions, Gaps and What already exists join the task file before Steps
repo p13; F="$R/ai/tasks/K1.md"; plan "$F" "$(git -C "$R" rev-parse --short HEAD)"; git -C "$R" add -A; git -C "$R" commit -qm plan
L="$T/list13.md"
printf '%s\n' "started: 2027-01-02" "## What it is" "x is a kind of y" "## Actions" "| Action | own order |" "|---|---|" \
  '| change the count | built app.txt:1 + "sums" |' "Left out: return — a return keeps the count" "" \
  "## Gaps" "none — the card says every case" "" "## What already exists" "| Group | How many | What happens to it |" "|---|---|---|" \
  "| open sheets | 12, counted 2027-01-02 | rewritten on the next export |" "" "## Requirements" "- R1 · § 1 · x · built app.txt:1 + t" > "$L"
echo "dirty" > "$R/app.txt"
expect 1 "record refuses uncommitted work" "commit the card's work first" -- record ai/tasks/K1.md --from "$L"
git -C "$R" checkout -q app.txt
expect 0 "record" "3 section\(s\) of the list recorded" -- record ai/tasks/K1.md --from "$L"
awk '/^## /{print $0}' "$F" | tr '\n' '|' | grep -q '## Risks|## Actions|## Gaps|## What already exists|## Steps|' && ok \
  || bad "the record is not before Steps: $(awk '/^## /' "$F" | tr '\n' '|')"
grep -q "^Left out: return" "$F" && ok || bad "the Left out line was not carried"
! grep -q "^## Requirements\|^## What it is$.*kind of y" "$F" && ok || bad "a section the record does not carry was copied"
[[ -z "$(git -C "$R" status --porcelain)" ]] && ok || bad "the record was not committed"
expect 0 "the file still holds" "holds" -- check ai/tasks/K1.md
out="$(python3 "$ROOT/scripts/requirements-check.py" "$F" --change-record 2>&1)" && ok || bad "requirements-check --change-record on the task file: $out"
expect 0 "record again" "recorded" -- record ai/tasks/K1.md --from "$L"
[[ "$(grep -c '^## Actions$' "$F")" == 1 ]] && ok || bad "a second record doubled the Actions section"
# the copy is judged as the list is: an asked gap is open in both, never "questions.md has no Q1" in the copy alone
L2="$T/list13c/requirements.md"; mkdir -p "$(dirname "$L2")"
printf '%s\n' "started: 2027-01-02" "## Actions" "none — a label" "## Gaps" "| # | Gap | Our proposal | State |" "|---|---|---|---|" \
  "| G1 | returns | keep the price | asked — Q1 |" "" "## What already exists" "none — no record changes" "## Requirements" "- R1 · x · built app.txt:1 + t" > "$L2"
printf '%s\n' "## Q1 · does a return keep the price?" "- second reader: open — nothing says (a reviewer)" > "$(dirname "$L2")/questions.md"
expect 0 "record a list with an asked gap" "recorded" -- record ai/tasks/K1.md --from "$L2"
lo="$(python3 "$ROOT/scripts/requirements-check.py" "$L2" 2>&1 | grep '^OPEN' | sed 's/ (.*//')"
co="$(python3 "$ROOT/scripts/requirements-check.py" "$F" --change-record 2>&1 | grep '^OPEN' | sed 's/ (.*//')"
[[ -n "$lo" && "$lo" == "$co" ]] && ok || bad "the list and its copy disagree on an asked gap — list: $lo — copy: $co"
# the checker's Arabic Actions heading is a record section too
printf '%s\n' "## الحركات" "| Action | own order |" "|---|---|" '| copy | built app.txt:1 + "t" |' "## Gaps" "none — nothing open" > "$T/list13d.md"
expect 0 "record the Actions section under its Arabic heading" "2 section" -- record ai/tasks/K1.md --from "$T/list13d.md"
grep -q "^## الحركات$" "$F" && ok || bad "the Arabic Actions heading was not recorded"
printf '%s\n' "## Requirements" "- R1 · x · built a.ts:1 + t" > "$T/list13b.md"
expect 0 "record from a list with none of the sections is a no-op" "nothing to record" -- record ai/tasks/K1.md --from "$T/list13b.md"
# a list started before the Gaps and What-already-exists rule: the copy carries its date and is judged by it
repo p14; F="$R/ai/tasks/K1.md"; plan "$F" "$(git -C "$R" rev-parse --short HEAD)"; git -C "$R" add -A; git -C "$R" commit -qm plan
printf '%s\n' "started: 2026-12-20" "## Actions" "| Action | own order |" "|---|---|" '| copy | built app.txt:1 + "t" |' "" "## Gaps" "- returns — keep the price" \
  "## Requirements" "- R1 · x · built app.txt:1 + t" > "$T/list14.md"
expect 0 "record an older list" "recorded" -- record ai/tasks/K1.md --from "$T/list14.md"
grep -q "^Started: 2026-12-20$" "$F" && ok || bad "the copy does not carry the list's start date"
out="$(python3 "$ROOT/scripts/requirements-check.py" "$F" --change-record 2>&1)" && ok || bad "the copy of a 12-20 list fails --change-record: $out"
# a list with no started: line is old: its copy says so, and is judged as old
printf '%s\n' "## Actions" "| Action | own order |" "|---|---|" '| copy | built app.txt:1 + "t" |' "" "## Gaps" "- returns — keep the price" \
  "## Requirements" "- R1 · x · built app.txt:1 + t" > "$T/list15.md"
expect 0 "record an undated list" "recorded" -- record ai/tasks/K1.md --from "$T/list15.md"
grep -q "^Started: undated$" "$F" && ok || bad "the copy of an undated list does not say it is undated"
out="$(python3 "$ROOT/scripts/requirements-check.py" "$F" --change-record 2>&1)" && ok || bad "the copy of an undated list fails --change-record: $out"
# 11
if cmp -s "$S" "$ROOT/templates/repo-baseline/.claude/scripts/task-file.py"; then ok; else bad "project copy differs from scripts/task-file.py"; fi
# 12 control
repo p12; plan "$R/ai/tasks/K1.md" "$(git -C "$R" rev-parse --short HEAD)" "1. [x] a tick with nothing behind it — check: \`true\`"
out="$(cd "$R" && run check ai/tasks/K1.md)"; rc=$?
if [[ $rc -eq 0 ]]; then bad "control: a tick with no proof held"; else ok; fi

echo "task-file: $pass passed, $fail failed"
[[ $fail -eq 0 ]]
