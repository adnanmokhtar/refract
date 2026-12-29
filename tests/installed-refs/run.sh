#!/usr/bin/env bash
# tests/installed-refs/run.sh — pins check-installed-refs.py: an installed artifact names only
# commands and rules the project has (/setup-project Phase 4.6).
#
#   1. An unconditioned `/align-recheck` in an installed command, with no align command installed,
#      is a hit; so is a `.claude/rules/x.md` that is not installed.
#   2. Not hits: a global command (`/task`), an installed command, a skill of that name, a line
#      that conditions the reference ("when installed", "(if present)"), a fenced example, the
#      anchor block, an API route (`/orders`) Refract ships no command for, an installed rule.
#   3. A clean target exits 0; a missing target exits 2.
#   4. Installing the command makes its reference resolve (the check reads the target).
set -uo pipefail
# Windows (Git Bash): Python ends its lines with CRLF, and `python3` is often the shop's empty stub beside a real `python`.
[[ ! ${OSTYPE:-} =~ ^(msys|cygwin) ]] || python3() {
  local p; p=$(type -P python3) || p=""
  case "$p" in "" | */WindowsApps/*) p=python ;; esac
  PYTHONUTF8=1 "$p" "$@" | tr -d '\r'; return "${PIPESTATUS[0]}"
}
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
S="$ROOT/scripts/check-installed-refs.py"
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
pass=0; fail=0
ok()  { pass=$((pass+1)); }
bad() { fail=$((fail+1)); echo "FAIL: $*"; }

mkdir -p "$T/p/.claude/commands" "$T/p/.claude/rules" "$T/p/.claude/skills/ui-design-sweep" "$T/p/.claude/agents"
printf -- '---\nname: x\n---\n' > "$T/p/.claude/skills/ui-design-sweep/SKILL.md"
printf '# rule\n' > "$T/p/.claude/rules/frontend-principles.md"
printf '# polish\n' > "$T/p/.claude/commands/polish-ui.md"
cat > "$T/p/.claude/commands/enhance-ui.md" <<'MD'
# /enhance-ui

<!-- project-specific:start -->
> Run `/align-status` here (generated block, ignored).
<!-- project-specific:end -->

1. Run `/align-recheck` on the target.
2. When the align pack is installed, `/align-status` names the surfaces.
3. Read `.claude/rules/frontend-principles.md` and `.claude/rules/align-discipline.md`.
4. Hand off to `/task` or `/polish-ui`, and run `ui-design-sweep` as `/ui-design-sweep`.
5. The endpoint `/orders` answers 200.
6. `ai/patterns/x.md` (if present) and `.claude/rules/multi-tenancy.md` (if present).

```
/align-recheck --class=AL-05
```
MD
out=$(python3 "$S" "$T/p" 2>&1); rc=$?
[[ $rc -eq 1 ]] && ok || bad "a target with dead refs: rc $rc"
n=$(grep -c '^  ' <<<"$out")
[[ $n -eq 2 ]] && ok || bad "exactly two hits expected, got $n: $out"
grep -q 'enhance-ui.md:7  /align-recheck' <<<"$out" && ok || bad "the unconditioned /align-recheck is a hit: $out"
grep -q '\.claude/rules/align-discipline.md' <<<"$out" && ok || bad "the missing rule is a hit: $out"
for not in '/task' '/polish-ui' '/ui-design-sweep' '/orders' 'frontend-principles' 'multi-tenancy' ':8 ' ':12 ' ':4 '; do
  grep -qF -- "$not" <<<"$out" && bad "not a hit: $not — $out" || ok
done
# 3
mkdir -p "$T/clean/.claude/commands"; printf '# c\n\nRun `/task next`.\n' > "$T/clean/.claude/commands/c.md"
python3 "$S" "$T/clean" >/dev/null 2>&1 && ok || bad "a clean target exits 0"
python3 "$S" "$T/missing" >/dev/null 2>&1; [[ $? -eq 2 ]] && ok || bad "a missing target exits 2"
# 3b --record writes what is left as decisions, names the pack, and the next check passes on them
mkdir -p "$T/rec/.claude/commands"; printf '# c\n\nRun `/align-recheck`.\n' > "$T/rec/.claude/commands/c.md"
r1=$(python3 "$S" "$T/rec" 2>&1)
grep -q 'it comes with the align pack' <<<"$r1" && ok || bad "the message names the pack that brings it: $r1"
python3 "$S" "$T/rec" --record >/dev/null 2>&1 && ok || bad "--record exits 0"
grep -q '^- UNRESOLVED-REF .claude/commands/c.md /align-recheck' "$T/rec/.claude/_phase-4-6-decisions.md" 2>/dev/null && ok || bad "--record writes the row"
python3 "$S" "$T/rec" >/dev/null 2>&1 && ok || bad "a recorded reference passes the next check"
printf '\nThen `/align-status`.\n' >> "$T/rec/.claude/commands/c.md"
python3 "$S" "$T/rec" >/dev/null 2>&1 && bad "a new dead reference passed because another was recorded" || ok
# 3c a script the installed commands run is the one Refract tests
cmp -s "$ROOT/scripts/validate-refactor-artifacts.sh" "$ROOT/templates/repo-baseline/.claude/scripts/validate-refactor-artifacts.sh" \
  && ok || bad "the baseline's validate-refactor-artifacts.sh differs from scripts/"
# 4 once the command is installed, its reference resolves (the check reads the target, not a list)
printf '# align-recheck\n' > "$T/p/.claude/commands/align-recheck.md"
out2=$(python3 "$S" "$T/p" 2>&1)
if grep -q '/align-recheck' <<<"$out2"; then bad "an installed command still flagged: $out2"; else ok; fi

echo "installed-refs: $pass passed, $fail failed"
[[ $fail -eq 0 ]]
