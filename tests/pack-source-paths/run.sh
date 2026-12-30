#!/usr/bin/env bash
# tests/pack-source-paths/run.sh — pins lint-pack-source-paths.py: an installable pack file cites
# installed paths (`.claude/rules/x.md`, `ai/patterns/x.md`), never a path only Refract has.
#
#   1. The repo itself passes.
#   2. A fixture pack citing `<pack>/rules/x.md`, `templates/packs/<pack>/skills/y/SKILL.md`,
#      `<pack>/ai-patterns/z.md` and `ai-patterns/w.md` fails, naming each.
#   3. Not hits: a fenced example, a placeholder (`<pack>/rules/<x>.md`), a non-installable file
#      (the pack's CHANGELOG), a Markdown link (the deploy step retargets those).
#   4. --fix rewrites each to its installed spelling, and the lint then passes.
set -uo pipefail
# Windows (Git Bash): Python ends its lines with CRLF, and `python3` is often the shop's empty stub beside a real `python`.
[[ ! ${OSTYPE:-} =~ ^(msys|cygwin) ]] || python3() {
  local p; p=$(type -P python3) || p=""
  case "$p" in "" | */WindowsApps/*) p=python ;; esac
  PYTHONUTF8=1 "$p" "$@" | tr -d '\r'; return "${PIPESTATUS[0]}"
}
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
S="$ROOT/scripts/lint-pack-source-paths.py"
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
pass=0; fail=0
ok()  { pass=$((pass+1)); }
bad() { fail=$((fail+1)); echo "FAIL: $*"; }

python3 "$S" --repo="$ROOT" >/dev/null 2>&1 && ok || bad "the repo has pack-source paths: $(python3 "$S" --repo="$ROOT" | tail -3)"

F="$T/r/templates/packs/demo"
mkdir -p "$F/agents" "$F/rules"
cat > "$F/agents/a.md" <<'MD'
# a
Read `demo/rules/r.md`, `templates/packs/demo/skills/y/SKILL.md`, `demo/ai-patterns/z.md` and `ai-patterns/w.md`.
A placeholder `demo/rules/<x>.md` and a [link](../ai-patterns/w.md) stay.
```
`demo/rules/r.md` in a fence stays.
```
MD
printf '# changelog\n`demo/rules/r.md`\n' > "$F/CHANGELOG.md"
out=$(python3 "$S" --repo="$T/r" 2>&1); rc=$?
[[ $rc -eq 1 ]] && ok || bad "the fixture fails: rc $rc"
n=$(grep -c '→' <<<"$out"); [[ $n -eq 4 ]] && ok || bad "four hits expected, got $n: $out"
grep -q 'CHANGELOG' <<<"$out" && bad "a CHANGELOG is not installable: $out" || ok
python3 "$S" --repo="$T/r" --fix >/dev/null 2>&1
grep -qF '`.claude/rules/r.md`, `.claude/skills/y/SKILL.md`, `ai/patterns/z.md` and `ai/patterns/w.md`' "$F/agents/a.md" && ok || bad "--fix spelling: $(sed -n 2p "$F/agents/a.md")"
grep -qF '`demo/rules/<x>.md`' "$F/agents/a.md" && ok || bad "a placeholder was rewritten"
grep -qF '](../ai-patterns/w.md)' "$F/agents/a.md" && ok || bad "a Markdown link was rewritten"
grep -qF '`demo/rules/r.md` in a fence stays.' "$F/agents/a.md" && ok || bad "a fenced example was rewritten"
python3 "$S" --repo="$T/r" >/dev/null 2>&1 && ok || bad "after --fix the lint passes"

echo "pack-source-paths: $pass passed, $fail failed"
[[ $fail -eq 0 ]]
