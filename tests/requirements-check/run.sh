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
  "- R2 · § 3 · the AI door asks the header steps · question 2 — answered: next round (Sara 2026-12-09)" \
  "- R3 · § 4 · the old export · skipped — approved by Sara 2026-12-09")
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
act() { card "$1" "started: ${A_DATE:-2026-12-19}" "## Actions" "$HEAD" "$RULE" "$2" "## Requirements" "$R1" "- R2 · § 1 · y · ${R2:-skipped — approved by Sara 2026-12-20}"; }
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
d=$(card a12 "started: 2027-01-02" "## Actions" "none — a label on a screen, no record changes" "## Requirements" "$R1"); expect 0 "none with a reason" "$d" "PASS"
d=$(card a13 "started: 2027-01-02" "## Actions" "none" "## Requirements" "$R1"); expect 1 "none with no reason" "$d" "no table"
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
         templates/packs/backend/_examples/fix-bug.md templates/packs/ui-ux/commands/enhance-ui.md \
         commands/refactor.md commands/optimize.md commands/do.md \
         templates/packs/code-quality/commands/review-changes.md commands/task.md; do
  cite "$f" "card-run-record.md"
done
cite commands/task.md "The dispatch is the Skill tool, and it is a hard step."
cite commands/task.md "Building the card in this session is refused"
cite commands/task.md "second-reader-build.md"
cite commands/task.md "requirements-check.py --version"
cite commands/task.md "dispatched: <time> <head sha>"
cite commands/do.md "with the Skill tool — never build the card here"
cite templates/snippets/card-run-record.md "## 5. The review rule"
cite templates/snippets/card-run-record.md "F<round>.<n>"
cite templates/snippets/card-run-record.md "agent-<agent_id>.jsonl"
cite commands/task.md "task-briefs.py members"
cite templates/snippets/second-reader-build.md "refract/findings/v1"
cite commands/task.md "requirements-check record $(python3 "$S" --version | awk '{print $3}')"
cite commands/task.md "Run \`git fetch\`"
# every reviewer the check can require ends with its findings object, in its own definition
for a in code-quality/agents/code-reviewer testing/agents/test-reviewer backend/agents/api-reviewer \
         frontend/agents/ui-reviewer frontend/agents/i18n-auditor frontend/agents/accessibility-auditor \
         business/agents/domain-model-auditor security/agents/tenant-isolation-reviewer \
         database/agents/schema-reviewer security/agents/security-auditor delivery/agents/plan-critic; do
  cite "templates/packs/$a.md" "refract/findings/v1"
done
cmp -s "$ROOT/templates/snippets/card-run-record.md" "$ROOT/templates/repo-baseline/.claude/templates/snippets/card-run-record.md" \
  && ok || bad "card-run-record.md: the project copy differs"
cmp -s "$ROOT/templates/snippets/second-reader-build.md" "$ROOT/templates/repo-baseline/.claude/templates/snippets/second-reader-build.md" \
  && ok || bad "second-reader-build.md: the project copy differs"

# 8 control
d=$(card control "- R1 · § 3 · x · not built")
out="$(python3 "$S" "$d" 2>&1)"; rc=$?
if [[ $rc -eq 0 ]]; then bad "control: an open line passed"; else ok; fi

echo "requirements-check: $pass passed, $fail failed"
[[ $fail -eq 0 ]]
