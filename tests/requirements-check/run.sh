#!/usr/bin/env bash
# tests/requirements-check/run.sh — pins requirements-check.py: a card closes against its
# requirement list (study-before-build.md § 6), never against the build's own account.
#
#   1. No requirements.md in the record folder → PASS (a small card), exit 0.
#   2. Every line closed (built with file:line, question, skipped approved by name) → exit 0,
#      and the question line is printed under "Not in this round".
#   3. Each open shape fails alone, exit 1: an empty status, `open`, `not built`, `not done`,
#      `built` with no path:line, with no `+ <test>`, or saying "partly" / "not built" too;
#      `skipped` with no approver or "not yet approved"; an unanswered `question`; an unknown word.
#      A numbered `1. R2` line is read; only the Requirements section is read when there is one;
#      --required fails a card with no list.
#   4. A table row is read like a ` · ` line; an empty Status cell is open; the Status column is
#      found by its header, so an Evidence column after it is not read as the status.
#   5. A file with no numbered line fails; R-lines inside a fenced example are ignored; a fence
#      never closed fails.
#   6. A missing path → exit 2.
#   7. The project copy and the global copy are byte-identical.
#   8. Control: a wrong expectation must fail.
#   9. The Actions table: each cell closes by its own evidence, by a closed `R<n>`, or as `not
#      affected — why`; an empty cell, `gap`, an open or unknown `R<n>` fails. A list that says
#      `started:` from 2026-12-19 on fails with no Actions; `none — why` is enough; an older list,
#      or one with no `started:`, closes without the section.
#  12. With `actions` / `recordKinds` in the project's task-flow.json, the Actions table answers for
#      each: a row / column, or a `Left out:` / `Kinds not touched:` line with its reason; a name
#      there the project lacks, or a reason missing, fails; a `Named by the card` column is no kind;
#      a task-flow.json that does not parse fails. Places need a search and a verdict; Gaps a G<n>,
#      a proposal and a state, an asked one a Q<n> its second reader did not answer; What already
#      exists a count and a fate; a list started from 2026-12-22 needs both sections. An approver
#      may be a role; `approved by pending` is open.
#  14. Review round: format checks only on a list from 2026-12-22 on; `Existing behaviour` is not the
#      existing-records section; an action named with "and" can be left out; an asked gap is open at
#      the close and an answered one closes; a cell still holding a template `<…>` fails; a second
#      table's header row is a header; `approved by the` is open; `none` with `actions` named needs
#      each on a Left out line; a broken task-flow.json is one line naming the file.
#  15. Round 2: a placeholder is only the template's own (`<why>`, `<Z>`, `<the search, …>`), outside
#      backticks and quotes, and only on a new list; `started:` may carry a time; an initial
#      approves; a change record keeps the rules of the `Started:` date it carries.
#  16. Round 3: `<b>`, a bare `<a>`, an autolink, an email and `Map<string, number>` are text; an
#      unbalanced `"` hides nothing; `<path:line>` is still the template's; `Started: undated` is old.
#  17. Round 4: `<details open>` is HTML; `<gap, with …>` is the template's; `Started: undated` with no
#      copied section is judged as new.
#  13. --change-record: a record with no numbered lines needs Actions, Gaps and What already exists,
#      and refuses a folder.
#  10. The run record (card-run-record.md), on whole cards built in git by cards.py: each
#      reviewer's output is stamped by the real persist-review from a Claude Code transcript layout
#      under a temporary config dir. The honest paths pass (a whole card, a fix round whose
#      re-review finds a new F-1, knowledge written before the review, a reader finding fixed by
#      the command, a fix reviewed by the lens that found it, main merged into the card, a failing
#      test before the design read, a T0 docs card, a second build after QA); every forgery and gap
#      is refused for its own reason. A record folder without --diff is a usage error; an unknown
#      flag is refused; --version names the record format; --session takes a bare session id and
#      --session-transcript only beside it. Cards checked with --session pass from their own session
#      and are refused from another one or under another config root. The cards are built once and shared
#      with the validator harness.
#  11. Every command /task routes a build to cites card-run-record.md, and task.md / do.md carry the
#      dispatch, stale-install and dispatched-line wording; both snippets match their project copies.
#
# Usage:  bash tests/requirements-check/run.sh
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
S="$ROOT/scripts/requirements-check.py"
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
pass=0; fail=0
ok()  { pass=$((pass+1)); }
bad() { fail=$((fail+1)); echo "FAIL: $*"; }
expect() { # expect <want-rc> <name> <file-or-dir> [grep]
  local want="$1" name="$2" path="$3" pat="${4:-}" out rc
  out="$(python3 "$S" "$path" 2>&1)"; rc=$?
  if [[ $rc -ne $want ]]; then bad "$name: rc $rc, want $want — $out"; return; fi
  if [[ -n "$pat" ]] && ! grep -qE -- "$pat" <<<"$out"; then bad "$name: output lacks /$pat/ — $out"; return; fi
  ok
}
card() { mkdir -p "$T/$1"; printf '%s\n' "${@:2}" > "$T/$1/requirements.md"; echo "$T/$1/requirements.md"; }

# 2
d=$(card closed "# Requirements" \
  "- R1 · § 3 · the sheet door asks the currency · built apps/web/sheet.ts:42 + \"asks currency\"" \
  "- R2 · § 3 · the AI door asks the header steps · question 2 — answered: next round (the product owner 2026-12-09)" \
  "- R3 · § 4 · the old export · skipped — approved by the product owner 2026-12-09")
expect 0 "all closed" "$d" "PASS — 3 line"
expect 0 "question listed" "$d" "Not in this round"
# 3
i=0
for st in "" "open" "not built — the importer has no step" "not done" "built" "skipped" "later" \
          "question 2" "skipped — not yet approved by the owner" "built src/a.ts:9" \
          "built partly src/a.ts:9 + t" "built a.ts:1 + t — image door not built" "built in v1.2:3 + t"; do
  i=$((i+1))
  if [[ -z "$st" ]]; then line="- R1 · § 3 · the image door asks the currency ·"; else line="- R1 · § 3 · the image door asks the currency · $st"; fi
  d=$(card "open$i" "$line"); expect 1 "open shape '$st'" "$d" "OPEN R1"
done
# 3b numbered list items are read too: an open "1. R2" line is never ignored
d=$(card numbered "1. R1 · § 1 · x · built src/a.ts:1 + t" "2. R2 · § 1 · y · not built")
expect 1 "numbered list open line" "$d" "OPEN R2"
# 3c only the Requirements section is read when there is one
d=$(card sectioned "## Places" "- R2 report · inherits" "## Requirements" "- R1 · § 1 · x · built src/a.ts:1 + t" "## Cases" "- R7 · nothing")
expect 0 "only the Requirements section" "$d" "PASS — 1 line"
# 4
d=$(card table "| ID | § | Rule | Status |" "|---|---|---|---|" \
  "| R1 | § 3 | sheet door, currency | built src/a.ts:9 + t1 |" "| R2 | § 3 | image door, currency | not built |")
expect 1 "table open row" "$d" "OPEN R2"
d=$(card table2 "| R1 | § 3 | sheet door, currency | built src/a.ts:9 + t1 |")
expect 0 "table closed" "$d" "PASS"
d=$(card table3 "| ID | § | Rule | Status |" "|---|---|---|---|" "| R1 | § 3 | question flow, a \\| b | |")
expect 1 "table empty status cell" "$d" "OPEN R1"
d=$(card table4 "| ID | Rule | Status | Evidence |" "|---|---|---|---|" "| R1 | x | built src/a.ts:9 + t1 | the e2e run |")
expect 0 "status column found by its header" "$d" "PASS"
# 5
d=$(card none "# Requirements" "nothing numbered here"); expect 1 "no numbered line" "$d" "no numbered line"
d=$(card fenced '```' "- R9 · x · y · open" '```' "- R1 · § 1 · z · built a/b.ts:1 + t")
expect 0 "fenced ignored" "$d" "PASS — 1 line"
d=$(card unclosed "- R1 · § 1 · z · built a/b.ts:1 + t" '```' "- R2 · x · y · not built")
expect 1 "unclosed fence fails" "$d" "never closed"
# 6
expect 2 "missing path" "$T/does-not-exist/requirements.md"
# 7
if cmp -s "$S" "$ROOT/templates/repo-baseline/.claude/scripts/requirements-check.py"; then ok; else bad "project copy differs from scripts/requirements-check.py"; fi
# 9
R1='- R1 · § 1 · x · built src/a.ts:1 + t'; HEAD='| Action | own order | partner order |'; RULE='|---|---|---|'
act() { card "$1" "started: ${A_DATE:-2026-12-19}" "## Actions" "$HEAD" "$RULE" "$2" "## Requirements" "$R1" "- R2 · § 1 · y · ${R2:-skipped — approved by a developer 2026-12-20}"; }
d=$(act a1 '| copy it | R1 | not affected — a partner cannot copy |'); expect 0 "actions closed" "$d" "actions: 2 cell\(s\), 0 open"
d=$(act a2 '| copy it | built src/c.ts:4 + "copies" | R2 |'); expect 0 "cell with its own evidence, cell on a skipped line" "$d" "PASS"
d=$(act a3 '| copy it | R1 | |'); expect 1 "empty cell" "$d" "OPEN copy it × partner order"
d=$(act a4 '| copy it | R1 | gap — nobody said |'); expect 1 "gap cell" "$d" "a gap"
d=$(act a5 '| copy it | R1 | R9 |'); expect 1 "cell on a line that is not there" "$d" "R9 is not on the list"
d=$(act a6 '| copy it | R1 | not affected |'); expect 1 "not affected with no reason" "$d" "OPEN copy it"
d=$(act a7 '| copy it | R1 |'); expect 1 "row shorter than the header" "$d" "partner order"
d=$(R2="open" act a8 '| copy it | R1 | R2 |'); expect 1 "cell on an open line" "$d" "R2 is open"
d=$(card a9 "started: 2026-12-19" "## Requirements" "$R1"); expect 1 "a new list with no Actions" "$d" "has no Actions section"
d=$(card a10 "started: 2026-12-18" "## Requirements" "$R1"); expect 0 "an older list" "$d" "PASS"
d=$(card a11 "## Requirements" "$R1"); expect 0 "no started line" "$d" "PASS"
NOGAPS=("## Gaps" "none — the card says every case" "## What already exists" "none — a new screen, no record changes")
d=$(card a12 "started: 2027-01-02" "## Actions" "none — a label on a screen, no record changes" "${NOGAPS[@]}" "## Requirements" "$R1"); expect 0 "none with a reason" "$d" "PASS"
d=$(card a13 "started: 2027-01-02" "## Actions" "none" "${NOGAPS[@]}" "## Requirements" "$R1"); expect 1 "none with no reason" "$d" "no table"
# 12 every action and kind the project names; Places, Gaps and What already exists
proj() { # proj <name> <task-flow json> <lines…> → a list inside a project that names its actions and kinds
  mkdir -p "$T/$1/.claude" "$T/$1/ops-local/refine/c1"; printf '%s\n' "$2" > "$T/$1/.claude/task-flow.json"
  printf '%s\n' "${@:3}" > "$T/$1/ops-local/refine/c1/requirements.md"; echo "$T/$1/ops-local/refine/c1/requirements.md"; }
FLOW='{"actions": ["create", "copy it", "return"], "recordKinds": ["own order", "partner order"]}'
ROW_C='| create | R1 | not affected — a partner never creates |'; ROW_K='| copy it | R1 | not affected — a partner cannot copy |'
d=$(proj p1 "$FLOW" "## Actions" "$HEAD" "$RULE" "$ROW_C" "$ROW_K" "Left out: return — the rule is about the price, a return keeps it" "## Requirements" "$R1")
expect 0 "every action answered, one left out with its reason" "$d" "PASS"
d=$(proj p2 "$FLOW" "## Actions" "$HEAD" "$RULE" "$ROW_C" "## Requirements" "$R1")
expect 1 "an action the project has and the table forgets" "$d" "does not answer for the action\(s\) \`copy it\`, \`return\`"
d=$(proj p3 "$FLOW" "## Actions" "$HEAD" "$RULE" "$ROW_C" "$ROW_K" "Left out: return, refund — the price holds" "## Requirements" "$R1")
expect 1 "a left-out name the project does not have" "$d" "\`refund\` on the \`Left out\` line is no action"
d=$(proj p4 "$FLOW" "## Actions" "$HEAD" "$RULE" "$ROW_C" "$ROW_K" "Left out: return — " "## Requirements" "$R1")
expect 1 "left out with no reason" "$d" "does not answer for the action|names no reason"
d=$(proj p5 '{"recordKinds": ["own order", "partner order", "stock order"]}' "## Actions" "$HEAD" "$RULE" "$ROW_C" "## Requirements" "$R1")
expect 1 "a kind of record the table has no column for" "$d" "kind of record\(s\) \`stock order\`"
d=$(proj p6 '{"recordKinds": ["own order", "partner order", "stock order"]}' "## Actions" "$HEAD" "$RULE" "$ROW_C" "Kinds not touched: stock order — stock orders carry no price" "## Requirements" "$R1")
expect 0 "a kind not touched, with its reason" "$d" "PASS"
d=$(proj p7 "$FLOW" "## Actions" "| Action | own order | partner order | Named by the card |" "|---|---|---|---|" "| create | R1 | not affected — x y | yes |" "| copy it | R1 | R1 | no |" "| return | R1 | R1 | no |" "## Requirements" "$R1")
expect 0 "the sheet's Named-by-the-card column is no kind" "$d" "actions: 6 cell"
d=$(proj p8 '{"actions": [' "## Actions" "$HEAD" "$RULE" "$ROW_C" "## Requirements" "$R1")
expect 1 "a task-flow.json that does not parse" "$d" "does not parse"
GAPH='| # | Gap | Our proposal | State |'; G4='|---|---|---|---|'
EXH='| Group | How many | What happens to it |'; E3='|---|---|---|'
NEW=("started: 2027-01-02" "## Actions" "none — no record changes")
d=$(card s1 "${NEW[@]}" "## Requirements" "$R1"); expect 1 "a new list with no Gaps" "$d" "no \`Gaps\` section"
d=$(card s2 "${NEW[@]}" "## Requirements" "$R1"); expect 1 "a new list with no What already exists" "$d" "no \`What already exists\` section"
d=$(card s3 "started: 2026-12-21" "## Actions" "none — no record changes" "## Requirements" "$R1"); expect 0 "a list started before the sections" "$d" "PASS"
d=$(card s4 "${NEW[@]}" "## Gaps" "$GAPH" "$G4" "| G1 | the card says nothing of returns | a return keeps the old price | decided — the price freeze rule, rules.md § 3 |" \
  "## What already exists" "$EXH" "$E3" "| open orders at the old price | 41, counted on the live database 2027-01-02 | kept on the old price |" "## Requirements" "$R1")
expect 0 "a decided gap and a counted group" "$d" "PASS"
d=$(card s5 "${NEW[@]}" "## Gaps" "$GAPH" "$G4" "| G1 | returns | keep the old price | |" "${NOGAPS[@]:2}" "## Requirements" "$R1")
expect 1 "a gap with no state" "$d" "G1 is neither"
d=$(card s6 "${NEW[@]}" "## Gaps" "$GAPH" "$G4" "| G1 | returns | | decided — the freeze rule |" "${NOGAPS[@]:2}" "## Requirements" "$R1")
expect 1 "a gap with no proposal" "$d" "G1 has no proposal"
d=$(card s7 "${NEW[@]}" "## Gaps" "$GAPH" "$G4" "| G1 | returns | keep the price | asked — Q2 |" "${NOGAPS[@]:2}" "## Requirements" "$R1")
expect 1 "an asked gap with no question read twice" "$d" "G1 is still asked \(Q2\)"
printf '%s\n' "## Q2 · does a return keep the price?" "- second reader: open — the card and the rules say nothing (a reviewer)" > "$(dirname "$d")/questions.md"
expect 1 "at the close, an asked gap still waits for its answer" "$d" "G1 is still asked \(Q2\)"
printf '%s\n' "## Q2 · does a return keep the price?" "- second reader: answered — \"a return never reprices\" — rules.md § 3 (a reviewer)" > "$(dirname "$d")/questions.md"
expect 1 "an asked gap the second reader answered" "$d" "is \`decided\` with that quote"
d=$(card s8 "${NEW[@]}" "${NOGAPS[@]:0:2}" "## What already exists" "$EXH" "$E3" "| open orders | many | kept |" "## Requirements" "$R1")
expect 1 "a group with no count" "$d" "\`open orders\` is not counted"
d=$(card s9 "${NEW[@]}" "${NOGAPS[@]:0:2}" "## What already exists" "$EXH" "$E3" "| open orders | 41 | |" "## Requirements" "$R1")
expect 1 "a group with no fate" "$d" "does not say what happens to it"
d=$(card s10 "${NEW[@]}" "${NOGAPS[@]}" "## Places" "| Place | Found by | Verdict |" "|---|---|---|" "| the invoice | \`rg invoice src/\` | inherits |" "| the export | | differs because it has no price |" "| the filter | \`rg filter\` | maybe |" "## Requirements" "$R1")
expect 1 "a place with no search, a place with no verdict" "$d" "the place \`the export\` does not say the search"
expect 1 "a place with no verdict" "$d" "the place \`the filter\` has no verdict"
d=$(card s11 "## Requirements" "- R1 · § 1 · x · skipped — approved by pending")
expect 1 "skipped, approved by nobody yet" "$d" "OPEN R1"
# 14 review round: the format gate, the heading, names with "and", asked gaps, placeholders,
#    two tables in one section, a bare article as approver, `none` with actions named, a broken task-flow.json
OLD=("started: 2026-12-10" "## Actions" "none — no record changes")
d=$(card v1 "${OLD[@]}" "## Places" "- the invoice · inherits" "## Gaps" "- returns are not named — a return keeps the price, decided by the freeze rule" \
  "## What already exists" "- about forty open orders, kept" "## Requirements" "$R1")
expect 0 "an older list keeps the bullet sections the old § 6 allowed" "$d" "PASS"
d=$(card v2 "${NEW[@]}" "## Gaps" "- returns are not named — keep the price" "${NOGAPS[@]:2}" "## Requirements" "$R1")
expect 1 "a new list with bullet Gaps" "$d" "the Gaps section has no table"
d=$(card v3 "${NEW[@]}" "${NOGAPS[@]:0:2}" "## Existing behaviour" "The export sums the lines today." "## What already exists" "$EXH" "$E3" "| open orders | 41 | kept |" "## Requirements" "$R1")
expect 0 "an 'Existing behaviour' section is not What already exists" "$d" "PASS"
d=$(proj v4 '{"actions": ["create", "cancel and reopen"]}' "## Actions" "$HEAD" "$RULE" "$ROW_C" "Left out: cancel and reopen — reopening never reprices" "## Requirements" "$R1")
expect 0 "an action whose name holds 'and' can be left out" "$d" "PASS"
d=$(card v5 "${NEW[@]}" "## Gaps" "$GAPH" "$G4" "| G1 | returns | keep the price | answered — a return keeps the price (the product owner 2027-01-03) |" "${NOGAPS[@]:2}" "## Requirements" "$R1")
expect 0 "an answered gap closes" "$d" "PASS"
d=$(card v6 "${NEW[@]}" "${NOGAPS[@]}" "## Places" "| Place | Found by | Verdict |" "|---|---|---|" "| <place> | \`<the search, or file:line>\` | inherits |" "## Requirements" "$R1")
expect 1 "a Places row still holding the template" "$d" "still holds the template's <place>"
d=$(card v7 "${NEW[@]}" "## Gaps" "$GAPH" "$G4" "| G1 | returns | keep the price | decided — <the sentence and where it stands> |" "${NOGAPS[@]:2}" "## Requirements" "$R1")
expect 1 "a decided gap still holding the template" "$d" "still holds the template's <the sentence"
d=$(A_DATE=2027-01-02 act v8 '| copy it | R1 | not affected — <why> |'); expect 1 "an Actions cell still holding the template" "$d" "still holds the template's <why>"
d=$(card v9 "${NEW[@]}" "${NOGAPS[@]}" "## Places" "### Web" "| Place | Found by | Verdict |" "|---|---|---|" "| the list | \`rg list web/\` | inherits |" \
  "### API" "| Place | Found by | Verdict |" "|---|---|---|" "| the endpoint | \`rg list api/\` | inherits |" "## Requirements" "$R1")
expect 0 "two tables in one section: the second header is a header" "$d" "PASS"
d=$(card v10 "## Requirements" "- R1 · § 1 · x · skipped — approved by the"); expect 1 "approved by a bare article" "$d" "OPEN R1"
d=$(card v11 "## Requirements" "- R1 · § 1 · x · skipped — approved by the product owner 2027-01-03"); expect 0 "approved by a role" "$d" "PASS"
d=$(proj v12 "$FLOW" "## Actions" "none — a label only" "## Requirements" "$R1")
expect 1 "none with the project's actions named: each needs its Left out line" "$d" "does not answer for the action"
d=$(proj v13 "$FLOW" "## Actions" "none — a label only" "Left out: create, copy it, return — a label changes no record" "## Requirements" "$R1")
expect 0 "none, with every action left out and why" "$d" "PASS"
d=$(proj v14 '{"actions": [' "## Requirements" "$R1"); out="$(python3 "$S" "$d" 2>&1)"; rc=$?
[[ $rc -eq 1 && "$(wc -l <<<"$out" | tr -d ' ')" == 1 ]] && grep -qE "^requirements: FAIL — .*/\.claude/task-flow\.json does not parse as JSON" <<<"$out" \
  && ok || bad "a broken task-flow.json is one clear line naming the file: rc $rc — $out"
# 13 a change record: Actions, Gaps and What already exists, no numbered lines
rec() { mkdir -p "$T/$1"; printf '%s\n' "${@:2}" > "$T/$1/record.md"; echo "$T/$1/record.md"; }
xr() { local want="$1" name="$2" path="$3" pat="$4" out rc; out="$(python3 "$S" "$path" --change-record 2>&1)"; rc=$?
  [[ $rc -eq $want ]] && grep -qE -- "$pat" <<<"$out" && ok || bad "$name: rc $rc, want $want, /$pat/ — $out"; }
d=$(rec r1 "# the price no longer resets on a copy" "## Actions" "$HEAD" "$RULE" '| copy it | built src/copy.ts:12 + "keeps the price" | not affected — a partner cannot copy |' "${NOGAPS[@]}")
xr 0 "a whole change record" "$d" "PASS — 0 line\(s\): a change record"
d=$(rec r2 "# x" "## Actions" "$HEAD" "$RULE" '| copy it | built src/copy.ts:12 + "t" | |' "${NOGAPS[@]}")
xr 1 "a change record with an open cell" "$d" "OPEN copy it × partner order"
d=$(rec r3 "# x" "${NOGAPS[@]}"); xr 1 "a change record with no Actions" "$d" "has no Actions section"
d=$(rec r4 "# x" "## Actions" "none — a copy change only" "## Gaps" "none — nothing open"); xr 1 "a change record with no What already exists" "$d" "no \`What already exists\`"
out="$(python3 "$S" "$T/r1" --change-record 2>&1)"; rc=$?
[[ $rc -eq 2 ]] && ok || bad "--change-record on a folder is a usage error: rc $rc — $out"
# 15 review round 2: only the template's own placeholders, and only on a new list; a started time;
#    an initial as approver; a change record honours its Started date
d=$(A_DATE=2026-12-10 act w1 '| copy it | R1 | not affected — a<br>b |'); expect 0 "an HTML break in an old list's cell" "$d" "PASS"
d=$(A_DATE=2026-12-10 act w2 '| copy it | R1 | built src/a.ts:3 + "returns Promise<void>" |'); expect 0 "a generic type in an old list's test name" "$d" "PASS"
d=$(card w3 "${NEW[@]}" "${NOGAPS[@]}" "## Places" "| Place | Found by | Verdict |" "|---|---|---|" "| the list<br>and the export | \`rg list\` | inherits |" "## Requirements" "$R1")
expect 0 "an HTML break in a new list's Places cell" "$d" "PASS"
d=$(card w4 "${NEW[@]}" "${NOGAPS[@]}" "## Places" "| Place | Found by | Verdict |" "|---|---|---|" "| the list | \`rg 'Map<string>' src/\` | inherits |" "## Requirements" "$R1")
expect 0 "a generic type inside backticks on a new list" "$d" "PASS"
d=$(card w5 "${NEW[@]}" "${NOGAPS[@]}" "## Places" "| Place | Found by | Verdict |" "|---|---|---|" "| the list | rg list | differs because <Z> |" "## Requirements" "$R1")
expect 1 "the template's <Z> still fails on a new list" "$d" "still holds the template's <Z>"
d=$(card w6 "started: 2026-12-22T10:00" "## Actions" "none — no record changes" "## Gaps" "- returns — keep the price" "${NOGAPS[@]:2}" "## Requirements" "$R1")
expect 1 "a started date with a time is read" "$d" "the Gaps section has no table"
d=$(card w7 "## Requirements" "- R1 · § 1 · x · skipped — approved by A. Smith 2026-12-20"); expect 0 "an initial as approver" "$d" "PASS"
d=$(rec w8 "# x" "Started: 2026-12-20" "## Actions" "$HEAD" "$RULE" '| copy it | built src/copy.ts:12 + "t" | not affected — a partner cannot copy |' "## Gaps" "- returns — keep the price")
xr 0 "a change record copied from a 12-20 list keeps that list's rules" "$d" "PASS"
d=$(rec w9 "# x" "Started: 2026-12-10")
xr 0 "a change record from a list older than the Actions table" "$d" "PASS"
# 16 review round 3: HTML, autolinks and generics with commas are text; an unbalanced quote hides no
#    placeholder; an undated copy keeps the rules of an old list
PL=("| Place | Found by | Verdict |" "|---|---|---|")
d=$(card x1 "${NEW[@]}" "${NOGAPS[@]}" "## Places" "${PL[@]}" "| <b>bold</b> and a bare <a> | rg x | inherits |" \
  "| see <https://ex.com/a> or <dev@ex.com> | rg y | inherits |" "| Map<string, number> and <T, U> | rg z | inherits |" "## Requirements" "$R1")
expect 0 "HTML, an autolink, an email and generics with commas are text" "$d" "PASS"
d=$(card x2 "${NEW[@]}" "${NOGAPS[@]}" "## Places" "${PL[@]}" "| 5\" screen <why> 6\" tab | rg x | inherits |" "## Requirements" "$R1")
expect 1 "an unbalanced quote does not hide a placeholder" "$d" "still holds the template's <why>"
d=$(A_DATE=2027-01-02 act x3 '| copy it | R1 | built <path:line> + <the test> |'); expect 1 "the template's <path:line> still fails" "$d" "still holds the template's <path:line>"
d=$(rec x4 "# x" "Started: undated" "## Actions" "$HEAD" "$RULE" '| copy it | built src/copy.ts:12 + "t" | not affected — a partner cannot copy |' "## Gaps" "- returns — keep the price")
xr 0 "a copy of an undated list keeps the old rules" "$d" "PASS"
# 17 review round 4: <details open> is HTML; a first word followed by a comma is the template's;
#    `Started: undated` relaxes a copy only when it holds a copied section
d=$(card y1 "${NEW[@]}" "${NOGAPS[@]}" "## Places" "${PL[@]}" "| <details open><summary>the list</summary></details> | rg x | inherits |" "## Requirements" "$R1")
expect 0 "a <details open> block is HTML" "$d" "PASS"
d=$(card y2 "${NEW[@]}" "## Gaps" "$GAPH" "$G4" "| G1 | <gap, with an example in numbers> | keep the price | decided — the freeze rule |" "${NOGAPS[@]:2}" "## Requirements" "$R1")
expect 1 "a placeholder whose first word is followed by a comma" "$d" "still holds the template's <gap, with an example in numbers>"
d=$(rec y3 "# x" "Started: undated"); xr 1 "an undated record with no section is not an old list's copy" "$d" "has no Actions section"
# 10 the run record — usage, then whole cards in git (cards.py)
mkdir -p "$T/folder"
out="$(python3 "$S" "$T/folder" 2>&1)"; rc=$?
[[ $rc -eq 2 ]] && grep -q -- "--diff=<the card's base>" <<<"$out" && ok || bad "a record folder without --diff is a usage error: rc $rc — $out"
out="$(python3 "$S" "$T/folder" --diff=main --record-onyl 2>&1)"; rc=$?
[[ $rc -eq 2 ]] && grep -q "unknown flag" <<<"$out" && ok || bad "an unknown flag is refused, not dropped: rc $rc — $out"
out="$(python3 "$S" "$T/folder" --diff=main --session-transcript=/x/projects/-p/s1.jsonl 2>&1)"; rc=$?
[[ $rc -eq 2 ]] && grep -q -- "--session=<id> takes" <<<"$out" && ok || bad "--session-transcript without --session is a usage error: rc $rc — $out"
out="$(python3 "$S" "$T/folder" --diff=main "--session=../s1" 2>&1)"; rc=$?
[[ $rc -eq 2 ]] && grep -q -- "--session=<id> takes" <<<"$out" && ok || bad "a session id with a path in it is a usage error: rc $rc — $out"
out="$(python3 "$S" --version 2>&1)"; rc=$?
[[ $rc -eq 0 ]] && grep -qE "^requirements-check record [0-9]+$" <<<"$out" && ok || bad "--version: rc $rc — $out"
out="$(python3 "$ROOT/tests/requirements-check/cards.py" --all 2>&1)"; rc=$?
[[ $rc -eq 0 ]] && ok || bad "cards.py --all — $out"
# 11 every command /task routes a build to cites the run record, with its key wording
cite() { grep -qF -- "$2" "$ROOT/$1" && ok || bad "$1 lacks: $2"; }
for f in templates/packs/delivery/commands/add-feature.md templates/packs/backend/commands/add-feature.md \
         templates/repo-baseline/.claude/commands/fix-bug.md templates/packs/backend/commands/fix-bug.md \
         templates/packs/ui-ux/commands/enhance-ui.md \
         commands/refactor.md commands/optimize.md commands/do.md \
         templates/packs/code-quality/commands/review-changes.md templates/snippets/task-full.md; do
  cite "$f" "card-run-record.md"
done
cite templates/snippets/task-full.md "The dispatch of a full-path card is the Skill tool, and it is a hard step."
cite templates/snippets/task-full.md "Building a dispatched card in this session is refused"
cite commands/task.md "One file per card"
cite commands/task.md "card-file.py check"
cite templates/snippets/task-full.md "second-reader-build.md"
cite templates/snippets/task-full.md "requirements-check.py --version"
cite templates/snippets/task-full.md "dispatched: <time> <head sha>"
cite commands/do.md "with the Skill tool — never build the card here"
cite templates/snippets/card-run-record.md "## 5. The review rule"
cite templates/snippets/card-run-record.md "F<round>.<n>"
cite templates/snippets/card-run-record.md "agent-<agent_id>.jsonl"
cite templates/snippets/task-full.md "task-briefs.py members"
cite templates/snippets/second-reader-build.md "refract/findings/v1"
cite templates/snippets/task-full.md "requirements-check record $(python3 "$S" --version | awk '{print $3}')"
cite templates/snippets/task-full.md "Run \`git fetch\`"
# review round: the texts say what the check does
cite templates/repo-baseline/.claude/templates/card/requirements.md "Copy the block only"
cite templates/snippets/task-full.md "approved by a role or a name, with the date"
cite templates/snippets/study-before-build.md "keeps the card open until its answer is written on the row"
cite templates/snippets/study-before-build.md "still needs the \`Left out:\` line naming every action"
cite docs/COMMANDS.md "\`decided\`, \`answered\` or \`asked — Q<n>\`"
for f in templates/snippets/task-full.md templates/snippets/study-before-build.md; do
  ! grep -q "never a person's name" "$ROOT/$f" && ok || bad "$f still says an approver is never a name"
done
for f in templates/packs/backend/commands/fix-bug.md templates/packs/backend/CHANGELOG.md; do
  ! grep -qiE "waybill|dispatch strip|rescue filter|settlement day" "$ROOT/$f" && ok || bad "$f carries one project's incident in a generic pack"
done
[[ -z "$(grep -B1 '^1b\. ' "$ROOT/templates/repo-baseline/.claude/commands/fix-bug.md" | head -1)" ]] \
  && ok || bad "baseline fix-bug: 1b is not its own item (no blank line before it)"
# every reviewer the check can require ends with its findings object, in its own definition
for a in code-quality/agents/code-reviewer testing/agents/test-reviewer backend/agents/api-reviewer ui-ux/agents/ux-reviewer \
         frontend/agents/ui-reviewer frontend/agents/i18n-auditor frontend/agents/accessibility-auditor \
         business/agents/domain-model-auditor security/agents/tenant-isolation-reviewer \
         database/agents/schema-reviewer security/agents/security-auditor delivery/agents/plan-critic; do
  cite "templates/packs/$a.md" "refract/findings/v1"
done
cmp -s "$ROOT/templates/snippets/card-run-record.md" "$ROOT/templates/repo-baseline/.claude/templates/snippets/card-run-record.md" \
  && ok || bad "card-run-record.md: the project copy differs"
# --path: the path before the build, from the files the card will touch
path_is() { # path_is <want> <files> <lines>
  local got; got=$(cd "$ROOT" && python3 "$ROOT/scripts/requirements-check.py" --path "--files=$2" "--lines=$3" 2>&1)
  case "$got" in "path: $1 "*) ok ;; *) bad "--path $2 $3: want $1, got $got" ;; esac
}
path_is small src/orders/list.ts 150
path_is medium src/orders/list.ts 151
path_is medium src/wallet/entry.ts 1
path_is medium src/orders/list.ts,src/auth/login.ts 1
path_is large src/orders/list.ts 801
cmp -s "$ROOT/templates/snippets/second-reader-build.md" "$ROOT/templates/repo-baseline/.claude/templates/snippets/second-reader-build.md" \
  && ok || bad "second-reader-build.md: the project copy differs"

# 18 --study: the list as the study wrote it, before anything is built
study() { # study <want-rc> <name> <list> [grep]
  local out rc; out="$(python3 "$S" "$3" --study 2>&1)"; rc=$?
  if [[ $rc -ne $1 ]]; then bad "$2: rc $rc, want $1 — $out"; return; fi
  if [[ -n "${4:-}" ]] && ! grep -qE -- "$4" <<<"$out"; then bad "$2: output lacks /$4/ — $out"; return; fi; ok; }
st() { # st <name> <cell> <gap state> <status> [more lines…]
  card "$1" "started: 2026-12-22" "## Actions" "$HEAD" "$RULE" "| copy it | R1 | $2 |" "## Gaps" "| # | Gap | Our proposal | State |" "|---|---|---|---|" \
    "| G1 | who pays | the shop | $3 |" "## What already exists" "none — a new screen, no record changes" "${@:5}" "## Requirements" "- R1 · § 1 · x · $4"; }
d=$(st s1 "R1" "asked — Q1" "open"); study 0 "an open line, a cell on it, an asked gap" "$d" "PASS"; expect 1 "the same list at the close" "$d" "R1 is open"
d=$(st s2 "" "decided — the refund rule" "open"); study 1 "an empty cell is a gap at the study too" "$d" "OPEN copy it × partner order"
d=$(st s3 "R9" "decided — the refund rule" "open"); study 1 "a cell on a line that is not there" "$d" "R9 is not on the list"
d=$(st s4 "R1" "" "open"); study 1 "a gap with no state" "$d" "G1 is neither"
d=$(st s5 "R1" "decided — the refund rule" "question 1"); study 0 "a question still waiting" "$d" "PASS"
d=$(st s6 "R1" "decided — the refund rule" "later"); study 1 "an unknown status" "$d" "unknown status"
d=$(st s7 "R1" "decided — the refund rule" "open" "## Design elements" "none"); study 1 "an empty Design elements section" "$d" "take it out"
d=$(st s8 "R1" "decided — the refund rule" "open" "## Design elements" "| Element | Verdict |" "|---|---|" "| the title | matches |"); study 0 "Design elements with a row" "$d" "PASS"
d=$(card s9 "started: 2026-12-22" "## Requirements" "- R1 · § 1 · x · open"); study 1 "a list missing its sections" "$d" "has no Actions section"
python3 "$S" "$T/s1" --study >/dev/null 2>&1; [[ $? -eq 2 ]] && ok || bad "--study on a folder is not a usage error"

# 8 control
d=$(card control "- R1 · § 3 · x · not built")
out="$(python3 "$S" "$d" 2>&1)"; rc=$?
if [[ $rc -eq 0 ]]; then bad "control: an open line passed"; else ok; fi

echo "requirements-check: $pass passed, $fail failed"
[[ $fail -eq 0 ]]
