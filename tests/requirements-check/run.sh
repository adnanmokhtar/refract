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
#      outside its routed command cannot close; a whole record passes, alone (--record-only) and
#      with its list; an unknown flag is refused (exit 2), never dropped; --json prints one object.
#      Each gap fails alone: a command or a tier that is not the command's own, no tier reason, no
#      touches, no `dispatched:` line, an earlier build's record, a missing or untimed stage, stages
#      out of order, a missing reviewer (plan-critic, code, test, a touched area), UNREVIEWED, a
#      verdict not at review-<agent>.json, empty, or not naming its agent, no design.md / review.md
#      / second-reader.md, an unfinished reader, a reader finding not in review.md, a missing or
#      empty section, a finding with no outcome (list, numbered, table), a list item or table row
#      that is no finding, a finding outside a section. --diff derives areas from the paths (and a
#      project's areaPaths globs) and fails an area `touches` leaves out. A trivial tier skips only
#      the design read, never a touched reviewer. Each command takes only its own tiers.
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
# record <dir> — a whole run record for a standard-tier card that touched an API: every stage, every
# reviewer, each with its verdict file and its section in review.md, every finding closed.
record() {
  local d="$1"; mkdir -p "$d"
  printf '%s\n' "# ABC-1 — refund" "status: approved" "branch: card" "dispatched: 2026-12-20T09:00:00Z 0f1e2d3" > "$d/brief.md"
  cat > "$d/run.json" <<'JSON'
{"kind": "card-run", "card": "ABC-1", "command": "fix-bug", "tier": "standard", "tier_reason": "two sites",
 "dispatch": {"at": "2026-12-20T09:00:00Z", "head": "0f1e2d3"},
 "touches": ["api"],
 "stages": [{"stage": "design", "at": "2026-12-20T10:00:00Z", "file": "design.md"},
            {"stage": "design-review", "at": "2026-12-20T10:10:00Z"},
            {"stage": "build", "at": "2026-12-20T10:20:00Z"},
            {"stage": "tests", "at": "2026-12-20T11:00:00Z"},
            {"stage": "review", "at": "2026-12-20T11:10:00Z"},
            {"stage": "second-reader", "at": "2026-12-20T13:30:00+02:00"}],
 "agents": [{"agent": "plan-critic", "stage": "design-review", "verdict": "review-plan-critic.json"},
            {"agent": "code-reviewer", "stage": "review", "verdict": "review-code-reviewer.json"},
            {"agent": "test-reviewer", "stage": "review", "verdict": "review-test-reviewer.json"},
            {"agent": "api-reviewer", "stage": "review", "verdict": "review-api-reviewer.json"},
            {"agent": "second-reader", "stage": "second-reader", "verdict": "second-reader.md"}]}
JSON
  printf '# Design\nThe guard moves to the server.\n' > "$d/design.md"
  printf '{"agent": "plan-critic", "verdict": "PASS", "findings": []}\n' > "$d/review-plan-critic.json"
  printf '{"agent": "code-reviewer", "verdict": "CONCERNS", "findings": [{"id": "F-1"}, {"id": "F2"}]}\n' > "$d/review-code-reviewer.json"
  printf '{"agent": "test-reviewer", "verdict": "CONCERNS", "findings": ["F1"]}\n' > "$d/review-test-reviewer.json"
  printf '{"agent": "api-reviewer", "verdict": "PASS", "findings": []}\n' > "$d/review-api-reviewer.json"
  printf '%s\n' "# Second reader — ABC-1" "- F1 · IMPORTANT · B6 · a comment the diff made false · fix it" \
    "- A1 · none — each line read against its test" "- A2 · none — nothing left out" "- A3 · none — no expectation changed" \
    "- B1 · none — two readers, both read the stored field" "- B2 · none — one source" "- B3 · none — the server refuses it too" \
    "- B4 · none — no second copy" "- B5 · none — no money field moves" "- B7 · none — the rule is in the domain" \
    "checked: A1-A3, B1-B7 · findings: 1" > "$d/second-reader.md"
  printf '%s\n' "# Review — ABC-1" "## plan-critic — review-plan-critic.json" "- none" \
    "## code-reviewer — review-code-reviewer.json" \
    "- F1 · HIGH · the guard lives only in the screen · fixed 1a2b3c4" \
    "2. F2 · LOW · a name differs from the sibling · decided — the sibling uses it too" \
    "## test-reviewer" "| ID | Sev | Finding | Outcome |" "|---|---|---|---|" \
    "| F1 | MED | the amount is not pinned | asked — question 3 on the card |" \
    "## api-reviewer" "- none — the route is unchanged" "## second-reader" "- F1 · MED · a comment the diff made false · fixed abcdef0123" \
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
out="$(python3 "$S" "$T/rec" --record-onyl 2>&1)"; rc=$?
[[ $rc -eq 2 ]] && grep -q "unknown flag" <<<"$out" && ok || bad "an unknown flag is refused, not dropped: rc $rc — $out"
out="$(python3 "$S" "$T/rec" --json 2>&1)"; rc=$?
python3 -c 'import json,sys; d=json.loads(sys.stdin.read()); assert d["exit"] == 0 and "record" in d and "list" in d' <<<"$out" \
  && ok || bad "--json prints one object only — $out"
# each gap alone: gap <name> <want> <python statement on r (run.json) | -> [shell step in the folder]
gap() {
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
gap "an unknown command"      "not a routed build command" "r['command'] = 'polish'"
gap "a tier not the command's" "not a tier of /fix-bug"   "r['tier'] = 'T2'"
gap "no tier reason"          "no \`tier_reason\`"        "r['tier_reason'] = ''"
gap "no touches list"         "no \`touches\` list"       "r.pop('touches')"
gap "no dispatched line"      "no \`dispatched:"          "-" "printf '# ABC-1\n' > brief.md"
gap "an earlier build's record" "earlier build's"         "-" "echo 'dispatched: 2026-12-21T08:00:00Z 9a9b9c9' >> brief.md"
gap "a record of another head" "not the latest dispatch"  "r['dispatch']['head'] = '7777777'"
gap "no design stage"         "stage \`design\` is missing" "r['stages'] = [s for s in r['stages'] if s['stage'] != 'design']"
gap "no design-review stage"  "stage \`design-review\` is missing" "r['stages'] = [s for s in r['stages'] if s['stage'] != 'design-review']"
gap "no second-reader stage"  "stage \`second-reader\` is missing" "r['stages'] = [s for s in r['stages'] if s['stage'] != 'second-reader']"
gap "a stage with no time"    "stage \`tests\` has no \`at\`" "[s.pop('at') for s in r['stages'] if s['stage'] == 'tests']"
gap "design read after code"  "before \`design-review\`"  "[s.update(at='2026-12-20T12:00:00Z') for s in r['stages'] if s['stage'] == 'design-review']"
gap "review before tests"     "stage \`review\`"          "[s.update(at='2026-12-20T10:30:00Z') for s in r['stages'] if s['stage'] == 'review']"
gap "no plan-critic"          "\`plan-critic\` did not run" "r['agents'] = [a for a in r['agents'] if a['agent'] != 'plan-critic']"
gap "no test-reviewer"        "\`test-reviewer\` did not run" "r['agents'] = [a for a in r['agents'] if a['agent'] != 'test-reviewer']"
gap "touched reviewer absent" "\`api-reviewer\` did not run" "r['agents'] = [a for a in r['agents'] if a['agent'] != 'api-reviewer']"
gap "touched area unreviewed" "\`schema-reviewer\` did not run" "r['touches'].append('schema')"
gap "reviewer UNREVIEWED"     "UNREVIEWED"              "[a.update(verdict='UNREVIEWED — not installed') for a in r['agents'] if a['agent'] == 'api-reviewer']"
gap "unknown area"            "not one of"              "r['touches'].append('styling')"
gap "verdict named otherwise" "not \`review-code-reviewer.json\`" "[a.update(verdict='cr.md') for a in r['agents'] if a['agent'] == 'code-reviewer']"
gap "verdict outside the folder" "not \`review-code-reviewer.json\`" "[a.update(verdict='/tmp/review-code-reviewer.json') for a in r['agents'] if a['agent'] == 'code-reviewer']"
gap "verdict file missing"    "is missing or empty"     "-" "rm review-code-reviewer.json"
gap "verdict file empty"      "is missing or empty"     "-" ": > review-code-reviewer.json"
gap "verdict naming another agent" "does not say" "-" "echo '{\"agent\": \"api-reviewer\", \"verdict\": \"PASS\", \"findings\": []}' > review-code-reviewer.json"
gap "verdict that is only a name" "is not JSON"      "-" "echo code-reviewer > review-code-reviewer.json"
gap "verdict with no verdict"  "has no \`verdict\`"    "-" "echo '{\"agent\": \"code-reviewer\", \"findings\": [\"F1\", \"F2\"]}' > review-code-reviewer.json"
gap "verdict with no findings list" "no \`findings\` list" "-" "echo '{\"agent\": \"code-reviewer\", \"verdict\": \"PASS\"}' > review-code-reviewer.json"
gap "verdict finding review.md drops" "reports F1 and review.md \`## api-reviewer\` does not list it" "-" "echo '{\"agent\": \"api-reviewer\", \"verdict\": \"BLOCK\", \"findings\": [{\"id\": \"F1\", \"severity\": \"BLOCKER\"}]}' > review-api-reviewer.json"
gap "a finding id that is not F<n>" "no \`F<n>\` id"     "-" "echo '{\"agent\": \"api-reviewer\", \"verdict\": \"PASS\", \"findings\": [{\"id\": \"X\"}]}' > review-api-reviewer.json"
gap "agent named in another case" "no \`second-reader\` entry" "[a.update(agent='Second-Reader') for a in r['agents'] if a['agent'] == 'second-reader']"
gap "an unknown stage"        "is not one of"          "r['stages'].append({'stage': 'deploy', 'at': '2026-12-20T14:00:00Z'})"
gap "an unparseable dispatch time" "not an ISO-8601 time" "r['dispatch']['at'] = 'later'" "sed 's/dispatched: 2026-12-20T09:00:00Z/dispatched: later/' brief.md > b.tmp; mv b.tmp brief.md"
gap "a repeated finding id"   "F1 appears twice"       "-" "{ head -n 4 review.md; echo '- F1 · BLOCKER · cross-tenant read · fixed 1234567'; tail -n +5 review.md; } > r.tmp; mv r.tmp review.md"
gap "a quoted finding"        "not a well-formed finding" "-" "printf '%s\n' '## code-reviewer' '> - F5 · BLOCKER · quoted, no outcome' >> review.md"
gap "a fenced finding"        "code fence inside"      "-" "printf '%s\n' '## code-reviewer' '\`\`\`' '- F5 · BLOCKER · fenced' '\`\`\`' >> review.md"
gap "a paragraph finding"     "not a well-formed finding" "-" "printf '%s\n' '## code-reviewer' 'F5 · BLOCKER · paragraph, no outcome' >> review.md"
gap "a heading finding"       "not a well-formed finding" "-" "printf '%s\n' '## code-reviewer' '### F5 · BLOCKER · heading' >> review.md"
gap "a finding under a level-1 heading" "outside a" "-" "printf '%s\n' '# code-reviewer' '- F5 · BLOCKER · under h1' >> review.md"
gap "a bold finding in the reader" "second-reader.md:.*not a well-formed" "-" "printf '%s\n' '**F2** · BLOCKER · the server does not refuse it' >> second-reader.md"
gap "a heading finding in the reader" "second-reader.md:.*not a well-formed" "-" "printf '%s\n' '### F3 · BLOCKER · another' >> second-reader.md"
gap "a reader missing a check" "no line for check B3"  "-" "grep -v 'B3 ·' second-reader.md > s.tmp; mv s.tmp second-reader.md"
gap "a reader miscounting"    "says \`findings: 2\`"  "-" "sed 's/findings: 1/findings: 2/' second-reader.md > s.tmp; mv s.tmp second-reader.md"
gap "no second-reader agent"  "no \`second-reader\` entry" "r['agents'] = [a for a in r['agents'] if a['agent'] != 'second-reader']"
gap "no design.md"            "design.md is missing"    "-" "rm design.md"
gap "no review.md"            "review.md is missing"    "-" "rm review.md"
gap "no second-reader.md"     "second-reader.md is missing" "-" "rm second-reader.md"
gap "reader did not finish"   "no \`checked:\` line"    "-" "grep -v '^checked:' second-reader.md > r.tmp; mv r.tmp second-reader.md"
gap "a reader finding not recorded" "F2 is not in review.md" "-" "echo '- F2 · NIT · B4 · a second rounding helper · reuse it' >> second-reader.md"
d="$T/fencedispatch"; record "$d"; printf '%s\n' '```' 'dispatched: 2026-12-22T00:00:00Z ffffff1' '```' >> "$d/brief.md"
out="$(python3 "$S" "$d" --record-only 2>&1)"; rc=$?
[[ $rc -eq 0 ]] && ok || bad "a dispatched: line inside a fence is not the latest dispatch: rc $rc — $out"
out="$(python3 "$S" --version 2>&1)"; rc=$?
[[ $rc -eq 0 ]] && grep -qE "^requirements-check record [0-9]+$" <<<"$out" && ok || bad "--version: rc $rc — $out"
gap "no section"              "no \`## api-reviewer\` section" "-" "sed -e '/^## api-reviewer/d' -e '/^- none — the route/d' review.md > r.tmp; mv r.tmp review.md"
gap "finding with no outcome" "F1 \\(second-reader\\) has no outcome" "-" "sed 's/· fixed abcdef0123/· will fix later/' review.md > r.tmp; mv r.tmp review.md"
gap "table finding, no outcome" "F1 \\(test-reviewer\\) has no outcome" "-" "sed 's/asked — question 3 on the card/open/' review.md > r.tmp; mv r.tmp review.md"
gap "numbered finding, no outcome" "F2 \\(code-reviewer\\) has no outcome" "-" "sed 's/decided — the sibling uses it too/decided/' review.md > r.tmp; mv r.tmp review.md"
gap "empty section"           "lists no finding"        "-" "sed '/^- none — the route/d' review.md > r.tmp; mv r.tmp review.md"
gap "a list item that is no finding" "neither a finding" "-" "printf '%s\n' '## api-reviewer' '- looked fine to me' >> review.md"
gap "a none with more words"  "neither a finding"       "-" "printf '%s\n' '## api-reviewer' '- none of the routes were touched' >> review.md"
gap "a table row that is no finding" "not a finding"    "-" "printf '%s\n' '## api-reviewer' '| x | looked fine |' >> review.md"
gap "a finding outside a section" "outside a" "-" "{ echo '- F9 · HIGH · orphan · fixed 1234567'; cat review.md; } > r.tmp; mv r.tmp review.md"
gap "run.json does not parse" "does not parse"          "-" "echo '{' > run.json"
# --diff, from the card's worktree (--worktree): areas derived from the paths, the branch, the commits
g="$T/repo"; mkdir -p "$g/src/orders/controllers" "$g/db/migrations" "$g/.claude"
at() { GIT_AUTHOR_DATE="$1" GIT_COMMITTER_DATE="$1" git -C "$g" commit -qm "$2"; }
git -C "$g" init -q && git -C "$g" config user.email t@example.com && git -C "$g" config user.name t
echo a > "$g/README.md"; git -C "$g" add -A; at 2026-12-19T10:00:00Z base; git -C "$g" branch -q -M main
git -C "$g" checkout -qb card
echo x > "$g/src/orders/controllers/refund.controller.ts"; echo y > "$g/db/migrations/0042-refund.sql"
echo z > "$g/src/orders/refund.ts"; echo '{"areaPaths": {"tenant": ["src/orders/*"]}}' > "$g/.claude/task-flow.json"
git -C "$g" add -A; at 2026-12-20T10:25:00Z change
SHA=$(git -C "$g" rev-parse HEAD)
reviewed() { # the record with every derived area reviewed and its fixed shas made real
  record "$1"
  python3 - "$1/run.json" <<'PY'
import json, sys
r = json.load(open(sys.argv[1])); r["touches"] += ["schema", "tenant"]
r["agents"] += [{"agent": a, "stage": "review", "verdict": "review-%s.json" % a} for a in ("schema-reviewer", "tenant-isolation-reviewer")]
json.dump(r, open(sys.argv[1], "w"))
PY
  for a in schema-reviewer tenant-isolation-reviewer; do
    printf '{"agent": "%s", "verdict": "PASS", "findings": []}\n' "$a" > "$1/review-$a.json"; printf '%s\n' "## $a" "- none" >> "$1/review.md"; done
  sed -e "s/fixed 1a2b3c4/fixed ${SHA:0:7}/" -e "s/fixed abcdef0123/fixed ${SHA:0:10}/" "$1/review.md" > "$1/r.tmp"; mv "$1/r.tmp" "$1/review.md"
}
diffrun() { python3 "$S" "$1" --record-only --diff=main "${@:2}" 2>&1; }
record "$T/dif"
out="$(diffrun "$T/dif" --worktree="$g")"; rc=$?
[[ $rc -eq 1 ]] && grep -q "reaches \`schema\`" <<<"$out" && grep -q "reaches \`tenant\`" <<<"$out" && ! grep -q "reaches \`api\`" <<<"$out" \
  && ok || bad "--diff: schema and the project's tenant glob derived, api already in touches — rc $rc — $out"
reviewed "$T/dif2"
out="$(diffrun "$T/dif2" --worktree="$g")"; rc=$?
[[ $rc -eq 0 ]] && ok || bad "--diff with every derived area reviewed: rc $rc — $out"
out="$(cd "$T" && diffrun "$T/dif2")"; rc=$?
[[ $rc -eq 1 ]] && ok || bad "--diff run outside the card's worktree (no --worktree) must fail: rc $rc — $out"
git -C "$g" checkout -q main
out="$(diffrun "$T/dif2" --worktree="$g")"; rc=$?
[[ $rc -eq 1 ]] && grep -q "lists no file" <<<"$out" && grep -q "brief.md's card branch is \`card\`" <<<"$out" \
  && ok || bad "--diff on the main checkout: no file and the wrong branch — rc $rc — $out"
git -C "$g" checkout -q card
out="$(diffrun "$T/dif2" --worktree="$g" --diff=no-such-ref)"; rc=$?
[[ $rc -eq 1 ]] && grep -q "git -C" <<<"$out" && ok || bad "--diff on a ref git cannot read fails: rc $rc — $out"
# a `fixed <sha>` that is no commit of the card
reviewed "$T/dif3"; sed "s/fixed ${SHA:0:7}/fixed deadbee/" "$T/dif3/review.md" > "$T/dif3/r.tmp"; mv "$T/dif3/r.tmp" "$T/dif3/review.md"
out="$(diffrun "$T/dif3" --worktree="$g")"; rc=$?
[[ $rc -eq 1 ]] && grep -q "fixed deadbee\`, which is not a commit" <<<"$out" && ok || bad "a fixed sha outside base..HEAD: rc $rc — $out"
# a trivial fix that changed four files; a T0 feature that reaches schema and tenant data
reviewed "$T/dif4"
python3 - "$T/dif4/run.json" <<'PY'
import json, sys
r = json.load(open(sys.argv[1])); r["tier"] = "trivial"
r["stages"] = [s for s in r["stages"] if s["stage"] not in ("design", "design-review")]
json.dump(r, open(sys.argv[1], "w"))
PY
out="$(diffrun "$T/dif4" --worktree="$g")"; rc=$?
[[ $rc -eq 1 ]] && grep -q "trivial\` changes 4 non-test files" <<<"$out" && ok || bad "a trivial fix on four files: rc $rc — $out"
python3 - "$T/dif4/run.json" <<'PY'
import json, sys
r = json.load(open(sys.argv[1])); r["command"], r["tier"] = "add-feature", "T0"
json.dump(r, open(sys.argv[1], "w"))
PY
out="$(diffrun "$T/dif4" --worktree="$g")"; rc=$?
[[ $rc -eq 1 ]] && grep -q "T0\` reaches schema, tenant" <<<"$out" && ok || bad "a T0 feature reaching schema and tenant: rc $rc — $out"
# a commit after the last review: the task file alone passes; code fails until a later review stage
mkdir -p "$g/ai/tasks"; echo ticked > "$g/ai/tasks/ABC-1.md"; git -C "$g" add -A; at 2026-12-20T12:00:00Z tick
out="$(diffrun "$T/dif2" --worktree="$g")"; rc=$?
[[ $rc -eq 0 ]] && ok || bad "a task-file commit after the review passes: rc $rc — $out"
echo w > "$g/src/orders/refund.ts"; git -C "$g" add -A; at 2026-12-20T12:30:00Z fix
out="$(diffrun "$T/dif2" --worktree="$g")"; rc=$?
[[ $rc -eq 1 ]] && grep -q "came after the last \`review\` stage" <<<"$out" && ok || bad "code committed after the last review: rc $rc — $out"
python3 - "$T/dif2/run.json" <<'PY'
import json, sys
r = json.load(open(sys.argv[1])); r["stages"].append({"stage": "review", "at": "2026-12-20T12:40:00Z"})
json.dump(r, open(sys.argv[1], "w"))
PY
out="$(diffrun "$T/dif2" --worktree="$g")"; rc=$?
[[ $rc -eq 0 ]] && ok || bad "a later review stage covers the fix: rc $rc — $out"
# a trivial tier skips only the design read: the touched reviewers still run
d="$T/trivial"; record "$d"
python3 - "$d/run.json" <<'PY'
import json, sys
r = json.load(open(sys.argv[1]))
r["tier"] = "trivial"
r["stages"] = [s for s in r["stages"] if s["stage"] not in ("design", "design-review")]
r["agents"] = [a for a in r["agents"] if a["agent"] != "plan-critic"]
json.dump(r, open(sys.argv[1], "w"))
PY
rm "$d/design.md" "$d/review-plan-critic.json"; sed -e '/^## plan-critic/d' -e '/^- none$/d' "$d/review.md" > "$d/r.tmp"; mv "$d/r.tmp" "$d/review.md"
out="$(python3 "$S" "$d" --record-only 2>&1)"; rc=$?
[[ $rc -eq 0 ]] && ok || bad "a trivial record: rc $rc — $out"
python3 - "$d/run.json" <<'PY'
import json, sys
r = json.load(open(sys.argv[1])); r["agents"] = [a for a in r["agents"] if a["agent"] != "api-reviewer"]
json.dump(r, open(sys.argv[1], "w"))
PY
out="$(python3 "$S" "$d" --record-only 2>&1)"; rc=$?
[[ $rc -eq 1 ]] && grep -q "api-reviewer" <<<"$out" && ok || bad "a trivial record still needs its touched reviewer: rc $rc — $out"
# each routed command takes only its own tiers
for pair in "add-feature T0 1" "add-feature T3 0" "add-feature standard -" "enhance-ui leaf-local 1" "enhance-ui token 0" \
            "refactor trivial 1" "optimize standard 0" "optimize trivial -"; do
  set -- $pair; d="$T/tier-$1-$2"; record "$d"
  python3 - "$d/run.json" "$1" "$2" <<'PY'
import json, sys
r = json.load(open(sys.argv[1])); r["command"], r["tier"] = sys.argv[2], sys.argv[3]
json.dump(r, open(sys.argv[1], "w"))
PY
  out="$(python3 "$S" "$d" --record-only 2>&1)"
  case "$3" in
    -) grep -q "not a tier of" <<<"$out" && ok || bad "/$1 tier $2 must be refused — $out" ;;
    *) ! grep -q "not a tier of" <<<"$out" && ok || bad "/$1 tier $2 is one of its tiers — $out" ;;
  esac
done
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
cite templates/snippets/card-run-record.md "review-<agent>.json"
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
