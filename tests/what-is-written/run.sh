#!/usr/bin/env bash
# tests/what-is-written/run.sh — pins what-is-written.py: one search finds a decision wherever it stands.
#   1. A rule, a card, a decision, a person's own file git ignores, a test's name, a comment and a screen's text are each found.
#   2. The words of another language count as the same word; Arabic letters and the article are read as one form.
#   3. A place that holds every word comes before one that holds some; less than half is not told.
#   4. `--at` prints the comment beside the line, the commit that wrote it and the tests that name its file.
#   5. Nothing found → exit 1 and says it is no proof; no words → exit 2; `skip` is honoured; the two copies are one.
#   6. Where a pool of processes is refused, it answers all the same.
# Usage:  bash tests/what-is-written/run.sh
set -uo pipefail
# Windows (Git Bash): Python ends its lines with CRLF, and `python3` is often the shop's empty stub beside a real `python`.
[[ ! ${OSTYPE:-} =~ ^(msys|cygwin) ]] || python3() {
  local p; p=$(type -P python3) || p=""
  case "$p" in "" | */WindowsApps/*) p=python ;; esac
  PYTHONUTF8=1 "$p" "$@" | tr -d '\r'; return "${PIPESTATUS[0]}"
}
export LC_ALL=C.UTF-8 2>/dev/null || export LC_ALL=C
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
S="$ROOT/scripts/what-is-written.py"
T="$(mktemp -d)" # a few small files, left for the system to clear: this test deletes nothing
pass=0; fail=0
ok()  { pass=$((pass+1)); }
bad() { fail=$((fail+1)); echo "FAIL: $*"; }
want() { # want <rc> <name> <grep> <args…>
  local rc out; out=$(cd "$T" && python3 "$S" "${@:4}" 2>&1); rc=$?
  if [[ $rc -eq $1 ]] && grep -qE -- "$3" <<<"$out"; then ok; else bad "$2: rc $rc, want $1 and /$3/ — $(head -c 400 <<<"$out")"; fi
}
cd "$T" || exit 1
git init -q . && git config user.email t@t && git config user.name t && git config core.autocrlf false
mkdir -p ai/cards docs/decisions src test src/i18n mail .claude old
printf '%s\n' '# Rules' '' '- A receipt lands in the supplier currency.' '- A payment is dated by the day it was made.' '- A shop holds one supplier.' > ai/business-rules.md
printf '%s\n' '| D3 | A currency field on the receipt form | not in this round |' > ai/cards/12.md
printf '%s\n' 'We keep the rounding of the engine.' > docs/decisions/0001-rounding.md
printf '%s\n' '// The old address stays until the new one is verified.' 'export const keep = 1;' > src/address.ts
printf '%s\n' "it('a refused parcel pays no commission', () => {" '  expect(1).toBe(1);' '});' "import '../src/address';" > test/address.spec.ts
printf '%s\n' '{' '  "low": "Only the shelf is counted"' '}' > src/i18n/en.json
printf '%s\n' '- الخصم بيتنسخ مع الطلب' > mail/reply.md
printf '%s\n' '- The parcel commission of old times' > old/notes.md
printf '%s\n' 'mail/' > .gitignore
printf '%s\n' '{"also": ["mail", "old"], "skip": ["old"]}' > .claude/written.json
git add -A && git commit -qm "feat: the address is kept on purpose"

want 0 "a rule"            '^rule ai/business-rules.md:3$' supplier currency receipt
want 0 "a card"            '^card ai/cards/12.md:1' supplier currency receipt
want 0 "a decision"        '^decision docs/decisions/0001' rounding engine
want 0 "a test's name"     '^test test/address.spec.ts:1' refused commission
want 0 "a comment"         '^comment src/address.ts:1' address verified
want 0 "a screen's text"   '^text src/i18n/en.json:2' shelf counted
want 0 "an ignored folder" '^person mail/reply.md:1' 'discount|خصم' 'copied|بيتنسخ'
want 0 "arabic forms"      '^person mail/reply.md:1' 'الخصم' 'طلب'
want 0 "either language"   '^rule ai/business-rules.md:3$' 'مورد|supplier' 'عملة|currency'
want 0 "what it lacks"     'without: supplier' supplier currency receipt
out=$(python3 "$S" supplier currency receipt)
[[ "$(head -1 <<<"$out")" == "rule ai/business-rules.md:3" ]] && ok || bad "the whole match is not first"
grep -q "business-rules.md:5" <<<"$out" && bad "one word of three was told" || ok
want 0 "beside the line"   'comment src/address.ts:1' --at=src/address.ts:2
want 0 "who wrote it"      'kept on purpose' --at=src/address.ts:2
want 0 "the tests of it"   'test names it  test/address.spec.ts' --at=src/address.ts:2
want 1 "nothing"           'no proof' zebra
want 2 "no words"          'Usage' --limit=3
grep -q "old/notes" <<<"$(python3 "$S" parcel commission)" && bad "a skipped folder was read" || ok
# A machine that refuses a pool of processes (a sandbox) still answers, only slower: enough files here for a pool to be asked for.
mkdir -p many && (cd many && for n in $(seq 1 450); do echo "// note $n" > "f$n.ts"; done) && git add many
printf '%s\n' 'import concurrent.futures as c, runpy, sys' 'def refused(*a, **k): raise PermissionError(1, "Operation not permitted")' \
  'c.ProcessPoolExecutor = refused' 'sys.argv = sys.argv[1:]' 'runpy.run_path(sys.argv[0], run_name="__main__")' > .claude/refused.py
out=$(python3 .claude/refused.py "$S" supplier currency receipt 2>&1)
grep -q "^rule ai/business-rules.md:3$" <<<"$out" && ok || bad "no pool, no answer: $(tail -1 <<<"$out")"
cmp -s "$S" "$ROOT/templates/repo-baseline/.claude/scripts/what-is-written.py" && ok || bad "the project copy differs"
echo "what-is-written: $pass passed, $fail failed"
[[ $fail -eq 0 ]]
