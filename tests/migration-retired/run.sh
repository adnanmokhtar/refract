#!/usr/bin/env bash
# tests/migration-retired/run.sh — pins study-existing.sh: a finished port retires the migration
# pack on refresh (it is not studied, so nothing re-installs "V1 wins" over a newer spec).
#
#   1. `v1_status: reference` → the pack list omits migration, and the run says it is retired.
#   2. A ledger_path that is gone → the same.
#   3. A port still running (ledger present, another status) → migration is studied.
#   4. Named explicitly (`study-existing.sh <t> migration`) → studied, whatever the status.
#   7. apply-baseline-sync.sh adds no precedent file of a retired pack.
# An auto-detected list also carries the always-on tracks, delivery first (the profile here
# names only backend and migration), so the pack list is read as a set, not as one string.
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
packs_has() { grep '^Scanning packs:' <<<"$1" | grep -qw -- "$2"; }

mk "$T/a" reference 1
o=$(scan "$T/a")
grep -q 'migration pack: retired.*v1_status: reference' <<<"$o" && ok || bad "1 retired line: $o"
packs_has "$o" backend && ! packs_has "$o" migration && grep -q '^Scanning packs: delivery ' <<<"$o" \
  && ok || bad "1 pack list (backend, always-on delivery first, no migration): $o"
mk "$T/b" production-stable 0
o=$(scan "$T/b")
grep -q 'retired.*ledger_path ai/migration/ledger.md is gone' <<<"$o" && ok || bad "2 retired by ledger: $o"
mk "$T/c" production-stable 1
o=$(scan "$T/c")
packs_has "$o" backend && packs_has "$o" migration && ok || bad "3 a running port is studied: $o"
grep -q retired <<<"$o" && bad "3 no retired line for a running port: $o" || ok
# 5. A retired pack is not "selected" for the filters that read the selection: the lane-skill
#    decline names the selected tracks, and migration is not among them.
mkdir -p "$T/a/.claude/skills"
r=$(bash "$S" "$T/a" --stdout 2>/dev/null | grep 'DECLINED-TRACK-NOT-SELECTED' | head -1)
[[ -n "$r" ]] && ! grep -qw migration <<<"${r#*selected:}" && ok || bad "5 retired migration counted as selected: $r"
# 6. What extends a retired pack, and what the project deleted, is never re-added: the backend
#    pack's migration-backend.md extends migration/, and a file deleted in the target's git
#    history is declined by path.
mkdir -p "$T/a/.claude/rules"
r=$(bash "$S" "$T/a" --stdout 2>/dev/null)
grep -q '`migration-backend.md` — → \*\*DECLINED-PACK-NOT-SELECTED\*\*' <<<"$r" && ok \
  || bad "6a extends a retired pack: $(grep migration-backend <<<"$r")"
G="$T/g"; mk "$G" production-stable 1; mkdir -p "$G/.claude/rules"
printf 'x\n' > "$G/.claude/rules/backend-principles.md"
( cd "$G" && git init -q && git add -A && git -c user.email=t@t -c user.name=t commit -qm base \
  && git rm -q .claude/rules/backend-principles.md && git -c user.email=t@t -c user.name=t commit -qm "drop the rule" && mkdir -p .claude/rules )
r=$(bash "$S" "$G" --stdout 2>/dev/null)
grep -q '`backend-principles.md` — → \*\*DECLINED-DELETED-BY-PROJECT\*\* — the project deleted it ([0-9a-f]* drop the rule)' <<<"$r" && ok \
  || bad "6b deleted in history: $(grep backend-principles <<<"$r")"
# 7. 4.1 adds no file of a retired pack: precedents/migration.md is skipped where the port is
#    finished, added where it runs.
o=$(bash "$ROOT/scripts/apply-baseline-sync.sh" "$T/b" 2>&1)
grep -q 'SKIP-RETIRED  .claude/templates/snippets/precedents/migration.md' <<<"$o" \
  && ! grep -q 'ADD       .claude/templates/snippets/precedents/migration.md' <<<"$o" && ok \
  || bad "7a precedents/migration.md offered for a retired pack: $(grep 'precedents/migration' <<<"$o")"
o=$(bash "$ROOT/scripts/apply-baseline-sync.sh" "$T/c" 2>&1)
grep -q 'ADD       .claude/templates/snippets/precedents/migration.md' <<<"$o" && ok \
  || bad "7b a running port gets its precedent file: $(grep 'precedents/migration' <<<"$o")"
o=$(scan "$T/a" backend migration)
grep -q '^Scanning packs: backend migration$' <<<"$o" && ok || bad "4 named explicitly: $o"

echo "migration-retired: $pass passed, $fail failed"
[[ $fail -eq 0 ]]
