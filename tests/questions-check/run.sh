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
#   7. A question that goes out explains itself: no `today`, no `example`, no number in it, fewer than
#      two options, none recommended, or "as today" (English, Arabic) in any part → FAIL. An
#      answered one needs none of these. English and Arabic options are read; what explains it prints.
#   8. A missing path → exit 2. The project copy and the global copy are byte-identical.
#   9. Control: a failing file must not pass.
#  10. "It is not mentioned" is no reason; `leans` is told and not sent.
#  12. At the stop, it holds a message that offers to mend a fault or asks of the business with no fresh record, once.
#  11. questions-gate.sh stops a file or a card comment that asks without a passing record as long.
#
# Usage:  bash tests/questions-check/run.sh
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
TO='- today: the copy is made with every item and at the listed price; the typed discount is dropped'
EX='- example: an order of 100 with 20 off is copied as 100'
OT='- options: a) the copy keeps the discount: 80 (recommended) b) it is dropped: 100'
TH='- third reader: open — searched again, no sentence decides it (reader 3)'
OP='- second reader: open — § 4 covers the items only, no sentence names the discount (reader 2)'$'\n'"$TH"

# 1
mkdir -p "$T/none"; expect 0 "no file" "$T/none" "none"; expect 1 "required" "$T/none" "FAIL" --required
# 2
d=$(card three "$W" "" "$Q" "$TO" "$EX" "$OT" "$SE" "$NE" "$NO" "$OP" "" \
  "## Q2 · Which roles may copy an order?" "$SE" "$NE" "$NO" \
  '- second reader: answered — "whoever may create an order may copy it" — roles.md § 2 (reader 2)' "" \
  "## Q3 · What happens to the notes and the tags?" "$TO" "$EX" "$OT" "$SE" "$NE" "$NO" \
  '- second reader: smaller — ask: are the tags copied? · "notes stay with the first order" — comment 2026-01-04 (reader 2)' \
  '- third reader: smaller — ask: are the tags copied? · "notes stay with the first order" — comment 2026-01-04 (reader 3)')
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
broken "no searched line" "no .searched" "$W" "$Q" "$TO" "$EX" "$OT" "$NE" "$NO" "$OP"
broken "no nearest line" "no .nearest" "$W" "$Q" "$TO" "$EX" "$OT" "$SE" "$NO" "$OP"
broken "no reason line" "no .not enough because" "$W" "$Q" "$TO" "$EX" "$OT" "$SE" "$NE" "$OP"
broken "no second reader line" "no .second reader" "$W" "$Q" "$TO" "$EX" "$OT" "$SE" "$NE" "$NO"
broken "placeholder" "placeholder" "$W" "$Q" "$TO" "$EX" "$OT" "$SE" "$NE" "- not enough because: <one line>" "$OP"
broken "no words searched" "names no words" "$W" "$Q" "$TO" "$EX" "$OT" "- searched: the card" "$NE" "$NO" "$OP"
broken "nearest with no quote" "no quote with its place" "$W" "$Q" "$TO" "$EX" "$OT" "$SE" "- nearest: orders.md § 4" "$NO" "$OP"
broken "nearest with no place" "no quote with its place" "$W" "$Q" "$TO" "$EX" "$OT" "$SE" '- nearest: "a copied order is a new order"' "$NO" "$OP"
broken "no verdict" "no verdict" "$W" "$Q" "$TO" "$EX" "$OT" "$SE" "$NE" "$NO" "- second reader: looked at it (reader 2)"
broken "no reader named" "does not say who" "$W" "$Q" "$TO" "$EX" "$OT" "$SE" "$NE" "$NO" "- second reader: open — no sentence names it"
broken "the writer read it again" "is the writer" "$W" "$Q" "$TO" "$EX" "$OT" "$SE" "$NE" "$NO" "- second reader: open — no sentence names it (Study Agent)"
broken "no writer line" "no .writer:. line" "$Q" "$TO" "$EX" "$OT" "$SE" "$NE" "$NO" "$OP"
broken "answered with no quote" "answered. with no quote" "$W" "$Q" "$TO" "$EX" "$OT" "$SE" "$NE" "$NO" "- second reader: answered — roles.md says so (reader 2)"
broken "answered with no place" "answered. with no quote" "$W" "$Q" "$TO" "$EX" "$OT" "$SE" "$NE" "$NO" '- second reader: answered — "whoever may create may copy" (reader 2)'
broken "smaller with no ask" "what is left to ask" "$W" "$Q" "$TO" "$EX" "$OT" "$SE" "$NE" "$NO" '- second reader: smaller — "notes stay" — orders.md § 5 (reader 2)'
broken "smaller with no quote" "part that is answered" "$W" "$Q" "$TO" "$EX" "$OT" "$SE" "$NE" "$NO" '- second reader: smaller — ask: are the tags copied? (reader 2)'
broken "open with no reason" "open. with no reason" "$W" "$Q" "$TO" "$EX" "$OT" "$SE" "$NE" "$NO" "- second reader: open (reader 2)"
broken "number used twice" "used twice" "$W" "$Q" "$TO" "$EX" "$OT" "$SE" "$NE" "$NO" "$OP" "$Q" "$TO" "$EX" "$OT" "$SE" "$NE" "$NO" "$OP"
broken "no question" "has no question" "$W" "nothing here"
broken "one bad question stops them all" "nothing is sent" "$W" "$Q" "$TO" "$EX" "$OT" "$SE" "$NE" "$NO" "$OP" "## Q2 · Who may copy?" "$SE" "$NE" "$NO"
# 4
d=$(card arabic "writer: الدارس" "## Q1 · هل النسخة تأخذ الخصم؟" "- searched: البطاقة وتعليقاتها · نسخة، خصم" \
  "- nearest: «النسخة طلب جديد» — ملف الطلبات § 4" "- not enough because: يحتمل نسخ الخصم أو حذفه" \
  "- second reader: answered — «الخصم المكتوب يدويا لا ينسخ» — تعليق 2026-01-04 (قارئ ثان)")
expect 0 "arabic quotes" "$d" "1 written, 1 dropped, 0 to send"
LQ=$(printf '\342\200\234'); RQ=$(printf '\342\200\235')   # curly quotes, spelled out for shellcheck
d=$(card wrapped "$W" "$Q" "$TO" "$EX" "$OT" "$SE" "- nearest: ${LQ}a copied order" "  is a new order${RQ} — orders.md § 4" "$NO" "$OP")
expect 0 "curly quotes, wrapped value" "$d" "a copied order is a new order — orders.md § 4"
# 5
d=$(card fenced "$W" '```' "## Q9 · an example" '```' "$Q" "$TO" "$EX" "$OT" "$SE" "$NE" "$NO" "$OP"); expect 0 "fenced ignored" "$d" "1 written"
d=$(card unclosed "$W" "$Q" "$TO" "$EX" "$OT" "$SE" "$NE" "$NO" "$OP" '```' "## Q2 · x"); expect 1 "unclosed fence" "$d" "never closed"
# 6
out="$(python3 "$S" "$T/three" --json)"; rc=$?
if [[ $rc -eq 0 ]] && python3 -c 'import json,sys; d=json.load(sys.stdin); assert [q["id"] for q in d["send"]]==["Q1","Q3"] and d["answered"][0]["id"]=="Q2" and not d["problems"]' <<<"$out"; then ok; else bad "--json: rc $rc — $out"; fi
python3 "$S" "$T/broken1" --json >/dev/null 2>&1; [[ $? -eq 1 ]] && ok || bad "--json does not fail a broken file"
# 7
SR=("$SE" "$NE" "$NO" "$OP")
broken "no today line" "no .today:. line" "$W" "$Q" "$EX" "$OT" "${SR[@]}"
broken "no example line" "no .example:. line" "$W" "$Q" "$TO" "$OT" "${SR[@]}"
broken "no options line" "no .options:. line" "$W" "$Q" "$TO" "$EX" "${SR[@]}"
broken "example with no number" "example:. has no number" "$W" "$Q" "$TO" "- example: an order is copied" "$OT" "${SR[@]}"
broken "one option" "fewer than two choices" "$W" "$Q" "$TO" "$EX" "- options: a) keep it (recommended)" "${SR[@]}"
broken "none recommended" "marks none" "$W" "$Q" "$TO" "$EX" "- options: a) keep it b) drop it" "${SR[@]}"
broken "as today" "write what happens" "$W" "$Q" "$TO" "$EX" "- options: a) keep it (recommended) b) as today" "${SR[@]}"
broken "as today in arabic" "write what happens" "$W" "$Q" "$TO" "$EX" "- options: أ) يتشال (المقترح) ب) يفضل زي النهارده" "${SR[@]}"
broken "today is a placeholder" "today:. still holds" "$W" "$Q" "- today: <what the product does now>" "$EX" "$OT" "${SR[@]}"
d=$(card answered-bare "$W" "$Q" "$SE" "$NE" "$NO" '- second reader: answered — "the copy has no discount" — orders.md § 5 (reader 2)')
expect 0 "an answered question explains nothing" "$d" "1 dropped, 0 to send"
d=$(card explained "$W" "## Q1 · الخصم يتنسخ؟" "- today: النسخة بتتعمل بالسعر الأصلي والخصم بيتشال" "- example: طلب بـ100 وخصم 20 بيتنسخ بـ100" \
  "- options:" "  أ) الخصم يتنسخ: 80 (المقترح)" "  ب) الخصم يتشال: 100" "${SR[@]}")
expect 0 "arabic options on their own lines" "$d" "options: أ\) الخصم يتنسخ"
expect 0 "what explains it is printed" "$d" "today: النسخة"
# 13. What the second reader could not answer goes to a third, and what the third says holds.
O2='- second reader: open — no sentence names it (reader 2)'
broken "no third reader" "no .third reader" "$W" "$Q" "$TO" "$EX" "$OT" "$SE" "$NE" "$NO" "$O2"
broken "the second read it twice" "third reader is the second reader" "$W" "$Q" "$TO" "$EX" "$OT" "$SE" "$NE" "$NO" "$O2" "- third reader: open — sure of it (Reader 2)"
broken "the writer is the third" "third reader is the writer" "$W" "$Q" "$TO" "$EX" "$OT" "$SE" "$NE" "$NO" "$O2" "- third reader: open — sure of it (study agent)"
broken "the third gives no verdict" "third reader:. gives no verdict" "$W" "$Q" "$TO" "$EX" "$OT" "$SE" "$NE" "$NO" "$O2" "- third reader: agreed (reader 3)"
d=$(card third-finds "$W" "$Q" "$SE" "$NE" "$NO" "$O2" '- third reader: answered — "a typed discount is never copied" — orders.md § 9 (reader 3)')
expect 0 "the third finds the answer: nobody is asked" "$d" "1 dropped, 0 to send"
# 10. "Not mentioned" is no reason; two results are. A sentence that leans is told, not sent.
MO=("$W" "$Q" "$TO" "$EX" "$OT" "$SE" "$NE")
broken "not mentioned is no reason" "put the case through the general rule" "${MO[@]}" "- not enough because: the file does not mention this case" "$OP"
broken "not mentioned, in arabic" "put the case through the general rule" "${MO[@]}" "- not enough because: الملف ما ذكرش الحالة دي" "$OP"
d=$(card two-results "${MO[@]}" "- not enough because: it does not mention a typed discount: § 4 gives 80 or 100" "$OP"); expect 0 "two results are a reason" "$d" "1 to send"
d=$(card leans "$W" "$Q" "$SE" "$NE" "$NO" '- second reader: leans — the discount is dropped · "a copied order is a new order" — orders.md § 4 (reader 2)')
expect 0 "leans is told, not sent" "$d" 'the discount is dropped: "a copied order is a new order"'
expect 0 "leans is not counted to send" "$d" "1 dropped, 0 to send"
broken "leans with no quote" "leans. with no quote" "$W" "$Q" "$SE" "$NE" "$NO" "- second reader: leans — the discount is dropped (reader 2)"
broken "leans with no result" "does not say what is done" "$W" "$Q" "$SE" "$NE" "$NO" '- second reader: leans — "a copied order is a new order" — orders.md § 4 (reader 2)'
# 11. A file about to be sent.
G="$ROOT/templates/repo-baseline/.claude/hooks/questions-gate.sh"
gate() { # gate <want-rc> <name> <payload> [grep]
  local out rc; out="$(cd "$T" && printf '%s' "$3" | bash "$G" 2>&1)"; rc=$?
  if [[ $rc -ne $1 ]] || { [[ -n "${4:-}" ]] && ! grep -qE -- "$4" <<<"$out"; }; then bad "gate, $2: rc $rc, want $1 — $out"; else ok; fi
}
send() { printf '{"tool_name":"SendUserFile","cwd":"%s","tool_input":{"files":["%s"]}}' "$T" "$1"; }
mkdir -p "$T/out"
printf '%s\n' '# Reply' '' '# مطلوب منكم' '' '1. **الخصم يتنسخ؟**' '   مثال: 80' '2. **الوسوم؟**' '' '# التنفيذ' '1. تم' > "$T/out/reply.md"
printf '%s\n' '# Reply' '## Answers to your questions' '1. yes' '2. no' > "$T/out/answers.md"
printf '%s\n' '<h2>Questions</h2><ol><li>Is it copied?</li></ol><h2>Done</h2><li>x</li>' > "$T/out/page.html"
gate 2 "no record" "$(send out/reply.md)" "asks 2 question"
gate 2 "a page" "$(send out/page.html)" "asks 1 question"
gate 0 "answers are not questions" "$(send out/answers.md)"
gate 0 "a file that is not there" "$(send out/none.md)"
gate 0 "a payload that does not parse" "{"
cp "$T/explained/questions.md" "$T/out/reply.questions.md"; gate 2 "a record with fewer" "$(send out/reply.md)" "lets 1 out"
cp "$T/three/questions.md" "$T/out/reply.questions.md"; gate 0 "a whole record" "$(send out/reply.md)"
cp "$T/broken1/questions.md" "$T/out/reply.questions.md"; gate 2 "a record that fails" "$(send out/reply.md)" "does not pass"
rm "$T/out/reply.questions.md"; cp "$T/three/questions.md" "$T/out/questions.md"; gate 0 "the folder's record" "$(send out/reply.md)"
rm "$T/out/questions.md"
post() { printf '{"tool_name":"Bash","cwd":"%s","tool_input":{"command":"%s"}}' "$T" "$1"; }
gate 2 "a comment on a card" "$(post 'curl -X POST https://api.trello.com/1/cards/x/actions/comments --data-urlencode text@out/reply.md')"
gate 0 "a command that posts nothing" "$(post 'grep -c . @out/reply.md')"
mkdir -p "$T/.claude"; touch "$T/.claude/.no-questions-gate"; gate 0 "opted out" "$(send out/reply.md)"; rm "$T/.claude/.no-questions-gate"
# 12. What a last message asks of the person, and the record that lets it end.
end() { python3 -c 'import json,sys; print(json.dumps({"hook_event_name":"Stop","cwd":sys.argv[1],"stop_hook_active":sys.argv[3]=="1","last_assistant_message":sys.argv[2]}))' "$T" "$1" "${2:-0}"; }
offer="$(end 'التلاتة غلط. أصلّح التلاتة وأرفعهم على الستيج؟')"
gate 2 "a fault offered, nobody looked" "$offer" "is it a fault, or was it chosen"
gate 2 "the same in English" "$(end 'Two faults. Do you want me to fix them?')" "findings.md"
gate 0 "stopped once, not twice" "$(end 'أصلّح التلاتة؟' 1)"
gate 0 "a word for a merge" "$(end 'خلصت واتجربت. أرفعهم على الستيج؟')"
gate 0 "told, not asked" "$(end 'صلّحت الغلطة وجربتها.')"
gate 0 "a fence is not the message" "$(end "$(printf 'كده تمام.\n```\nshall I fix it?\n```')")"
gate 2 "a question of the business" "$(end 'سؤال بيزنس: المقاس اللي ملوش تكلفة نحسبه بكام؟')" "what already answers it"
gate 2 "choices with a pick" "$(end "$(printf 'الخصم يتنسخ؟\nأ) يتنسخ (المقترح)\nب) يتشال')")" "questions.md"
mkdir -p "$T/ops-local/2-faults" "$T/ops-local/2-questions"
printf '%s\n' 'writer: a tester' > "$T/ops-local/2-faults/findings.md"; gate 2 "a record that does not pass" "$offer" "findings.md"
printf '%s\n' 'const kept = 1;' > "$T/a.ts"
printf '%s\n' 'writer: a tester' 'kinds: one — a.ts:1' '' '## F1 · When a name is refused, the old one is removed instead of kept' '- code: a.ts:1' \
  '- proof: technical — a.ts:1 : the old name was gone after the refusal' '- chosen?: rules, tests · domain, replace → none' '- covers: one yes' '- touches: saved data' \
  '- second reader: fault — nobody could want both lost (reader 2)' '- third reader: fault — the name is lost for good (reader 3)' > "$T/ops-local/2-faults/findings.md"
gate 0 "a record that passes" "$offer"
touch -t 202001010000 "$T/ops-local/2-faults/findings.md"; gate 2 "a record of another day" "$offer"
cp "$T/three/questions.md" "$T/ops-local/2-questions/questions.md"; gate 0 "a question with its record" "$(end 'سؤال بيزنس: نحسبه بكام؟')"
# 8
expect 2 "missing path" "$T/does-not-exist/questions.md"
if cmp -s "$S" "$ROOT/templates/repo-baseline/.claude/scripts/questions-check.py"; then ok; else bad "project copy differs from scripts/questions-check.py"; fi
# 9 control
d=$(card control "$W" "$Q"); python3 "$S" "$d" >/dev/null 2>&1; [[ $? -ne 0 ]] && ok || bad "control: a bare question passed"

echo "questions-check: $pass passed, $fail failed"
[[ $fail -eq 0 ]]
