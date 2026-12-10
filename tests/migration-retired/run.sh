#!/usr/bin/env bash
# tests/migration-retired/run.sh — pins study-existing.sh: a finished port retires the migration
# pack on refresh (it is not studied, so nothing re-installs "V1 wins" over a newer spec).
#
#   1. `v1_status: reference` → the pack list omits migration, and the run says it is retired.
#   2. A ledger_path that is gone → the same.
#   3. A port still running (ledger present, another status) → migration is studied.
#   4. Named explicitly (`study-existing.sh <t> migration`) → studied, whatever the status.
set -uo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
S="$ROOT/scripts/study-existing.sh"
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
pass=0; fail=0
ok()  { pass=$((pass+1)); }
bad() { fail=$((fail+1)); echo "FAIL: $*"; }

mk() {  # $1=dir $2=v1_status $3=ledger present (1/0)
  mkdir -p "$1/.claude/commands" "$1/ai/migration"
  printf '# profile\n\n- track: backend\n- track: migration\n' > "$1/.claude/codebase-profile.md"
  printf -- '---\nv1_status: %s\nledger_path: ai/migration/ledger.md\n---\n' "$2" > "$1/ai/migration/_v2-anchors.md"
  [[ "$3" -eq 1 ]] && printf '# ledger\n' > "$1/ai/migration/ledger.md"
  return 0
}
scan() { bash "$S" "$@" --stdout 2>&1 >/dev/null | grep -E '^(Scanning packs|migration pack)'; }

mk "$T/a" reference 1
o=$(scan "$T/a")
grep -q 'migration pack: retired.*v1_status: reference' <<<"$o" && ok || bad "1 retired line: $o"
grep -q '^Scanning packs: backend$' <<<"$o" && ok || bad "1 pack list: $o"
mk "$T/b" production-stable 0
o=$(scan "$T/b")
grep -q 'retired.*ledger_path ai/migration/ledger.md is gone' <<<"$o" && ok || bad "2 retired by ledger: $o"
mk "$T/c" production-stable 1
o=$(scan "$T/c")
grep -q '^Scanning packs: backend migration$' <<<"$o" && ok || bad "3 a running port is studied: $o"
grep -q retired <<<"$o" && bad "3 no retired line for a running port: $o" || ok
o=$(scan "$T/a" backend migration)
grep -q '^Scanning packs: backend migration$' <<<"$o" && ok || bad "4 named explicitly: $o"

echo "migration-retired: $pass passed, $fail failed"
[[ $fail -eq 0 ]]
