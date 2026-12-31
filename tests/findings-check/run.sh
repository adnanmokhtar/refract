#!/usr/bin/env bash
# tests/findings-check/run.sh — pins findings-check.py: a fault is told or counted only with its proof,
# the search for a sign it was chosen, the kinds it covers and a second reader
# (refute-before-report.md § 0).
#
# Usage:  bash tests/findings-check/run.sh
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
S="$ROOT/scripts/findings-check.py"
T="$(mktemp -d "${TMPDIR:-/tmp}/findings-check.XXXXXX")" || exit 1
trap 'rm -rf "$T"' EXIT
pass=0; fail=0
ok()  { pass=$((pass+1)); }
bad() { fail=$((fail+1)); echo "FAIL: $*"; }
expect() { # expect <want-rc> <name> <grep> <line>…
  local want="$1" name="$2" pat="$3" out rc; shift 3
  printf '%s\n' "$@" > "$T/findings.md"
  out="$(python3 "$S" "$T" --repo="$T/repo" 2>&1)"; rc=$?
  if [[ $rc -ne $want ]]; then bad "$name: rc $rc, want $want — $out"; return; fi
  if ! grep -qE -- "$pat" <<<"$out"; then bad "$name: output lacks /$pat/ — $out"; return; fi
  ok
}
mkdir -p "$T/repo/src" "$T/repo/ai"
printf 'a storage order\npays its own shipping\nuntil it is delivered\n' > "$T/repo/ai/business-rules.md"
printf 'line one\nshipping = 0  // the merchant pays\nline three\n' > "$T/repo/src/order.ts"
printf 'shipping = fee\n' > "$T/repo/src/edit.ts"

W='writer: scan agent'
K='kinds: storage, marketing — ai/business-rules.md:1'
R='## F1 · When a storage order is created, shipping is 0 instead of the fee'
C='- code: src/order.ts:2'
P='- proof: written — "a storage order pays its own shipping" — ai/business-rules.md:1'
H='- chosen?: order.ts, its commit, business-rules.md · shipping, fee, free → none'
O='- covers: storage yes; marketing no — the platform pays it'
N='- touches: none'
M='- touches: money, saved data'
V3='- third reader: fault — read the rule and the code again, nothing excuses it (reader 3)'
V='- second reader: fault — the rule names storage orders and nothing exempts them (reader 2)'
ASK='- second reader: ask — today the fee is 0 for marketing too; is that meant? (reader 2)'

expect 0 "written proof, quote across lines" "1 candidates → 1 faults, 0 to ask, 0 chosen" "$W" "$K" "$R" "$C" "$P" "$H" "$O" "$N" "$V"
expect 0 "sibling proof" "1 faults" "$W" "$K" "$R" "$C" '- proof: sibling — "pays its own shipping" — ai/business-rules.md:2 · src/edit.ts:1' "$H" "$O" "$N" "$V"
expect 0 "technical proof" "1 faults" "$W" "$K" "$R" "$C" '- proof: technical — npx jest order.spec : expected 50, received 0' "$H" "$O" "$N" "$V"
expect 0 "one kind of customer" "1 faults" "$W" 'kinds: one — ai/business-rules.md:1' "$R" "$C" "$P" "$H" '- covers: one yes' "$N" "$V"
expect 0 "no proof is a question" "0 faults, 1 to ask" "$W" "$K" "$R" "$C" '- proof: none found' "$H" '- covers: storage yes; marketing unread' "$N" "$ASK"
expect 0 "a sign decides chosen" "0 faults, 0 to ask, 1 chosen" "$W" "$K" "$R" "$C" '- proof: none found' \
  '- chosen?: order.ts · shipping → "the merchant pays" — src/order.ts:2' "$O" "$N" '- second reader: chosen — the comment and its card say so (reader 2)'
expect 0 "arabic" "1 faults" "writer: الفاحص" 'kinds: تخزين — البطاقة' '## F1 · الشحن صفر بدل الرسوم' "$C" \
  '- proof: written — «التاجر يدفع الشحن» — بطاقة 2026-12-01' '- chosen?: الكود والبطاقات · شحن → none' '- covers: تخزين yes' "$N" '- second reader: fault — القاعدة صريحة (قارئ ثان)'

# Where a mend changes money, a right, the stock or saved records, two readers call it a fault, or nothing is mended.
TWO=("$W" "$K" "$R" "$C" "$P" "$H" "$O")
expect 0 "two readers agree on money" "1 faults" "${TWO[@]}" "$M" "$V" "$V3"
expect 0 "they differ: it is asked" "0 faults, 1 to ask" "${TWO[@]}" "$M" "$V" '- third reader: ask — is the fee dropped for the first order only? (reader 3)'
expect 0 "the third finds it was chosen" "0 faults, 0 to ask, 1 chosen" "${TWO[@]}" "$M" "$V" '- third reader: chosen — "the merchant pays" — src/order.ts:2 (reader 3)'
expect 0 "what is not a fault needs no third" "1 to ask" "${TWO[@]}" "$M" "$ASK"
expect 1 "money with one reader" "no .third reader" "${TWO[@]}" "$M" "$V"
expect 1 "the second is the third" "third reader is the second reader" "${TWO[@]}" "$M" "$V" "- third reader: fault — sure (Reader 2)"
expect 1 "the third says chosen with no quote" "no quote that says so" "${TWO[@]}" "$M" "$V" "- third reader: chosen — it seems meant (reader 3)"
expect 1 "touches nothing known" "touches:. is none" "${TWO[@]}" "- touches: the price page" "$V"
expect 1 "no touches line" "no .touches" "${TWO[@]}" "$V"
expect 1 "no writer" "no .writer" "$K" "$R" "$C" "$P" "$H" "$O" "$N" "$V"
expect 1 "no kinds" "no .kinds" "$W" "$R" "$C" "$P" "$H" "$O" "$N" "$V"
expect 1 "no code line" "no .code" "$W" "$K" "$R" "$P" "$H" "$O" "$N" "$V"
expect 1 "no proof line" "no .proof" "$W" "$K" "$R" "$C" "$H" "$O" "$N" "$V"
expect 1 "no search for a sign" "no .chosen" "$W" "$K" "$R" "$C" "$P" "$O" "$N" "$V"
expect 1 "no second reader" "no .second reader" "$W" "$K" "$R" "$C" "$P" "$H" "$O" "$N"
expect 1 "placeholder" "placeholder" "$W" "$K" "$R" "$C" "- proof: written — <quote>" "$H" "$O" "$N" "$V"
expect 1 "fault with no proof" "the outcome is .ask" "$W" "$K" "$R" "$C" "- proof: it looks wrong" "$H" "$O" "$N" "$V"
expect 1 "written with no quote" "no quote and its place" "$W" "$K" "$R" "$C" "- proof: written — the rules say so" "$H" "$O" "$N" "$V"
expect 1 "sibling with no rule" "no quote and its place" "$W" "$K" "$R" "$C" "- proof: sibling — src/edit.ts:1 charges it" "$H" "$O" "$N" "$V"
expect 1 "sibling with no site" "names no path:line" "$W" "$K" "$R" "$C" '- proof: sibling — "pays its own shipping" — the card of 2026-12-01' "$H" "$O" "$N" "$V"
expect 1 "technical with no result" "does not say what" "$W" "$K" "$R" "$C" "- proof: technical — could race" "$H" "$O" "$N" "$V"
expect 1 "search with no words" "places" "$W" "$K" "$R" "$C" "$P" "- chosen?: looked" "$O" "$N" "$V"
expect 1 "a kind left out" "nothing about marketing" "$W" "$K" "$R" "$C" "$P" "$H" "- covers: storage yes" "$N" "$V"
expect 1 "an unread kind told as a fault" "marketing is unread" "$W" "$K" "$R" "$C" "$P" "$H" "- covers: storage yes; marketing unread" "$N" "$V"
expect 1 "covers no kind" "covers no kind" "$W" "$K" "$R" "$C" "$P" "$H" "- covers: storage no — exempt; marketing no — exempt" "$N" "$V"
expect 1 "the finder read it again" "is the writer" "$W" "$K" "$R" "$C" "$P" "$H" "$O" "$N" "- second reader: fault — certain (Scan Agent)"
expect 1 "ask with no question" "no reason or question" "$W" "$K" "$R" "$C" "$P" "$H" "$O" "$N" "- second reader: ask (reader 2)"
expect 1 "chosen with no quote" "no quote that says so" "$W" "$K" "$R" "$C" "$P" "$H" "$O" "$N" "- second reader: chosen — it seems meant (reader 2)"
expect 1 "invented quote" "is not in ai/business-rules.md" "$W" "$K" "$R" "$C" '- proof: written — "shipping is always free" — ai/business-rules.md:1' "$H" "$O" "$N" "$V"
expect 1 "invented file" "does not exist" "$W" "$K" "$R" "- code: src/none.ts:4" "$P" "$H" "$O" "$N" "$V"
expect 1 "invented line" "has no line 90" "$W" "$K" "$R" "- code: src/order.ts:90" "$P" "$H" "$O" "$N" "$V"
expect 1 "number used twice" "used twice" "$W" "$K" "$R" "$C" "$P" "$H" "$O" "$N" "$V" "$R" "$C" "$P" "$H" "$O" "$N" "$V"
expect 1 "one bad row stops the count" "no list and no count" "$W" "$K" "$R" "$C" "$P" "$H" "$O" "$N" "$V" "## F2 · x"
expect 1 "a bare list of faults" "no row" "40 faults, 30 I can fix alone"

python3 "$S" "$T/nowhere" >/dev/null 2>&1; [[ $? -eq 2 ]] && ok || bad "missing path: want 2"
for f in findings-check questions-check; do
  cmp -s "$ROOT/scripts/$f.py" "$ROOT/templates/repo-baseline/.claude/scripts/$f.py" && ok || bad "project copy of $f.py differs"
done
echo "findings-check: $pass passed, $fail failed"
[[ $fail -eq 0 ]]
