#!/usr/bin/env bash
# acceptance-criteria-check.sh [root]: criterion ids joined to the tests that name them, Gherkin glue, EARS lint
# Every row is a candidate, never a finding. The number that opens a group is the class (§) in SKILL.md.
# An rg error on stderr means that search did not run: count it NOT-RUN, never zero hits. Reads only. bash 3.2 and later.
# Windows (Git Bash): Python ends its lines with CRLF, and `python3` is often the shop's empty stub beside a real `python`.
[[ ! ${OSTYPE:-} =~ ^(msys|cygwin) ]] || python3() {
  local p; p=$(type -P python3) || p=""
  case "$p" in "" | */WindowsApps/*) p=python ;; esac
  PYTHONUTF8=1 "$p" "$@" | tr -d '\r'; return "${PIPESTATUS[0]}"
}
SK="$(cd "$(dirname "$0")/../.." && pwd)"   # the folder that holds the sibling skills
cd "${1:-.}" 2>/dev/null || { echo "NOT-RUN: no such folder: $1" >&2; exit 2; }
command -v rg >/dev/null 2>&1 || { echo "NOT-RUN: ripgrep (rg) is not installed. Nothing was searched: read the files with the questions in SKILL.md."; exit 2; }

X=(-g '!**/node_modules/**' -g '!**/{dist,build,.next,vendor,.venv,coverage,target}/**')
O="${TMPDIR:-/tmp}/ac-trace"; rm -rf "$O"; mkdir -p "$O"      # cleared first: a stale id list poisons the join
PFX="${PFX:-AC|REQ|FR|SC|NFR|US}"     # add the project's own prefixes from 0b, e.g. PFX='AC|REQ|PAY'
SPEC_ROOTS=(); for d in ai/specs ai/runs ai/product specs spec docs/specs docs/requirements requirements .kiro/specs .specify; do [ -d "$d" ] && SPEC_ROOTS+=("$d"); done
[ ${#SPEC_ROOTS[@]} -gt 0 ] || SPEC_ROOTS=(/dev/null)        # never an empty path list: rg would read stdin
TG=(-g '**/*.{test,spec}.{js,jsx,ts,tsx,mjs,cjs}' -g '**/{test,tests,__tests__,spec,e2e,features}/**' -g '**/test_*.py' -g '**/*_test.{py,go}'
    -g '**/*_spec.rb' -g '**/*{Test,Tests,IT}.{java,kt,cs}' -g '**/*.feature')
echo "0a spec roots: ${SPEC_ROOTS[*]}"
# 0b. id prefixes the specs actually define (an id opening a heading, a list item or a table cell)
echo '# 0b id prefixes the specs actually define (an id opening a heading, a list item or a table cell)'
rg -o --no-filename --pcre2 -g '*.{md,mdx,txt}' '^\s*(?:#{1,6}\s+|[-*+]\s+(?:\*\*)?|\|\s*(?:\*\*)?)\K[A-Z][A-Z0-9]{0,9}-\d{1,5}\b' "${SPEC_ROOTS[@]}" 2>>"$O/rg.err" | sed -E 's/-[0-9]+$//' | sort | uniq -c | sort -rn | head -10
# 1. criterion ids defined, with their spec line (the TR-1 side of the join)
echo '# 1 criterion ids defined, with their spec line (the TR-1 side of the join)'
#    a heading id inside a run ledger (`### REQ-010` in ai/runs/*/requirements.md) is a STORY, not a criterion: dropped
rg -n --pcre2 -g '*.{md,mdx,txt}' "^\s*(?:#{1,6}\s+|[-*+]\s+(?:\*\*)?|\|\s*(?:\*\*)?)\K(?:$PFX)-\d{1,5}\b" "${SPEC_ROOTS[@]}" 2>>"$O/rg.err" \
  | grep -vE '^ai/runs/[^:]+/requirements\.md:[0-9]+:[[:space:]]*#{1,6}[[:space:]]' > "$O/defined.lines"
sed -E 's/^[^:]+:[0-9]+://; s/^[^A-Z]*//; s/^([A-Z0-9]+-[0-9]+).*/\1/; s/-0*([0-9])/-\1/' "$O/defined.lines" | sort -u > "$O/defined"; echo "defined: $(wc -l < "$O/defined")"
# 2. ids cited by tests (the TR-2 side); then both joins
echo '# 2 ids cited by tests (the TR-2 side); then both joins'
rg -o --no-filename --pcre2 "\b(?:$PFX)-\d{1,5}\b" "${TG[@]}" "${X[@]}" . 2>>"$O/rg.err" | sed -E 's/-0*([0-9])/-\1/' | sort -u > "$O/cited"; echo "cited: $(wc -l < "$O/cited")"
sed -E 's/^([^:]+:[0-9]+):[^A-Z]*([A-Z0-9]+)-0*([0-9]+).*/\2-\3 \1/' "$O/defined.lines" > "$O/defined.at"
rg -n -o --pcre2 "\b(?:$PFX)-\d{1,5}\b" "${TG[@]}" "${X[@]}" . 2>>"$O/rg.err" | sed -E 's#^(\./)?([^:]+:[0-9]+):([A-Z0-9]+)-0*([0-9]+)$#\3-\4 \2#' > "$O/cited.at"
at() { while IFS= read -r id; do printf '%s' "$id"; awk -v i="$id" '$1==i{printf "  %s",$2}' "$1"; echo; done; }
echo "TR-1 defined, never cited (spec line):"; comm -23 "$O/defined" "$O/cited" | at "$O/defined.at"
echo "TR-2 cited, never defined (test line):"; comm -13 "$O/defined" "$O/cited" | at "$O/cited.at"
# 2b. where each cited id sits: a title / tag, or a comment only (a comment is not a trace)
echo '# 2b where each cited id sits: a title / tag, or a comment only (a comment is not a trace)'
rg -n --pcre2 "^\s*(?://|#|\*|/\*).*\b(?:$PFX)-\d{1,5}\b" "${TG[@]}" "${X[@]}" . 2>>"$O/rg.err"
# 3. Gherkin: feature files, and the runner that can dry-run them (installed only; never npx -y)
echo '# 3 Gherkin: feature files, and the runner that can dry-run them (installed only; never npx -y)'
rg --files -g '*.feature' "${X[@]}" . 2>>"$O/rg.err" > "$O/features"; echo "features: $(wc -l < "$O/features")"
#    cucumber-js 12.x refuses Node 23 at start-up (measured 2026-10-19 on the launch-gaps fixture): that exit is NOT-RUN, never a §3 result
if [ -s "$O/features" ] && [ -x node_modules/.bin/cucumber-js ]; then
  DO_NOT_TRACK=1 CI=true node_modules/.bin/cucumber-js --dry-run --format usage-json:"$O/usage.json" >/dev/null 2>"$O/cucumber.err"
  rc=$?; if [ ! -s "$O/usage.json" ]; then echo "§3 NOT-RUN (cucumber-js exit $rc wrote no usage.json; node $(node -v 2>/dev/null): $(head -1 "$O/cucumber.err"))"
  else echo "cucumber-js dry run exit $rc — parse $O/usage.json; the exit code is never a PASS"; fi
elif [ -s "$O/features" ] && command -v behave >/dev/null 2>&1; then
  behave --dry-run -f steps.missing > "$O/behave-missing.txt" 2>&1; behave --dry-run -f steps.usage > "$O/behave-usage.txt" 2>&1
else [ -s "$O/features" ] && echo "§3 NOT-RUN (cucumber-js / behave not installed)"; fi
# 4. run-ledger specs: the ears-lint lane
echo '# 4 run-ledger specs: the ears-lint lane'
EL=.claude/scripts/ears-lint.py; [ -f "$EL" ] || EL="$HOME/.claude/templates/repo-baseline/.claude/scripts/ears-lint.py"
for f in ai/runs/*/requirements.md; do [ -f "$f" ] || continue
  if [ -f "$EL" ]; then python3 -I "$EL" "$f"; else echo "§4 ears lane NOT-RUN (no ears-lint.py: repo-baseline not installed)"; break; fi; done
if [ -s "$O/rg.err" ]; then echo "BLOCKED (rg exit 2): $(head -3 "$O/rg.err")"; fi
