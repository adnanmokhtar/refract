#!/usr/bin/env bash
# tests/questions-check/run.sh — pins questions-check.py: a question reaches the person only after a
# second reader, who did not write it, failed to answer it from the files
# (study-before-build.md § 6, *Questions, in two stages*).
#
#   1. No questions.md → PASS "none"; with --required → FAIL.
#   2. One answered, one smaller, one open → exit 0; the last two are printed as sendable (the
#      smaller one by its `ask:`), the first under "Answered from the files".
#   3. Each defect fails alone, exit 1: a missing or placeholder line, `searched` with no words, a
#      `nearest` with no quote or no place, no verdict, no second reader, the writer as second
#      reader, no `writer:` line, `answered` with no quote or no place, `smaller` with no `ask:` or
#      no quote, `open` with no reason, a number used twice, no question at all.
#   4. Arabic quotes, curly quotes and a value wrapped over indented lines are read.
#   5. A question inside a fenced example is not read; a fence never closed fails.
#   6. --json lists what may be sent and exits like the text form.
#   7. A missing path → exit 2. The project copy and the global copy are byte-identical.
#   8. Control: a failing file must not pass.
#
# Usage:  bash tests/questions-check/run.sh
# Exit:   0 every check holds · 1 any check failed.
set -uo pipefail
export LC_ALL=C.UTF-8 2>/dev/null || export LC_ALL=C
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
S="$ROOT/scripts/questions-check.py"
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
pass=0; fail=0
ok()  { pass=$((pass+1)); }
bad() { fail=$((fail+1)); echo "FAIL: $*"; }
expect() { # expect <want-rc> <name> <path> [grep] [flag]
  local want="$1" name="$2" path="$3" pat="${4:-}" flag="${5:-}" out rc
  out="$(python3 "$S" "$path" ${flag:+"$flag"} 2>&1)"; rc=$?
  if [[ $rc -ne $want ]]; then bad "$name: rc $rc, want $want — $out"; return; fi
  if [[ -n "$pat" ]] && ! grep -qE -- "$pat" <<<"$out"; then bad "$name: output lacks /$pat/ — $out"; return; fi
  ok
}
card() { mkdir -p "$T/$1"; printf '%s\n' "${@:2}" > "$T/$1/questions.md"; echo "$T/$1"; }

W='writer: study agent'
Q='## Q1 · Does a copied order keep its discount?'
SE='- searched: the card, its 3 comments, orders.md · copy, repeat, discount'
NE='- nearest: "a copied order is a new order" — orders.md § 4'
NO='- not enough because: it says nothing about a discount typed by hand'
OP='- second reader: open — § 4 covers the items only, no sentence names the discount (reader 2)'

# 1
mkdir -p "$T/none"; expect 0 "no file" "$T/none" "none"; expect 1 "required" "$T/none" "FAIL" --required
# 2
d=$(card three "$W" "" "$Q" "$SE" "$NE" "$NO" "$OP" "" \
  "## Q2 · Which roles may copy an order?" "$SE" "$NE" "$NO" \
  '- second reader: answered — "whoever may create an order may copy it" — roles.md § 2 (reader 2)' "" \
  "## Q3 · What happens to the notes and the tags?" "$SE" "$NE" "$NO" \
  '- second reader: smaller — ask: are the tags copied? · "notes stay with the first order" — comment 2026-01-04 (reader 2)')
expect 0 "three verdicts" "$d" "3 written, 1 dropped, 2 to send"
expect 0 "open is sendable" "$d" "Q1 \(open\) — Does a copied order keep its discount"
expect 0 "smaller is asked by its ask" "$d" "Q3 \(smaller\) — are the tags copied\?"
expect 0 "answered goes to its own list" "$d" 'Q2 — Which roles may copy an order\? → "whoever may create an order may copy it" — roles.md § 2'
expect 0 "the nearest sentence is printed" "$d" "nearest: a copied order is a new order — orders.md § 4"
# 3
n=0
broken() { # broken <name> <grep> <line>…
  n=$((n+1)); local name="$1" pat="$2" d; shift 2
  d=$(card "broken$n" "$@"); expect 1 "$name" "$d" "$pat"
}
broken "no searched line" "no .searched" "$W" "$Q" "$NE" "$NO" "$OP"
broken "no nearest line" "no .nearest" "$W" "$Q" "$SE" "$NO" "$OP"
broken "no reason line" "no .not enough because" "$W" "$Q" "$SE" "$NE" "$OP"
broken "no second reader line" "no .second reader" "$W" "$Q" "$SE" "$NE" "$NO"
broken "placeholder" "placeholder" "$W" "$Q" "$SE" "$NE" "- not enough because: <one line>" "$OP"
broken "no words searched" "names no words" "$W" "$Q" "- searched: the card" "$NE" "$NO" "$OP"
broken "nearest with no quote" "no quote with its place" "$W" "$Q" "$SE" "- nearest: orders.md § 4" "$NO" "$OP"
broken "nearest with no place" "no quote with its place" "$W" "$Q" "$SE" '- nearest: "a copied order is a new order"' "$NO" "$OP"
broken "no verdict" "no verdict" "$W" "$Q" "$SE" "$NE" "$NO" "- second reader: looked at it (reader 2)"
broken "no reader named" "does not say who" "$W" "$Q" "$SE" "$NE" "$NO" "- second reader: open — no sentence names it"
broken "the writer read it again" "is the writer" "$W" "$Q" "$SE" "$NE" "$NO" "- second reader: open — no sentence names it (Study Agent)"
broken "no writer line" "no .writer:. line" "$Q" "$SE" "$NE" "$NO" "$OP"
broken "answered with no quote" "answered. with no quote" "$W" "$Q" "$SE" "$NE" "$NO" "- second reader: answered — roles.md says so (reader 2)"
broken "answered with no place" "answered. with no quote" "$W" "$Q" "$SE" "$NE" "$NO" '- second reader: answered — "whoever may create may copy" (reader 2)'
broken "smaller with no ask" "what is left to ask" "$W" "$Q" "$SE" "$NE" "$NO" '- second reader: smaller — "notes stay" — orders.md § 5 (reader 2)'
broken "smaller with no quote" "part that is answered" "$W" "$Q" "$SE" "$NE" "$NO" '- second reader: smaller — ask: are the tags copied? (reader 2)'
broken "open with no reason" "open. with no reason" "$W" "$Q" "$SE" "$NE" "$NO" "- second reader: open (reader 2)"
broken "number used twice" "used twice" "$W" "$Q" "$SE" "$NE" "$NO" "$OP" "$Q" "$SE" "$NE" "$NO" "$OP"
broken "no question" "has no question" "$W" "nothing here"
broken "one bad question stops them all" "nothing is sent" "$W" "$Q" "$SE" "$NE" "$NO" "$OP" "## Q2 · Who may copy?" "$SE" "$NE" "$NO"
# 4
d=$(card arabic "writer: الدارس" "## Q1 · هل النسخة تأخذ الخصم؟" "- searched: البطاقة وتعليقاتها · نسخة، خصم" \
  "- nearest: «النسخة طلب جديد» — ملف الطلبات § 4" "- not enough because: لا يذكر الخصم" \
  "- second reader: answered — «الخصم المكتوب يدويا لا ينسخ» — تعليق 2026-01-04 (قارئ ثان)")
expect 0 "arabic quotes" "$d" "1 written, 1 dropped, 0 to send"
LQ=$(printf '\342\200\234'); RQ=$(printf '\342\200\235')   # curly quotes, spelled out for shellcheck
d=$(card wrapped "$W" "$Q" "$SE" "- nearest: ${LQ}a copied order" "  is a new order${RQ} — orders.md § 4" "$NO" "$OP")
expect 0 "curly quotes, wrapped value" "$d" "a copied order is a new order — orders.md § 4"
# 5
d=$(card fenced "$W" '```' "## Q9 · an example" '```' "$Q" "$SE" "$NE" "$NO" "$OP"); expect 0 "fenced ignored" "$d" "1 written"
d=$(card unclosed "$W" "$Q" "$SE" "$NE" "$NO" "$OP" '```' "## Q2 · x"); expect 1 "unclosed fence" "$d" "never closed"
# 6
out="$(python3 "$S" "$T/three" --json)"; rc=$?
if [[ $rc -eq 0 ]] && python3 -c 'import json,sys; d=json.load(sys.stdin); assert [q["id"] for q in d["send"]]==["Q1","Q3"] and d["answered"][0]["id"]=="Q2" and not d["problems"]' <<<"$out"; then ok; else bad "--json: rc $rc — $out"; fi
python3 "$S" "$T/broken1" --json >/dev/null 2>&1; [[ $? -eq 1 ]] && ok || bad "--json does not fail a broken file"
# 7
expect 2 "missing path" "$T/does-not-exist/questions.md"
if cmp -s "$S" "$ROOT/templates/repo-baseline/.claude/scripts/questions-check.py"; then ok; else bad "project copy differs from scripts/questions-check.py"; fi
# 8 control
d=$(card control "$W" "$Q"); python3 "$S" "$d" >/dev/null 2>&1; [[ $? -ne 0 ]] && ok || bad "control: a bare question passed"

echo "questions-check: $pass passed, $fail failed"
[[ $fail -eq 0 ]]
