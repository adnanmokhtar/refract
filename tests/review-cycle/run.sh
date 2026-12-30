#!/usr/bin/env bash
# tests/review-cycle/run.sh — pins review-cycle.py: parts come in turn, one that holds is not shown again in its round, one left
# open comes first, the round closes when all hold and the next begins from the first part, and the file's other text stays.
#
# Usage:  bash tests/review-cycle/run.sh
# Exit:   0 every check holds · 1 any check failed · 2 python3 is missing.
set -uo pipefail
# Windows (Git Bash): Python ends its lines with CRLF, and `python3` is often the shop's empty stub beside a real `python`.
[[ ! ${OSTYPE:-} =~ ^(msys|cygwin) ]] || python3() {
  local p; p=$(type -P python3) || p=""
  case "$p" in "" | */WindowsApps/*) p=python ;; esac
  PYTHONUTF8=1 "$p" "$@" | tr -d '\r'; return "${PIPESTATUS[0]}"
}
export LC_ALL=C
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
command -v python3 >/dev/null 2>&1 || { echo "needs python3"; exit 2; }
W=$(mktemp -d "${TMPDIR:-/tmp}/review-cycle.XXXXXX") || exit 1; trap 'rm -r "$W"' EXIT
pass=0; fail=0; F="$W/reviews.md"
ok() { if [ "$1" = "$2" ]; then pass=$((pass+1)); else fail=$((fail+1)); echo "FAIL  $3 — got '$1', expected '$2'"; fi; }
rc_() { out="$(python3 "$ROOT/scripts/review-cycle.py" "$F" "$@" 2>&1)"; rc=$?; }

cmp -s "$ROOT/scripts/review-cycle.py" "$ROOT/templates/repo-baseline/.claude/scripts/review-cycle.py"; ok $? 0 "the project's copy is the same file"
rc_ ; ok "$rc" 2 "no verb is a usage error"
rc_ next; ok "$rc" 1 "a file with no round says to start one"
printf '# Reviews\n\n| 2026-01-01 | 3 |\n' > "$F"
rc_ start "one; two; three"; ok "$out" "3 parts, round 1" "the parts are taken"
rc_ next 2; ok "$out" "$(printf 'one\ntwo\nround 1: 0 of 3 hold')" "parts come in turn"
rc_ mark one holds "card 7, 6 min"; ok "$out" "1 of 3 hold in round 1" "a part that holds is counted"
rc_ mark three open "nobody | asks"; rc_ next 2
ok "$(printf '%s' "$out" | head -1 | sed 's/open [0-9-]*:/open:/')" "three: left open: nobody / asks" "a part left open comes first, its bar made safe"
ok "$(printf '%s\n' "$out" | sed -n 2p)" "two" "then the one nobody looked at, and not the one that holds"
rc_ mark four holds "x"; ok "$rc" 1 "an unknown part is refused"
rc_ mark two holds ""; ok "$rc" 2 "a part does not hold on nothing"
rc_ start "one; four"; ok "$out" "4 parts, round 1" "a new part joins, an old one keeps its mark"
for p in two three four; do rc_ mark "$p" holds "seen"; done
case "$out" in *"the round is closed"*) ok 0 0 "" ;; *) ok "$out" "closed" "the round closes when all hold" ;; esac
rc_ next; ok "$out" "$(printf 'one\nround 2: 0 of 4 hold')" "the next round begins from the first part"
ok "$(grep -c '^- Round 1: .*every part held$' "$F")" 1 "the closed round keeps one line"
ok "$(head -3 "$F" | tail -1)" "| 2026-01-01 | 3 |" "the rest of the file is left as it was"

echo "review-cycle: $pass passed, $fail failed"
[ "$fail" = 0 ]
