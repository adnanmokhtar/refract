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
#  27. A card from a `fixLists` list needs a `returned:` line in its brief: what the record it came
#      back for shows, with a date, or why there is none; a card from another list needs none.
#  28. close with --record: a section the requirement list holds and the task file lacks is refused
#      until it is recorded; a returned card with an open pull request needs a `pr text:` date no
#      older than its return.
#  29. Before production: a file planned from 2026-12-23 on carries what the person settles before a
#      release, a table or "None: <why>"; a note with no number, no count, no proposal or an answer of
#      no known kind is refused at the close; an open or held one passes the close and stops
#      --stage=release; record keeps the section, report tells the notes that wait, new writes its heading.
#  20. askPolicy (templates/snippets/ask-policy.md): no setting is today's behaviour; planApproval
#      still reads; askPolicy wins; "ask me" at the end of a request asks more for that run, never
#      less; a bad value is a config error. --init writes the recommended policy into a new file
#      or beside a project's keys (its other text untouched), only with --apply, and keeps a
#      project's own askPolicy byte for byte.
#  21. report: end — close refuses a task file with no Decisions list, a question the run answered
#      itself that the list leaves out, a reviewer finding closed `decided` that it leaves out, a
#      row with no reason, a place not in the tree or an unknown verdict, and a record folder with
#      no decisions.md; `report --record` writes it and the close holds. report: none asks nothing.
#  22. midRun park: a question that appears mid-build parks only its step — the steps after it are
#      ticked as built; `report` names the question and what waits; the close refuses while it is
#      parked; a step parked on a question that is not there, or a parked question no step names,
#      is refused.
#  26. tierGates: human with no setting; brief reads; "ask me" keeps it human; another value is a
#      config error; under brief an /add-feature T3 record's close needs one `gate` decision naming H1,
#      H2, T3 and the reason, and a T2 record needs none.
#
# Usage:  bash tests/task-file/run.sh
# Exit:   0 every check holds · 1 any check failed.
set -uo pipefail
# Windows (Git Bash): Python ends its lines with CRLF, and `python3` is often the shop's empty stub beside a real `python`.
[[ ! ${OSTYPE:-} =~ ^(msys|cygwin) ]] || python3() {
  local p; p=$(type -P python3) || p=""
  case "$p" in "" | */WindowsApps/*) p=python ;; esac
  PYTHONUTF8=1 "$p" "$@" | tr -d '\r'; return "${PIPESTATUS[0]}"
}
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
# A sealed contract beside the work is the lock script's own file: it does not hold the tick.
mkdir -p "$R/.claude/locks" && echo '{}' > "$R/.claude/locks/run.json"
expect 0 "tick" "1 of 3 steps done \(step 1: $CODE" -- tick ai/tasks/K1.md 1 --proof "grep found 3"
rm -r "$R/.claude/locks"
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
# 20 askPolicy
policy_is() { # policy_is <name> <want JSON fragment…> -- <policy args…>
  local name="$1"; shift; local wants=()
  while [[ "$1" != "--" ]]; do wants+=("$1"); shift; done; shift
  local out; out="$(cd "$R" && run policy "$@")" || { bad "$name: exit $? — $out"; return; }
  for w in "${wants[@]}"; do grep -qF -- "$w" <<<"$out" || { bad "$name: lacks $w — $out"; return; }; done
  ok
}
repo p20
policy_is "no setting is today's behaviour" '"technical": "ask"' '"business": "ask"' '"plan": "approve"' \
  '"midRun": "ask"' '"report": "none"' '"source": "default: no askPolicy"' --
mkdir -p "$R/.claude"; echo '{"planApproval": "none"}' > "$R/.claude/task-flow.json"
policy_is "planApproval none still reads" '"plan": "no"' '"source": "planApproval"' --
printf '%s\n' '{"planApproval": "person", "askPolicy": {"technical": "decide", "plan": "no", "midRun": "park",' \
  '  "report": "end"}}' > "$R/.claude/task-flow.json"
policy_is "askPolicy wins over planApproval" '"technical": "decide"' '"plan": "no"' '"midRun": "park"' \
  '"report": "end"' '"business": "ask"' '"override": null' --
policy_is "ask me at the end asks more for this run" '"technical": "ask"' '"midRun": "ask"' '"plan": "approve"' \
  '"report": "end"' '"override": "ask"' -- --words "fix the order list, ask me"
policy_is "the example phrase in the person's language" '"override": "ask"' -- --words "fix the order list, اسألني"
policy_is "ask me mid-sentence asks: unclear reads as ask, the safe side" '"override": "ask"' \
  -- --words "the buyer should ask me about refunds today"
policy_is "--ask" '"midRun": "ask"' '"override": "ask"' -- --ask
echo '{"askPolicy": {"technical": "maybe"}}' > "$R/.claude/task-flow.json"
expect 2 "a bad value is a config error" 'askPolicy.technical is "maybe" — one of ask, decide' -- policy
echo '{"askPolicy": {"tecnical": "decide"}}' > "$R/.claude/task-flow.json"
expect 2 "an unknown field is a config error" "askPolicy.tecnical is not a field" -- policy
rm "$R/.claude/task-flow.json"
expect 0 "init without --apply writes nothing" "would write .claude/task-flow.json" -- policy --init
[[ ! -e "$R/.claude/task-flow.json" ]] && ok || bad "init without --apply wrote the file"
expect 0 "init --apply writes a new file" "write .claude/task-flow.json with the recommended" -- policy --init --apply
policy_is "the written policy is the recommended one" '"technical": "decide"' '"business": "ask"' \
  '"plan": "approve"' '"midRun": "park"' '"report": "end"' '"source": "askPolicy"' --
printf '%s\n' '{' '  "pickFrom": ["Fixing", "Approved"],' '  "review":   "Testing"' '}' > "$R/.claude/task-flow.json"
expect 0 "init --apply adds the key beside a project's own" "add to .claude/task-flow.json" -- policy --init --apply
head -3 "$R/.claude/task-flow.json" | cmp -s - <(printf '%s\n' '{' '  "pickFrom": ["Fixing", "Approved"],' '  "review":   "Testing",') \
  && ok || bad "init rewrote the project's own lines: $(head -4 "$R/.claude/task-flow.json")"
python3 -c 'import json,sys; f=json.load(open(sys.argv[1])); assert f["pickFrom"]==["Fixing","Approved"] and f["askPolicy"]["midRun"]=="park"' \
  "$R/.claude/task-flow.json" && ok || bad "the merged file does not hold both: $(cat "$R/.claude/task-flow.json")"
printf '%s\n' '{"review": "Testing",' ' "askPolicy": {"technical": "ask"}}' > "$R/.claude/task-flow.json"
cp "$R/.claude/task-flow.json" "$T/own.json"
expect 0 "init keeps a project's own askPolicy" 'kept — the project.s own: \{"technical": "ask"\}' -- policy --init --apply
cmp -s "$R/.claude/task-flow.json" "$T/own.json" && ok || bad "init touched a project's own askPolicy"
# 26 tierGates (ask-policy.md § 8): human by default; brief lets the approved brief and plan-critic take
#    H1/H2 at /add-feature T3, listed as one `gate` decision with the tier and its reason; --ask keeps them human
repo ptg; mkdir -p "$R/.claude"
policy_is "tierGates is human with no setting" '"tierGates": "human"' --
echo '{"askPolicy": {"plan": "no", "report": "end", "tierGates": "brief"}}' > "$R/.claude/task-flow.json"
policy_is "tierGates brief reads" '"tierGates": "brief"' '"plan": "no"' --
policy_is "ask me keeps T3's gates human for the run" '"tierGates": "human"' '"override": "ask"' -- --ask
policy_is "a look is asked about with no setting" '"design": "ask"' --
echo '{"askPolicy": {"design": "judges"}}' > "$R/.claude/task-flow.json"
policy_is "design judges reads" '"design": "judges"' --
policy_is "ask me asks about the look too" '"design": "ask"' -- --ask
echo '{"askPolicy": {"tierGates": "skip"}}' > "$R/.claude/task-flow.json"
expect 2 "tierGates takes human or brief" 'askPolicy.tierGates is "skip" — one of human, brief' -- policy
echo '{"askPolicy": {"plan": "no", "report": "end", "tierGates": "brief"}}' > "$R/.claude/task-flow.json"
git -C "$R" add -A; git -C "$R" commit -qm "policy"; SHA=$(git -C "$R" rev-parse --short HEAD); F="$R/ai/tasks/K1.md"
REC="$T/ptg-record"; mkdir -p "$REC"; echo '{"run_id": "RTG", "command": "add-feature", "tier": "T3"}' > "$REC/run.json"
plan "$F" "$SHA" "1. [x] write the sum — check: \`grep 3 app.txt\` — done 2026-12-21 10:00 · $SHA · 3 found"
sed -i.bak 's/^State: planned$/State: done/' "$F" && rm -f "$F.bak"
printf '%s\n' "" "## What happened" "Done: 2026-12-21" "For the user: the sheet sums the pieces" \
  "Differs from the plan: none" "Rules: none" "" "## What we learned" "None." >> "$F"
before_lessons "$F" "## Decisions" "None: every choice was the sibling's" ""
printf '| D1 |\n' > "$REC/decisions.md"
expect 1 "tierGates brief at T3: the gate row is required" "needs that \`gate\` row" -- check ai/tasks/K1.md --stage=close --record="$REC"
awk '/^## Decisions$/ { skip=1; next } skip && /^## / { skip=0 } !skip' "$F" > "$F.new" && mv "$F.new" "$F"
before_lessons "$F" "## Decisions" "| # | Decision | Kind | Why | Where | Verdict |" "|---|---|---|---|---|---|" \
  "| D1 | H1, H2 at T3 taken by the approved brief and plan-critic PASS | gate | T3 — risk-tier.py: money movement (refund) | \`app.txt\` | awaiting |" ""
expect 0 "tierGates brief at T3 with its gate row closes" "holds \(close\)" -- check ai/tasks/K1.md --stage=close --record="$REC"
echo '{"run_id": "RTG", "command": "add-feature", "tier": "T2"}' > "$REC/run.json"
echo '{"askPolicy": {"plan": "no", "tierGates": "brief"}}' > "$R/.claude/task-flow.json"
awk '/^## Decisions$/ { skip=1; next } skip && /^## / { skip=0 } !skip' "$F" > "$F.new" && mv "$F.new" "$F"
expect 0 "tierGates brief below T3 asks for no gate row" "holds \(close\)" -- check ai/tasks/K1.md --stage=close --record="$REC"
# 28 the close reads the record folder: the list's sections are in the file, an old pull request was read
close_is() { expect "$1" "$2" "$3" -- check ai/tasks/K1.md --stage=close --record="$REC"; }
printf '%s\n' "started: 2026-12-22" "" "## Places" "none — one place" "" "## Actions" "none — nothing changes" "" \
  "## Gaps in the card" "none — it says it all" "" "## What is already there" "none — nothing yet" > "$REC/requirements.md"
cp "$F" "$T/p28.md"
close_is 1 "a list whose record never reached the file" "does not hold the requirement list's Actions, Gaps in the card, What is already there"
printf '%s\n' "" "## Actions" "none — nothing changes" "" "## Gaps" "none — it says it all" >> "$F"
close_is 1 "a record with one section missing" "requirement list's What is already there"
printf '%s\n' "" "## What already exists" "none — nothing yet" >> "$F"
close_is 0 "a recorded list, under either wording of a section" "holds \(close\)"
cp "$T/p28.md" "$F"; printf '%s\n' "started: 2026-12-10" "## Places" "none — one place" > "$REC/requirements.md"
close_is 0 "a list with nothing to record" "holds \(close\)"
printf '%s\n' "started: 2026-12-22" "" "##  Actions" "none — nothing changes" "" "##	Gaps" "none — it says it all" > "$REC/requirements.md"
close_is 1 "headings with two spaces or a tab are read" "requirement list's Actions, Gaps:"
git -C "$R" add -A; git -C "$R" commit -qm "docs(task): before the record"
expect 0 "and what the close asks for, record writes" "2 section\(s\) of the list recorded" -- record ai/tasks/K1.md --from="$REC/requirements.md"
close_is 0 "so the close is never a dead end" "holds \(close\)"
cp "$T/p28.md" "$F"
rm "$REC/requirements.md"
pr() { printf '%s\n' "card · origin: Fixing · status: approved" "$@" > "$REC/brief.md"; }
pr "returned: 2026-12-19 · the row was made with one size" "branch: fix/one · pr: main #12"
close_is 1 "a returned card whose pull request nobody read again" "no .pr text:"
pr "returned: 2026-12-19 · the row was made with one size" "pr: main #12" "pr text: 2026-12-10 · as built"
close_is 1 "a pull request read before the card came back" "no .pr text:"
pr "returned: 2026-12-19 · the row was made with one size" "pr: https://github.com/o/r/pull/12" "pr text: 2026-12-22 · says what is built now"
close_is 0 "a returned card whose pull request says what is built" "holds \(close\)"
pr "returned: 2026-12-19 · the row was made with one size" "branch: fix/one"
close_is 0 "a returned card with no pull request yet" "holds \(close\)"
pr "returned: no — never tested" "pr: main #12"
close_is 0 "a card nobody sent back keeps its pull request" "holds \(close\)"
echo '{"fixLists": ["Fixing"], "askPolicy": {"plan": "no", "tierGates": "brief"}}' > "$R/.claude/task-flow.json"
pr "pr: main #12"
close_is 1 "a card from a fix list whose brief never says it came back" "no .returned:"
BACK="returned: 2026-12-19 · the row was made with one size"
pr "returned: 2026-12-01 · the first round" "$BACK" "pr: main #12" "pr text: 2026-12-05 · the first round"
close_is 1 "a card back twice is held to its last return" "from 2026-12-19 on"
pr "$BACK" "pr: main #12" "pr text: 2026-12-05 · the first round" "pr text: 2026-12-20 · the second"
close_is 0 "the last reading of the pull request counts" "holds \(close\)"
for line in "pr: #12 (main, merged 2026-12-15)" "pr: #11 + #12 (staging, merged)" "pr: #12 (staging, closed; reached it through #13)" \
            "pr: none yet, card #12" "pr: not opened (#12 is the plan's)" "pr: #12 (main, opened 2026-12-19)" \
            "pr: https://github.com/o/r/pull/12 (main, merged)"; do
  pr "$BACK" "$line"; close_is 0 "no old open pull request: $line" "holds \(close\)"
done
for line in "pr: #11 (staging, merged), #12 (main, open)" "pr: #12 (main, not merged)" "pr: #12 (main, open until #9 is merged)" "pr: #12 (main, opened 2026-12-07)" "PR: main #12" \
            "pr: https://gitlab.com/o/r/-/merge_requests/12" "pr: https://bitbucket.org/o/r/pull-requests/12" "pr: main !12"; do
  pr "$BACK" "$line"; close_is 1 "an old open pull request: $line" "no .pr text:"
done
rm "$REC/brief.md"
# 21 report: end — the Decisions list
repo p21; SHA=$(git -C "$R" rev-parse --short HEAD); F="$R/ai/tasks/K1.md"; REC="$T/p21-record"; mkdir -p "$REC"; echo '{"run_id": "R21"}' > "$REC/run.json"
mkdir -p "$R/.claude"; echo '{"askPolicy": {"technical": "decide", "midRun": "park", "report": "end"}}' > "$R/.claude/task-flow.json"
git -C "$R" add -A; git -C "$R" commit -qm "policy"
plan "$F" "$SHA" "1. [x] write the sum — check: \`grep 3 app.txt\` — done 2026-12-21 10:00 · $SHA · 3 found"
sed -i.bak 's/^State: planned$/State: done/' "$F" && rm -f "$F.bak"
printf '%s\n' "" "## What happened" "Done: 2026-12-21" "For the user: the sheet sums the pieces" \
  "Differs from the plan: none" "Rules: none" "" "## What we learned" "None." >> "$F"
expect 1 "close: report end needs a Decisions list" 'no "## Decisions" section' -- check ai/tasks/K1.md --stage=close
before_lessons "$F" "## Decisions" "None: every choice was the sibling's, word for word" ""
expect 0 "close: None with nothing decided holds" "holds \(close\)" -- check ai/tasks/K1.md --stage=close
cp "$F" "$T/p21-none.md"
sed -i.bak 's/^| Q1 | .*$/&\
| Q2 | Round the sum up or down? | down, as the sibling sheet does | the run | 2026-12-21 |/' "$F" && rm -f "$F.bak"
expect 1 "close: a question the run answered itself is a decision" 'Q2 was answered by the run and is not in "## Decisions"' \
  -- check ai/tasks/K1.md --stage=close
cp "$F" "$T/p21-q2.md"
decisions() { # decisions <row…>: the Decisions section, replaced
  cp "$T/p21-q2.md" "$F"
  awk '/^## Decisions$/ { skip=1; next } skip && /^## / { skip=0 } !skip' "$F" > "$F.new" && mv "$F.new" "$F"
  before_lessons "$F" "## Decisions" "| # | Decision | Kind | Why | Where | Verdict |" "|---|---|---|---|---|---|" "$@" ""
}
D1="| D1 | Q2: the sum rounds down | business | the sibling sheet rounds down (\`app.txt:1\`) | \`app.txt:1\` | awaiting |"
decisions "$D1"
expect 0 "close: the question listed holds" "holds \(close\)" -- check ai/tasks/K1.md --stage=close
decisions "| D1 | Q2: the sum rounds down | business | | \`app.txt:1\` | awaiting |"
expect 1 "close: a decision with no reason" "D1 does not say why" -- check ai/tasks/K1.md --stage=close
decisions "| D1 | Q2: the sum rounds down | business | the sibling | \`src/sum.ts:4\` | awaiting |"
expect 1 "close: a place not in the tree" 'D1 points at `src/sum.ts:4`, which is not in the tree' -- check ai/tasks/K1.md --stage=close
decisions "| D1 | Q2: the sum rounds down | taste | the sibling | none — nothing built | awaiting |"
expect 1 "close: an unknown kind" '"Kind" says "taste"' -- check ai/tasks/K1.md --stage=close
decisions "| D1 | Q2: the sum rounds down | business | the sibling | \`app.txt\` | fine by me |"
expect 1 "close: an unknown verdict" '"Verdict" says "fine by me"' -- check ai/tasks/K1.md --stage=close
decisions "${D1/awaiting/approved the product owner 2026-12-22 (in the chat)}"
expect 0 "close: an approved verdict holds" "holds \(close\)" -- check ai/tasks/K1.md --stage=close
printf '%s\n' "## code-reviewer" "- F1.1 · IMPORTANT · the total skipped a piece · fixed $SHA" \
  "- F1.2 · NIT · the helper repeats the sibling's rounding · decided — kept: the sibling rounds the same way" \
  "" "## test-reviewer" "- none" > "$REC/review.md"
decisions "$D1"
expect 1 "close: a reviewer finding closed as decided is a decision" "code-reviewer F1.2 was closed as decided" \
  -- check ai/tasks/K1.md --stage=close --record="$REC"
decisions "$D1" "| D2 | code-reviewer F1.2: the helper keeps the sibling's rounding | finding | one rounding in both sheets | \`app.txt\` | awaiting |"
expect 1 "close: the record folder needs its decisions.md" "decisions.md is missing" -- check ai/tasks/K1.md --stage=close --record="$REC"
expect 0 "report writes the one list" "^\| D2 \| code-reviewer F1.2" -- report ai/tasks/K1.md --record="$REC"
grep -q '^## Decided by the run — approve each, or send it back by its number$' "$REC/decisions.md" && ok \
  || bad "decisions.md is not the report: $(cat "$REC/decisions.md")"
expect 0 "close: the whole list holds" "holds \(close\)" -- check ai/tasks/K1.md --stage=close --record="$REC"
echo '{"askPolicy": {"report": "none"}}' > "$R/.claude/task-flow.json"
cp "$T/p21-q2.md" "$F"; awk '/^## Decisions$/ { skip=1; next } skip && /^## / { skip=0 } !skip' "$F" > "$F.new" && mv "$F.new" "$F"
expect 0 "report none: no list is asked for" "holds \(close\)" -- check ai/tasks/K1.md --stage=close
# 22 midRun park — a question mid-build parks its step, the rest is built
repo p22; SHA=$(git -C "$R" rev-parse --short HEAD); F="$R/ai/tasks/K1.md"
mkdir -p "$R/.claude"; echo '{"askPolicy": {"technical": "decide", "midRun": "park", "report": "end"}}' > "$R/.claude/task-flow.json"
git -C "$R" add -A; git -C "$R" commit -qm "policy"; plan "$F" "$SHA"
git -C "$R" add -A; git -C "$R" commit -qm "docs(task): plan K1"
echo "3" > "$R/app.txt"; git -C "$R" commit -qam "feat: write the sum"
expect 0 "park: step 1 built" "1 of 3" -- tick ai/tasks/K1.md 1 --proof "grep found 3"
sed -i.bak 's/^| Q1 | .*$/&\
| Q2 | Does a split order gather its pieces too? | parked — step 2 waits | the run | 2026-12-21 |/' "$F" && rm -f "$F.bak"
git -C "$R" commit -qam "docs(task): Q2 met mid-build"
expect 0 "park: the step the question changes" "2 of 3" -- tick ai/tasks/K1.md 2 --skipped "parked on Q2 — gathering waits on the split-order rule"
echo "3 sheet" > "$R/app.txt"; git -C "$R" commit -qam "feat: the sheet shows the sum"
expect 0 "park: the step after it is still built" "3 of 3" -- tick ai/tasks/K1.md 3 --proof "the sheet shows 3"
sed -i.bak 's/^State: building$/State: parked/' "$F" && rm -f "$F.bak"
printf '%s\n' "" "## Decisions" "None: the plan's own steps, nothing chosen beside them" >> "$F"
expect 0 "park: report names the question and what waits" \
  "^- Q2 · Does a split order gather its pieces too\? — waits: step 2 \(gather the pieces\)$" -- report ai/tasks/K1.md
expect 1 "park: the card does not close while Q2 is parked" "Q2 is still parked: the card is parked, not done" \
  -- check ai/tasks/K1.md --stage=close
cp "$F" "$T/p22.md"
sed -i.bak 's/parked on Q2 —/parked on Q9 —/' "$F" && rm -f "$F.bak"
expect 1 "park: a step parked on a question that is not there" "parked on Q9, which is not a row" -- report ai/tasks/K1.md
cp "$T/p22.md" "$F"; sed -i.bak 's/· parked on Q2 — gathering waits on the split-order rule$/· no sheet here/' "$F" && rm -f "$F.bak"
expect 1 "park: a parked question no step names" "Q2 is parked and no step says what waits" -- report ai/tasks/K1.md
# 23 review round: the close gate is not easy to pass, "don't ask me" asks nothing more
repo p23; SHA=$(git -C "$R" rev-parse --short HEAD); F="$R/ai/tasks/K1.md"; REC="$T/p23-record"; mkdir -p "$REC" "$R/ai/optimize"; echo '{"run_id": "R23"}' > "$REC/run.json"
mkdir -p "$R/.claude"; echo '{"askPolicy": {"technical": "decide", "midRun": "park", "report": "end"}}' > "$R/.claude/task-flow.json"
printf '%s\n' "## add-cache:GET /old" "Decision: option 1 — decided by the run (askPolicy) · \`add-cache:GET /old\`" > "$R/ai/optimize/decisions.md"
git -C "$R" add -A; git -C "$R" commit -qm "policy, and a store an older run wrote"; SHA=$(git -C "$R" rev-parse --short HEAD)
plan "$F" "$SHA" "1. [x] write the sum — check: \`grep 3 app.txt\` — done 2026-12-21 10:00 · $SHA · 3 found"
sed -i.bak 's/^State: planned$/State: done/' "$F" && rm -f "$F.bak"
printf '%s\n' "" "## What happened" "Done: 2026-12-21" "For the user: the sheet sums the pieces" \
  "Differs from the plan: none" "Rules: none" "" "## Decisions" "None: nothing chosen" "" "## What we learned" "None." >> "$F"
printf '%s\n' "# brief" "status: approved" > "$REC/brief.md"
expect 0 "report writes the record's list" "None: nothing chosen" -- report ai/tasks/K1.md --record="$REC"
expect 0 "an older run's store entry is not this task's" "holds \(close\)" -- check ai/tasks/K1.md --stage=close --record="$REC"
cp "$F" "$T/p23.md"
sed -i.bak 's/^None: nothing chosen$/None./' "$F" && rm -f "$F.bak"
expect 1 "None with no reason" 'says "None" with no reason' -- check ai/tasks/K1.md --stage=close
cp "$T/p23.md" "$F"; awk '/^None: nothing chosen$/ { print; print "| # | Decision | Kind | Why | Where | Verdict |"; print "|---|---|---|---|---|---|"; print "| D1 | rounds down | technical | the sibling | `app.txt` | awaiting |"; next } { print }' "$F" > "$F.new" && mv "$F.new" "$F"
expect 1 "None beside rows" 'says "None" and lists rows' -- check ai/tasks/K1.md --stage=close
cp "$T/p23.md" "$F"; sed -i.bak "s/^Planned: \(.*\)$/Planned: \1\\
Approved: the run (askPolicy: plan=no) 2026-12-21 (the brief)/" "$F" && rm -f "$F.bak"
expect 0 "an approval by the policy is a role and a date" "holds \(close\)" -- check ai/tasks/K1.md --stage=close
sed -i.bak "s/^Approved: .*/Approved: askPolicy 2026-12-21/" "$F" && rm -f "$F.bak"
expect 1 "an approval written as askPolicy alone" '"Approved:" is not' -- check ai/tasks/K1.md --stage=close
cp "$T/p23.md" "$F"; sed -i.bak 's/^| Q1 | .*$/&\
| Q2 | Round the sum up or down? | down | the run (askPolicy) | 2026-12-21 |/' "$F" && rm -f "$F.bak"
expect 1 'a "By" of "the run (askPolicy)" is still the run' "Q2 was answered by the run" -- check ai/tasks/K1.md --stage=close
cp "$T/p23.md" "$F"
echo "- Decision: an index — decided by the run (askPolicy) · \`add-index:order_items(order_id)\`" >> "$REC/brief.md"
expect 1 "a record folder's decided-by-the-run line must be listed" '`add-index:order_items\(order_id\)` was decided by the run' \
  -- check ai/tasks/K1.md --stage=close --record="$REC"
echo "Decision: option 2 — decided by the run (askPolicy) · \`split-module:src/orders\`" >> "$R/ai/optimize/decisions.md"
git -C "$R" commit -qam "a pick this task's run made"
expect 1 "a store line added since the plan must be listed" '`split-module:src/orders` was decided by the run' \
  -- check ai/tasks/K1.md --stage=close --record="$REC"
echo "Decision: option 3 — decided by the run (askPolicy)" >> "$R/ai/optimize/decisions.md"
expect 1 "a decided-by-the-run line with no key" "names no key in backticks" -- check ai/tasks/K1.md --stage=close --record="$REC"
git -C "$R" checkout -q ai/optimize/decisions.md
awk '/^None: nothing chosen$/ { print "| # | Decision | Kind | Why | Where | Verdict |"; print "|---|---|---|---|---|---|";
  print "| D1 | `add-index:order_items(order_id)` | technical | the measured plan | `app.txt` | awaiting |";
  print "| D2 | `split-module:src/orders` | technical | the cycle it breaks | `app.txt` | sent back — keep one module |"; next } { print }' "$F" > "$F.new" && mv "$F.new" "$F"
python3 "$S" report "$F" --record="$REC" >/dev/null 2>&1
expect 1 "a sent-back decision blocks the close" "D2 was sent back" -- check ai/tasks/K1.md --stage=close --record="$REC"
git -C "$R" add -A; git -C "$R" commit -qm "docs(task): D2 sent back"
sed -i.bak "s/| sent back — keep one module |/| sent back — keep one module · resolved deadbee |/" "$F" && rm -f "$F.bak"
expect 1 "a resolution that is not in the branch" "resolved by deadbee, which is not in this branch" -- check ai/tasks/K1.md --stage=close --record="$REC"
echo "one module" >> "$R/app.txt"; git -C "$R" commit -qam "fix: keep one module"
sed -i.bak "s/· resolved deadbee |/· resolved $(git -C "$R" rev-parse --short HEAD) |/" "$F" && rm -f "$F.bak"
expect 0 "every pick listed and the sent-back one resolved" "holds \(close\)" -- check ai/tasks/K1.md --stage=close --record="$REC"
for words in "don't ask me" "do not ask me" "please never ask first" "fix the list, ما تسألنيش" "متسألنيش" \
             "من غير ما تسأل" "بلاش اسألني"; do
  policy_is "no override: $words" '"override": null' -- --words "$words"
done
policy_is "ask me still asks" '"override": "ask"' -- --words "fix the list and ask me"
# the card path follows the policy (task.md's dispatch and close, execute-plan's Decide first rows)
TASK="$ROOT/templates/snippets/task-full.md"; EP="$ROOT/templates/repo-baseline/.claude/commands/execute-plan.md"
! grep -q "is not decided under that line" "$TASK" && grep -q 'held out and returned as `NEEDS_INPUT` (§ Parking) only under `technical: ask`' "$TASK" \
  && ok || bad "task.md's dispatch still holds every decision card a routed command raises"
! grep -q 'not even by its `Recommend:` line' "$EP" && grep -q 'under `technical: decide` a technical card takes its `Recommend:` line' "$EP" \
  && ok || bad "execute-plan still never resolves a Decide first row"
[[ -z "$(grep -n 'task-file.py check [^`]*--stage=close' "$TASK" | grep -v -- '--record=')" ]] \
  && ok || bad "task.md runs the close without --record: $(grep -n 'stage=close' "$TASK" | grep -v -- '--record=')"
# a call that builds more than one card opens a session for each unless told not to, and says which it did
grep -q "A call that builds more than one card opens a session for each" "$TASK" && grep -q '"sessionPerCard": false. and the call has no .--sessions' "$TASK" \
  && grep -q "the call says .--here." "$TASK" && grep -q "The run's first line says which it is, and why when it is here" "$TASK" \
  && ok || bad "task.md does not open a session per card by default, with its way out and its reason said"
[[ -z "$(grep -rnE "its own is sequential|runs cards sequentially|work the pick lists card by card" "$TASK" "$ROOT/docs" "$ROOT/README.md")" ]] \
  && ok || bad "a drain is still said to be sequential: $(grep -rnE "its own is sequential|runs cards sequentially|work the pick lists card by card" "$TASK" "$ROOT/docs" "$ROOT/README.md" | cut -c1-160)"
grep -q "This session is the card's own: build this one card here and open no session" "$TASK" && ok || bad "a card's own session is not told what it is, so several keys in its prompt can open sessions again"
grep -q "every .open. note of every card, whole" "$TASK" && grep -q "writes the answer on its row" "$TASK" && ok || bad "the dispatcher's one report leaves out the cards' notes before production, or who writes the answer"
grep -q "The default for more than one card" "$TASK" && ! grep -qi "asked once when a batch" "$TASK" && ok || bad "a batch still asks for its test word instead of testing once"
grep -q "goes into the file's .## Before production. the moment you find it" "$TASK" && grep -q "Every .open. note under .## Before production. is asked there, whole" "$TASK" \
  && ok || bad "task.md's dispatch or its finish report leaves out the notes before production"
# a target that may be production is asked under any policy, and db-audit says so outside its policy list
grep -q "connecting to, or running any statement on, a target that may be production" "$ROOT/templates/snippets/ask-policy.md" \
  && grep -q '^Always confirm `<host>/<db>` before connecting, whatever `askPolicy` says' "$ROOT/templates/packs/database/commands/db-audit.md" \
  && ok || bad "db-audit does not confirm its target under every askPolicy, or section 6 does not name it"
# 24 review round 2: a negation touches the phrase; another run's or a merged-in key is not this
#    task's; a resolution comes after the plan; a key is matched in backticks; --init needs no git
repo p24
for words in "if not sure, ask me" "لو مش فاهم اسألني" "لو مش متأكد اسأل" "و ما تنساش اسألني"; do
  policy_is "a negator not touching the phrase still asks: $words" '"override": "ask"' -- --words "$words"
done
for words in "no need to ask me" "you don't need to ask me"; do
  policy_is "no need to ask is no override: $words" '"override": null' -- --words "$words"
done
F="$R/ai/tasks/K1.md"; REC="$T/p24-record"; mkdir -p "$REC" "$R/ai/runs/R2" "$R/ai/runs/R1" "$R/ai/optimize"
mkdir -p "$R/.claude"; echo '{"askPolicy": {"technical": "decide", "midRun": "park", "report": "end"}}' > "$R/.claude/task-flow.json"
echo "Decision: x — decided by the run (askPolicy) · \`add-cache:GET /seed\`" > "$R/ai/optimize/decisions.md"
git -C "$R" add -A; git -C "$R" commit -qm "policy and a store"; SHA=$(git -C "$R" rev-parse --short HEAD)
git -C "$R" checkout -qb feat/k1
plan "$F" "$SHA" "1. [x] write the sum — check: \`grep 3 app.txt\` — done 2026-12-21 10:00 · $SHA · 3 found"
sed -i.bak 's/^State: planned$/State: done/' "$F" && rm -f "$F.bak"
printf '%s\n' "" "## What happened" "Done: 2026-12-21" "For the user: the sheet sums the pieces" \
  "Differs from the plan: none" "Rules: none" "" "## Decisions" "None: nothing chosen" "" "## What we learned" "None." >> "$F"
echo '{"run_id": "R1"}' > "$REC/run.json"
echo "Decision: y — decided by the run (askPolicy) · \`split-module:src/other\`" > "$R/ai/runs/R2/decisions.md"
git -C "$R" add -A; git -C "$R" commit -qm "docs(task): K1, and another run's folder"
python3 "$S" report "$F" --record="$REC" >/dev/null 2>&1
expect 0 "another run's key in ai/runs/<other>/ is not this task's" "holds \(close\)" -- check ai/tasks/K1.md --stage=close --record="$REC"
echo "Decision: z — decided by the run (askPolicy) · \`add-index:t(c)\`" > "$R/ai/runs/R1/decision.md"
expect 1 "this run's own folder is read" '`add-index:t\(c\)` was decided by the run' -- check ai/tasks/K1.md --stage=close --record="$REC"
rm "$R/ai/runs/R1/decision.md"
git -C "$R" checkout -q main
echo "Decision: w — decided by the run (askPolicy) · \`upgrade:react@19\`" >> "$R/ai/optimize/decisions.md"
git -C "$R" commit -qam "main: another card's pick"; git -C "$R" checkout -q feat/k1
git -C "$R" merge -q --no-edit main >/dev/null 2>&1
expect 0 "a store entry a merge of main brought in is not this task's" "holds \(close\)" -- check ai/tasks/K1.md --stage=close --record="$REC"
echo "Decision: v — decided by the run (askPolicy) · \`a\`" >> "$R/ai/optimize/decisions.md"
git -C "$R" commit -qam "this branch: a one-letter key"
awk '/^None: nothing chosen$/ { print "| # | Decision | Kind | Why | Where | Verdict |"; print "|---|---|---|---|---|---|";
  print "| D1 | a cache was added | technical | the measured plan | `app.txt` | sent back — keep it out |"; next } { print }' "$F" > "$F.new" && mv "$F.new" "$F"
python3 "$S" report "$F" --record="$REC" >/dev/null 2>&1
expect 1 "a key is matched in backticks, never as a substring" 'names `a` without backticks — name it as `a`' -- check ai/tasks/K1.md --stage=close --record="$REC"
sed -i.bak 's/| D1 | a cache was added |/| D1 | `a`: a cache was added |/' "$F" && rm -f "$F.bak"
python3 "$S" report "$F" --record="$REC" >/dev/null 2>&1
PLANC=$(git -C "$R" log -1 --format=%h -- ai/tasks/K1.md)
ROOT0=$(git -C "$R" rev-list --max-parents=0 HEAD | cut -c1-7)
sed -i.bak "s/| sent back — keep it out |/| sent back — keep it out · resolved $ROOT0 |/" "$F" && rm -f "$F.bak"
expect 1 "a send-back not yet committed cannot be resolved" "commit the sent-back verdict first" -- check ai/tasks/K1.md --stage=close --record="$REC"
sed -i.bak "s/ · resolved $ROOT0 |/ |/" "$F" && rm -f "$F.bak"
git -C "$R" add -A; git -C "$R" commit -qm "docs(task): D1 sent back"; WRITER=$(git -C "$R" rev-parse --short HEAD)
for old in "$ROOT0" "$PLANC" "$WRITER"; do
  sed -i.bak "s/| sent back — keep it out[^|]*|/| sent back — keep it out · resolved $old |/" "$F" && rm -f "$F.bak"
  expect 1 "a resolution before or at the send-back ($old)" "is not a commit made after the send-back" -- check ai/tasks/K1.md --stage=close --record="$REC"
done
git -C "$R" commit -qam "docs(task): only the task file"; ONLYTASK=$(git -C "$R" rev-parse --short HEAD)
sed -i.bak "s/| sent back — keep it out[^|]*|/| sent back — keep it out · resolved $ONLYTASK |/" "$F" && rm -f "$F.bak"
expect 1 "a resolution that changes only the task file" "changes nothing but the task file" -- check ai/tasks/K1.md --stage=close --record="$REC"
echo "no cache" >> "$R/app.txt"; git -C "$R" commit -qam "fix: keep the cache out"; AFTER=$(git -C "$R" rev-parse --short HEAD)
sed -i.bak "s/| sent back — keep it out[^|]*|/| sent back — keep it out · resolved $AFTER |/" "$F" && rm -f "$F.bak"
expect 0 "a resolution made after the send-back that changes the code" "holds \(close\)" -- check ai/tasks/K1.md --stage=close --record="$REC"
NOGIT="$T/p24-nogit"; mkdir -p "$NOGIT"
(cd "$T" && python3 "$S" policy --init --apply --repo="$NOGIT" >/dev/null 2>&1)
python3 -c 'import json,sys; sys.exit(0 if json.load(open(sys.argv[1]))["askPolicy"]["report"]=="end" else 1)' "$NOGIT/.claude/task-flow.json" 2>/dev/null \
  && ok || bad "policy --init --apply wrote nothing in a folder that is not a git repository"
# 25 review round 3: ask anywhere in the request; an untracked store counts only this run's or card's
#    lines; a record with no run id is refused
repo p25
for words in "ask me if unsure" "build it, ask me first" "ask me before you delete anything" "not now, ask me later" \
             "اسألني لو في حاجة" "ما تتردّدش تسألني" "لو احتجت حاجة يسألني"; do
  policy_is "ask anywhere in the request: $words" '"override": "ask"' -- --words "$words"
done
for words in "don't ask me" "no need to ask me" "never ask me again" "ما تسألني"; do
  policy_is "a touching negation is still no override: $words" '"override": null' -- --words "$words"
done
SHA=$(git -C "$R" rev-parse --short HEAD); F="$R/ai/tasks/K1.md"; REC="$T/p25-record"; mkdir -p "$REC" "$R/ai/optimize" "$R/.claude"
echo '{"askPolicy": {"technical": "decide", "midRun": "park", "report": "end"}}' > "$R/.claude/task-flow.json"
echo "ai/optimize/" > "$R/.gitignore"
echo "Decision: x — decided by the run (askPolicy) · \`old-pick\`" > "$R/ai/optimize/decisions.md"
git -C "$R" add -A; git -C "$R" commit -qm "policy; ai/optimize is ignored"; SHA=$(git -C "$R" rev-parse --short HEAD)
plan "$F" "$SHA" "1. [x] write the sum — check: \`grep 3 app.txt\` — done 2026-12-21 10:00 · $SHA · 3 found"
sed -i.bak 's/^State: planned$/State: done/' "$F" && rm -f "$F.bak"
printf '%s\n' "" "## What happened" "Done: 2026-12-21" "For the user: the sheet sums the pieces" \
  "Differs from the plan: none" "Rules: none" "" "## Decisions" "None: nothing chosen" "" "## What we learned" "None." >> "$F"
printf '%s\n' "# brief" "status: approved" > "$REC/brief.md"
expect 1 "a record with no run id is refused" "no run_id .* the run's own decisions cannot be read" -- check ai/tasks/K1.md --stage=close --record="$REC"
echo "run: R25" >> "$REC/brief.md"
python3 "$S" report "$F" --record="$REC" >/dev/null 2>&1
expect 0 "an ignored store's older entry is not demanded, and the skip is said" "skipped ai/optimize/decisions.md: not tracked" -- check ai/tasks/K1.md --stage=close --record="$REC"
echo "Decision: y — decided by the run (askPolicy) · run R25 · \`mine:x\`" >> "$R/ai/optimize/decisions.md"
expect 1 "an ignored store's line naming this run is demanded" '`mine:x` was decided by the run' -- check ai/tasks/K1.md --stage=close --record="$REC"
printf '%s\n' "Decision: x — decided by the run (askPolicy) · \`old-pick\`" \
  "Decision: z — decided by the run (askPolicy) · run \`R9\` · \`other:z\`" \
  "Decision: y — decided by the run (askPolicy) · run \`R25\` · \`mine:y\`" > "$R/ai/optimize/decisions.md"
expect 1 "this run's pick in the documented line format, in an ignored store, is demanded by its key" \
  '`mine:y` was decided by the run' -- check ai/tasks/K1.md --stage=close --record="$REC"
out="$(cd "$R" && run check ai/tasks/K1.md --stage=close --record="$REC")"
grep -q 'other:z' <<<"$out" && bad "another run's line in the documented format was demanded: $out" || ok
grep -q '`R25` was decided' <<<"$out" && bad "the run marker was read as the pick's key: $out" || ok
grep -qF '· run `<run_id>` · `<key>`' "$ROOT/templates/snippets/ask-policy.md" && grep -qF '· run `<run_id>` · `<key>`' "$ROOT/templates/snippets/decide-before-change.md" \
  && ok || bad "the documented store line does not name the run"
# 26 the brief, before it is shown or pushed
repo p26; mkdir -p "$R/.claude" "$R/ops-local/refine/K1"; B="$R/ops-local/refine/K1/brief.md"
echo '{"askPolicy": {"plan": "no"}}' > "$R/.claude/task-flow.json"
brief() { printf '%s\n' "card · origin: Approved · status: ${1}" "requirements: ${2:-steps}" "${3-second read: 2026-12-22 · 4 findings, every one closed}" "" "${4:-The button says Submit.}" > "$B"; }
brief approved; expect 0 "a read brief holds" "the brief holds" -- brief ops-local/refine/K1
brief "awaiting answers"; expect 0 "a brief waiting for answers holds" "the brief holds" -- brief ops-local/refine/K1
brief approved steps ""; expect 1 "a brief nobody else read" "no \`second read:" -- brief ops-local/refine/K1
brief approved steps "second read: 2026-12-22 · 4 findings, two open"; expect 1 "a finding left open" "no \`second read:" -- brief ops-local/refine/K1
brief "awaiting approval"; expect 1 "awaiting approval under plan: no" "awaiting approval. under askPolicy" -- brief ops-local/refine/K1
echo '{"askPolicy": {"plan": "approve"}}' > "$R/.claude/task-flow.json"
expect 0 "awaiting approval under plan: approve" "the brief holds" -- brief ops-local/refine/K1
brief approved list; expect 1 "a list the header names and nobody wrote" "no requirements.md" -- brief ops-local/refine/K1
brief "replaced by K9" list ""; expect 0 "a replaced brief needs no reading" "the brief holds" -- brief ops-local/refine/K1
brief approved steps "second read: 2026-12-22 · 0 findings, all closed" "Sara said yes."
expect 1 "a committer's name in a brief" "brief.md line 5: a person's name" -- brief ops-local/refine/K1
brief approved; echo "Inventory of the Vento shop" > "$R/ops-local/refine/K1/study.md"; echo "vento@2.6.0" > "$R/ops-local/refine/K1/run.txt"
expect 0 "a shop nobody listed, and a log, are not read as names" "the brief holds" -- brief ops-local/refine/K1
echo "Vento" > "$R/.git/info/task-file-names"
expect 1 "a listed shop in the card's other files, whole words only" "study.md line 1: a person's name \(Vento\)" -- brief ops-local/refine/K1
echo "Inventory, reinvented" > "$R/ops-local/refine/K1/study.md"; expect 0 "a listed name inside a word" "the brief holds" -- brief ops-local/refine/K1
# 27 a card the tester sent back
echo '{"fixLists": ["Fixing"]}' > "$R/.claude/task-flow.json"
back() { brief approved; sed -i.bak "s/origin: Approved/origin: ${2:-Fixing}/" "$B" && rm -f "$B.bak"; [[ -z "$1" ]] || echo "$1" >> "$B"; }
back "" Approved; expect 0 "a card from another list" "the brief holds" -- brief ops-local/refine/K1
back ""; expect 1 "a returned card with no read of its record" "no .returned:" -- brief ops-local/refine/K1
back "returned: 2026-12-19"; expect 1 "a return with nothing read" "no .returned:" -- brief ops-local/refine/K1
back "returned: 2026-12-19 · the product's row: made with one size, the store answered none"
expect 0 "a returned card whose record was read" "the brief holds" -- brief ops-local/refine/K1
back "returned: no — filed straight into the list, never tested"; expect 0 "a card nobody sent back" "the brief holds" -- brief ops-local/refine/K1
back "" fixing; expect 1 "the list's name in another case" "no .returned:" -- brief ops-local/refine/K1
for origin in "origin list: Fixing" "Origin: Fixing" "origin: Fixing (returned by QA)" "origin: \`Fixing\`" "\`origin\`: Fixing" \
              "origin: Approved (returned by QA 2026-12-21, now in Fixing)"; do
  brief approved; O="$origin" awk 'NR==1 { sub(/origin: Approved/, ENVIRON["O"]) } { print }' "$B" > "$B.new" && mv "$B.new" "$B"
  expect 1 "an origin as briefs write it: $origin" "no .returned:" -- brief ops-local/refine/K1
done
back "" "Approved (fixingredient)"; expect 0 "the list's name inside another word" "the brief holds" -- brief ops-local/refine/K1
for lists in true '"Fixing"' '["Fixing", 3]'; do
  echo "{\"fixLists\": $lists}" > "$R/.claude/task-flow.json"; back ""
  expect 2 "fixLists that is no list of names: $lists" "fixLists. is a list of list names" -- brief ops-local/refine/K1
done
rm "$B"; expect 1 "a folder with no brief" "no brief.md" -- brief ops-local/refine/K1
expect 2 "a brief that is not a folder" "not a card's folder" -- brief app.txt
# 29 what the person settles before production: a note stops the release, never the close
repo p29; mkdir -p "$R/.claude"; F="$R/ai/tasks/K1.md"; SHA=$(git -C "$R" rev-parse --short HEAD)
NOTE_HEAD='| # | What happens | Example | Reaches | Proposal | Answer |'
closed() { # closed <planned day> [line under "## Before production"…]: a finished small file, with the section when a line is given
  local day="$1"; shift; mkdir -p "$R/ai/tasks"
  { printf '%s\n' "# K1 — The sheet writes one quantity" "" "Size: small" "State: done" "Planned: $day from $SHA" "" \
      "## Asked" "The sheet should write 3." "" "## Steps" \
      "1. [x] write the sum — check: \`grep 3 app.txt\` — done 2026-12-23 10:00 · $SHA · it shows 3" ""
    if [[ $# -gt 0 ]]; then printf '%s\n' "## Before production" "$@" ""; fi
    printf '%s\n' "## What happened" "Done: 2026-12-23" "For the user: the sheet sums the pieces" "Differs from the plan: none" \
      "Rules: none" "" "## What we learned" "None."; } > "$F"
}
note() { # note <answer> [example] [reaches] [proposal] [number]: one row, whole unless a cell is given
  closed 2026-12-23 "$NOTE_HEAD" "|---|---|---|---|---|---|" \
    "| ${5-B1} | a saved total moves | ${2-an order of 3 pieces: 100 before, 300 after} | ${3-12 open orders, counted 2026-12-23} | ${4-tell the shops first} | $1 |"
}
at_close()   { expect "$1" "$2" "$3" -- check ai/tasks/K1.md --stage=close; }
at_release() { expect "$1" "$2" "$3" -- check ai/tasks/K1.md --stage=release; }
closed 2026-12-22; at_close 0 "a file planned before the rule needs no section" "holds \(close\)"
at_release 0 "nor at the release" "holds \(release\)"
closed 2026-12-23; at_close 1 "a file planned from the rule on needs the section" 'no "## Before production" section'
at_release 1 "nor does it pass the release without it" 'no "## Before production" section'
closed 2026-12-23 ""; at_close 1 "an empty section" '"## Before production" has no row'
closed 2026-12-23 "None: a label, no saved figure moves"; at_close 0 "none, with why" "holds \(close\)"
at_release 0 "none, at the release" "holds \(release\)"
closed 2026-12-23 "None:"; at_close 1 "none without why" "says none without saying why"
closed 2026-12-23 "None: a label only" "$NOTE_HEAD" "|---|---|---|---|---|---|" "| B1 | x | 1 | 2 | y | open |"
at_close 1 "a table and none" "a table and a \"None:\" line"
note open; at_close 0 "an open note does not stop the close" "holds \(close\)"
at_release 1 "an open note stops the release, told whole" "B1 waits for its answer: a saved total moves .*300 after.*12 open orders.*tell the shops first.*open"
note open "the total is higher"; at_close 1 "an example with no number" "B1 has no example with numbers"
note open "3 before, 1 after" "many orders"; at_close 1 "a reach nobody counted" "B1 does not count what it reaches"
note open "3 before, 1 after" "12 orders" ""; at_close 1 "no proposal" "B1 has no proposal"
note open "3 before, 1 after" "12 orders" "tell them" "1"; at_close 1 "a note with no number of its own" 'a note has no B<n>'
note "yes"; at_close 1 "an answer of no known kind" "B1's answer is not"
note ""; at_close 1 "no answer at all" "B1's answer is not"
note "go: take it (the owner 2026-12-24)"; at_close 0 "go, by a role with its day" "holds"; at_release 0 "go lets the release on" "holds \(release\)"
note "go: take it (the product owner 2026-12-24)"; at_release 0 "any role may answer" "holds \(release\)"
note "go: take it"; at_close 1 "go with no role and day" "B1's answer is not"
note "go: take it (Sara 2026-12-24)"; at_close 1 "go by a person's name" "a person's name \(Sara\)"
note "hold: the copy is reworded first (the owner 2026-12-24)"; at_close 0 "hold closes" "holds \(close\)"
at_release 1 "hold stops the release" "B1 waits for its answer"
note "fixed: \`app.txt\` keeps the old total"; at_release 0 "fixed, naming where" "holds \(release\)"
note "fixed: \`keepTotal\`"; at_close 1 "fixed by a symbol no file holds" 'B1 is fixed by `keepTotal`, which is not in the tree'
mkdir -p "$R/src/deep"; echo "class OrderTotals { keepTotal() {} }" > "$R/src/deep/totals.test.ts"
note "fixed: \`keepTotal\`"; at_release 0 "fixed, naming a symbol" "holds \(release\)"
note "fixed: \`OrderTotals.keepTotal\`"; at_release 0 "a dotted symbol is no file" "holds \(release\)"
note "fixed: \`totals.test.ts\`"; at_release 0 "a file by its bare name, wherever it is" "holds \(release\)"
note "fixed: \`src/deep/totals.test.ts:1\`"; at_release 0 "a path with its line" "holds \(release\)"
note "fixed: \`other.test.ts\`"; at_close 1 "a bare name nothing has" 'fixed by `other.test.ts`, which is not in the tree'
note "fixed: \`GET /orders\` keeps it"; at_release 0 "a phrase is not looked for" "holds \(release\)"
rm "$R/src/deep/totals.test.ts"
note "fixed: later"; at_close 1 "fixed, naming nothing" "B1 is fixed but names no"
note "fixed: \`src/gone.ts\`"; at_close 1 "fixed by a file that is not there" 'B1 is fixed by `src/gone.ts`, which is not in the tree'
# an open note is never passed over because of how it was written
ROW='a saved total moves | 100 before, 300 after | 12 orders | tell them'
closed 2026-12-23 "$NOTE_HEAD" "| B1 | $ROW | open |" "| B2 | $ROW | go: ok (the owner 2026-12-24) |"
at_close 0 "a table with no line under its head" "holds \(close\)"; at_release 1 "its first note is still read" "B1 waits for its answer"
closed 2026-12-23 "| B1 | $ROW | open |" "| B2 | $ROW | go: ok (the owner 2026-12-24) |"
at_release 1 "a table with no head" "B1 waits for its answer"
closed 2026-12-23 "$NOTE_HEAD" "|---|---|---|---|---|---|" "| B1 | $ROW | go: ok (the owner 2026-12-24) |" "| B1 | $ROW | open |"
at_close 1 "two notes of one number" "B1 is the number of two notes"
closed 2026-12-23 "None: only a label" "- B1 open: a saved total moves"; at_release 1 "a note outside the table" 'a note outside its table: "- B1 open'
closed 2026-12-19 "None: only a label"; sed -i.bak 's/^## Before production$/## Before production (1 open)/' "$F" && rm -f "$F.bak"
at_release 1 "another heading for it" '"## Before production \(1 open\)" is read as "## Before production" only'
closed 2026-12-23 "$NOTE_HEAD" "|---|---|---|---|---|---|" "| B1 | $ROW | open |" "" "## Before production" "None: only a label"
at_release 1 "the section written twice" 'a table and a "None:" line'
closed 2026-12-23 "None: internal"; at_close 0 "a reason of one word, as the project's own check reads it" "holds \(close\)"
note open "3 before, 1 after" "many, counted 2026-12-23"; at_close 1 "a day is not a count" "B1 does not count what it reaches"
note "go: take it (product owner 2026-12-24)"; at_close 1 "a role with no article is told what to write" '\(the <role> <date>\)'
note open; sed -i.bak 's/^Planned: 2026-12-23/Planned: 2026-12-19/; s/12 open orders, counted 2026-12-23/many orders/' "$F" && rm -f "$F.bak"
at_close 1 "an older file that has the section is held to it" "B1 does not count what it reaches"
printf '%s\n' "# K9 — a record written before there were task files" "" "## What it is" "a fix" > "$R/ai/tasks/K1.md"
at_release 0 "the release reads the notes alone, so an old record passes" "holds \(release\)"
# the notes are kept by record, told by report, and asked for by new
note open; git -C "$R" add -A; git -C "$R" commit -qm "the file"
expect 0 "record beside the notes" "recorded" -- record ai/tasks/K1.md --from "$T/list13.md"
[[ "$(grep -c '^| B1 | a saved total moves |' "$F")" == 1 ]] && ok || bad "record dropped the notes: $(cat "$F")"
at_close 0 "the file with its record and its notes holds" "holds \(close\)"
expect 0 "report tells the open note" "B1 · a saved total moves" -- report ai/tasks/K1.md
out="$(cd "$R" && run report ai/tasks/K1.md)"
for said in "300 after" "12 open orders" "tell the shops first"; do grep -qF "$said" <<<"$out" && ok || bad "report leaves out: $said — $out"; done
note "go: take it (the owner 2026-12-24)"; out="$(cd "$R" && run report ai/tasks/K1.md)"
! grep -q "a saved total moves" <<<"$out" && ok || bad "report still asks an answered note: $out"
rm "$F"; expect 0 "new" "K1.md" -- new K1 --title "One quantity"
grep -q '^## Before production$' "$F" && ok || bad "new writes no Before production section"
# 12 control
repo p12; plan "$R/ai/tasks/K1.md" "$(git -C "$R" rev-parse --short HEAD)" "1. [x] a tick with nothing behind it — check: \`true\`"
out="$(cd "$R" && run check ai/tasks/K1.md)"; rc=$?
if [[ $rc -eq 0 ]]; then bad "control: a tick with no proof held"; else ok; fi

echo "task-file: $pass passed, $fail failed"
[[ $fail -eq 0 ]]
