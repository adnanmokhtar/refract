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
#  10. The run record (card-run-record.md): a record folder with no run.json fails — a card built
#      by hand cannot close; a whole record passes, alone (--record-only) and with its list. Each
#      gap fails alone: a stage the tier requires, a design-review timed after the build, no
#      design.md above trivial, plan-critic / code-reviewer / test-reviewer / a touched area's
#      reviewer missing or UNREVIEWED or with no verdict file, an unknown area, a reviewer with no
#      `## <agent>` section, a finding with no outcome, an empty section. A trivial tier needs
#      neither the design stages nor plan-critic, and never the touched reviewers.
#  11. Every command /task routes a build to cites card-run-record.md, so none can drop the record
#      without this suite failing.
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
# record <dir> — a whole run record for a standard-tier card that touched an API: every stage, every
# reviewer, each with its verdict file and its section in review.md, every finding closed.
record() {
  local d="$1"; mkdir -p "$d"
  cat > "$d/run.json" <<'JSON'
{"kind": "card-run", "card": "ABC-1", "command": "fix-bug", "tier": "standard", "tier_reason": "two sites",
 "touches": ["api"],
 "stages": [{"stage": "design", "at": "2026-12-20T10:00:00Z", "file": "design.md"},
            {"stage": "design-review", "at": "2026-12-20T10:10:00Z"},
            {"stage": "build", "at": "2026-12-20T10:20:00Z"},
            {"stage": "tests", "at": "2026-12-20T11:00:00Z"},
            {"stage": "review", "at": "2026-12-20T11:10:00Z"},
            {"stage": "second-reader", "at": "2026-12-20T11:30:00+02:00"}],
 "agents": [{"agent": "plan-critic", "stage": "design-review", "verdict": "review-plan-critic.md"},
            {"agent": "code-reviewer", "stage": "review", "verdict": "review-code-reviewer.md"},
            {"agent": "test-reviewer", "stage": "review", "verdict": "review-test-reviewer.md"},
            {"agent": "api-reviewer", "stage": "review", "verdict": "review-api-reviewer.md"},
            {"agent": "second-reader", "stage": "second-reader", "verdict": "second-reader.md"}]}
JSON
  printf '# Design\nThe guard moves to the server.\n' > "$d/design.md"
  for f in review-plan-critic review-code-reviewer review-test-reviewer review-api-reviewer second-reader; do
    echo "verdict" > "$d/$f.md"; done
  printf '%s\n' "# Review — ABC-1" "## plan-critic — review-plan-critic.md" "- none" \
    "## code-reviewer — review-code-reviewer.md" \
    "- F1 · HIGH · the guard lives only in the screen · fixed 1a2b3c4" \
    "- F2 · LOW · a name differs from the sibling · decided — the sibling uses it too" \
    "## test-reviewer" "| F1 | MED | the amount is not pinned | asked — question 3 on the card |" \
    "## api-reviewer" "- none" "## second-reader" "- F1 · MED · a comment the diff made false · fixed abcdef0123" \
    > "$d/review.md"
}

# 1
record "$T/small"; expect 0 "small card" "$T/small" "none"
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
# 3d --required: a card that needs a list and has none fails
record "$T/needs"; out="$(python3 "$S" "$T/needs" --required 2>&1)"; rc=$?
[[ $rc -eq 1 ]] && grep -q "needs a requirement list" <<<"$out" && ok || bad "--required with no file: rc $rc — $out"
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
# 10 the run record
mkdir -p "$T/hand"; printf '%s\n' "- R1 · § 1 · x · built src/a.ts:1 + t" > "$T/hand/requirements.md"
expect 1 "a card built by hand: no run.json" "$T/hand" "no run.json"
record "$T/rec"; cp "$T/hand/requirements.md" "$T/rec/"
expect 0 "a whole record and a closed list" "$T/rec" "run record: PASS"
out="$(python3 "$S" "$T/rec" --record-only 2>&1)"; rc=$?
[[ $rc -eq 0 ]] && ok || bad "--record-only on a whole record: rc $rc — $out"
mkdir -p "$T/handonly"; out="$(python3 "$S" "$T/handonly" --record-only 2>&1)"; rc=$?
[[ $rc -eq 1 ]] && ok || bad "--record-only with no run.json: rc $rc — $out"
out="$(python3 "$S" "$T/rec/requirements.md" --record-only 2>&1)"; rc=$?
[[ $rc -eq 2 ]] && ok || bad "--record-only on a file: rc $rc — $out"
# each gap alone: <name> <python edit of run.json, or a shell step> <expected output>
gap() { # gap <name> <want> <python statement on r (the run.json dict) | -> [shell]
  local name="$1" want="$2" edit="$3" sh="${4:-}" d="$T/gap-$RANDOM$RANDOM"
  record "$d"
  if [[ "$edit" != "-" ]]; then
    python3 - "$d/run.json" "$edit" <<'PY'
import json, sys
path, edit = sys.argv[1], sys.argv[2]
r = json.load(open(path))
exec(edit)
json.dump(r, open(path, "w"))
PY
  fi
  [[ -n "$sh" ]] && ( cd "$d" && eval "$sh" )
  local out rc; out="$(python3 "$S" "$d" --record-only 2>&1)"; rc=$?
  if [[ $rc -ne 1 ]]; then bad "record gap '$name': rc $rc, want 1 — $out"; return; fi
  if ! grep -qE -- "$want" <<<"$out"; then bad "record gap '$name': output lacks /$want/ — $out"; return; fi
  ok
}
gap "no tier"                 "no \`tier\`"            "r.pop('tier')"
gap "no tier reason"          "no \`tier_reason\`"     "r['tier_reason'] = ''"
gap "no command"              "no \`command\`"         "r.pop('command')"
gap "no design stage"         "stage \`design\` is missing" "r['stages'] = [s for s in r['stages'] if s['stage'] != 'design']"
gap "no design-review stage"  "stage \`design-review\` is missing" "r['stages'] = [s for s in r['stages'] if s['stage'] != 'design-review']"
gap "no second-reader stage"  "stage \`second-reader\` is missing" "r['stages'] = [s for s in r['stages'] if s['stage'] != 'second-reader']"
gap "a stage with no time"    "stage \`tests\` has no \`at\`" "[s.pop('at') for s in r['stages'] if s['stage'] == 'tests']"
gap "design read after code"  "after build started"     "[s.update(at='2026-12-20T12:00:00Z') for s in r['stages'] if s['stage'] == 'design-review']"
gap "no plan-critic"          "\`plan-critic\` did not run" "r['agents'] = [a for a in r['agents'] if a['agent'] != 'plan-critic']"
gap "no test-reviewer"        "\`test-reviewer\` did not run" "r['agents'] = [a for a in r['agents'] if a['agent'] != 'test-reviewer']"
gap "touched reviewer absent" "\`api-reviewer\` did not run" "r['agents'] = [a for a in r['agents'] if a['agent'] != 'api-reviewer']"
gap "touched area unreviewed" "\`schema-reviewer\` did not run" "r['touches'].append('schema')"
gap "reviewer UNREVIEWED"     "UNREVIEWED"              "[a.update(verdict='UNREVIEWED — not installed') for a in r['agents'] if a['agent'] == 'api-reviewer']"
gap "unknown area"            "not one of"              "r['touches'].append('styling')"
gap "verdict file missing"    "does not exist"          "-" "rm review-code-reviewer.md"
gap "no design.md"            "design.md is missing"    "-" "rm design.md"
gap "no review.md"            "review.md is missing"    "-" "rm review.md"
gap "no section"              "no \`## api-reviewer\` section" "-" "grep -v -e '^## api-reviewer' review.md > r.tmp; mv r.tmp review.md"
gap "finding with no outcome" "F1 \(second-reader\) has no outcome" "-" "sed 's/· fixed abcdef0123/· will fix later/' review.md > r.tmp; mv r.tmp review.md"
gap "table finding, no outcome" "F1 \(test-reviewer\) has no outcome" "-" "sed 's/asked — question 3 on the card/open/' review.md > r.tmp; mv r.tmp review.md"
gap "decided with no reason"  "F2 \(code-reviewer\) has no outcome" "-" "sed 's/decided — the sibling uses it too/decided/' review.md > r.tmp; mv r.tmp review.md"
gap "empty section"           "lists no finding"        "-" "sed '/^## api-reviewer/{n;d;}' review.md > r.tmp; mv r.tmp review.md"
gap "run.json does not parse" "does not parse"          "-" "echo '{' > run.json"
# a trivial card needs neither the design stages, design.md, plan-critic nor the touched reviewers
d="$T/trivial"; record "$d"
python3 - "$d/run.json" <<'PY'
import json, sys
r = json.load(open(sys.argv[1]))
r["tier"] = "trivial"; r["touches"] = ["schema"]
r["stages"] = [s for s in r["stages"] if s["stage"] not in ("design", "design-review")]
r["agents"] = [a for a in r["agents"] if a["agent"] in ("code-reviewer", "test-reviewer", "second-reader")]
json.dump(r, open(sys.argv[1], "w"))
PY
rm "$d/design.md"; grep -v -e '^## plan-critic' -e '^## api-reviewer' "$d/review.md" | grep -v '^- none' > "$d/r.tmp"; mv "$d/r.tmp" "$d/review.md"
out="$(python3 "$S" "$d" --record-only 2>&1)"; rc=$?
[[ $rc -eq 0 ]] && ok || bad "a trivial record: rc $rc — $out"
# but a trivial card still needs code-reviewer and test-reviewer
python3 - "$d/run.json" <<'PY'
import json, sys
r = json.load(open(sys.argv[1])); r["agents"] = [a for a in r["agents"] if a["agent"] != "test-reviewer"]
json.dump(r, open(sys.argv[1], "w"))
PY
out="$(python3 "$S" "$d" --record-only 2>&1)"; rc=$?
[[ $rc -eq 1 ]] && grep -q "test-reviewer" <<<"$out" && ok || bad "a trivial record with no test-reviewer: rc $rc — $out"
# 11 every command /task routes a build to cites the run record
for f in templates/packs/delivery/commands/add-feature.md templates/packs/backend/commands/add-feature.md \
         templates/repo-baseline/.claude/commands/fix-bug.md templates/packs/backend/commands/fix-bug.md \
         templates/packs/ui-ux/commands/enhance-ui.md commands/refactor.md commands/optimize.md \
         templates/packs/code-quality/commands/review-changes.md commands/task.md; do
  if grep -q "card-run-record.md" "$ROOT/$f"; then ok; else bad "$f does not cite card-run-record.md"; fi
done

# 8 control
d=$(card control "- R1 · § 3 · x · not built")
out="$(python3 "$S" "$d" 2>&1)"; rc=$?
if [[ $rc -eq 0 ]]; then bad "control: an open line passed"; else ok; fi

echo "requirements-check: $pass passed, $fail failed"
[[ $fail -eq 0 ]]
