#!/usr/bin/env bash
# eval-run.sh: the candidate lists behind this skill's page. Every line printed is a candidate, not a finding.
# Usage: eval-run.sh [root]    MAX=60 lines shown per group (0 = all) · RUN=<folder outside the repository> to share the inventory
# Output: the inventory's summary, then "== <group>: <count>" and its hits. Exit: 0 every lane ran, 3 a lane printed NOT-RUN, 2 bad root.
# Windows (Git Bash): Python ends its lines with CRLF, and `python3` is often the shop's empty stub beside a real `python`.
[[ ! ${OSTYPE:-} =~ ^(msys|cygwin) ]] || python3() {
  local p; p=$(type -P python3) || p=""
  case "$p" in "" | */WindowsApps/*) p=python ;; esac
  PYTHONUTF8=1 "$p" "$@" | tr -d '\r'; return "${PIPESTATUS[0]}"
}
HERE="$(cd -P "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; LIB="$HERE/../../llm-gateway-audit/scripts"
[ -f "$LIB/ai-lib.sh" ] || { echo 'NOT-RUN (the llm-gateway-audit skill is not installed beside this one): search by hand with the words on the page'; exit 3; }
. "$LIB/ai-lib.sh" eval-run "${1:-.}"

XN=(-g '!**/node_modules/**' -g '!**/vendor/**' -g '!**/{dist,build,out,target,coverage,.next,.venv,venv,generated}/**' -g '!*.{md,mdx,lock,snap,map,svg}' -g '!**/docs/**' -g '!/.claude/**')
CF=(); while IFS= read -r f; do CF+=("$f"); done < <(awk -F'\t' 'NR>1 && $3=="config" {print $1}' "$EVALS" | sort -u); [ ${#CF[@]} -gt 0 ] || CF=(/dev/null)
g '§C1 each call: does an eval name it?'
site '$3=="call"' '"eval_ref="$24'
g '§C1 eval configs and datasets'
awk -F'\t' 'NR>1 && ($3=="config" || $3=="dataset")' "$EVALS"
awk -F'\t' 'NR>1 && $3=="call" {print $1}' "$SITES" | sort -u > "$OUT/calls.txt"
NAMES=$(while IFS= read -r f; do rg -o -N --no-filename --pcre2 -r '$1$2' '^\s*export\s+(?:default\s+)?(?:abstract\s+)?(?:class|interface|function|async\s+function|const)\s+(\w+)|\bimplements\s+(\w+)' "$f"; case "$f" in (*.py) rg -o -N --no-filename --pcre2 -r '$1' '^(?:async\s+def|def|class)\s+(\w{6,})' "$f" ;; esac; done < "$OUT/calls.txt" | sort -u | paste -sd'|' -)
: > "$OUT/ai-tests.txt"; if [ -n "$NAMES" ]; then rg -l --pcre2 "\\b(?:$NAMES)\\b" -g '*.{spec,test,e2e-spec}.*' -g 'test_*.py' -g '*_test.{py,go}' "${XN[@]}" . > "$OUT/ai-tests.txt"; fi
g '§C3 tests that reach a model feature'
cat "$OUT/ai-tests.txt"
g '§C3 of those, with a stub or a recording'
tr '\n' '\0' < "$OUT/ai-tests.txt" | xargs -0 rg -l --with-filename --pcre2 '\b(?:jest\.fn|vi\.fn|mock\w*|stub\w*|nock|msw|respx|MockTransport|cassette|vcr|recorded)\b' /dev/null
g '§C3 of those, scoring outputs'
tr '\n' '\0' < "$OUT/ai-tests.txt" | xargs -0 rg -l --with-filename --pcre2 '\.jsonl\b|\bgolden\w*|\bdataset\b|\bdeepeval\b|\bragas\b|\binspect_ai\b|\bpromptfoo\b|\bscore\w*\s*[<>]=?' /dev/null
g '§C3 exact text or snapshot asserted in a test'
tr '\n' '\0' < "$OUT/ai-tests.txt" | xargs -0 rg -n --with-filename --pcre2 '\btoMatch(?:Inline)?Snapshot\b|\bassert\s+\w+\s*==\s*["\x27]' /dev/null
r '\btoMatch(?:Inline)?Snapshot\b|\bsnapshots?/|\bassert\s+\w+\s*==\s*\w*[sS]napshot|(?i:snapshot)\w*\b[^\n]*\bread_text\b' -g '*.{spec,test,e2e-spec}.*' -g 'test_*.py' -g '*_test.{py,go}' "${XN[@]}" .
g '§C2 §C6 §C7 CI eval steps and closed platforms'
awk -F'\t' 'NR>1 && ($3=="ci-eval" || $3=="platform")' "$EVALS"
g '§C6 threshold of zero'
r '\bthreshold\s*[:=]\s*0(?:\.0)?\b|PROMPTFOO_PASS_RATE_THRESHOLD' "${CF[@]}"
g '§C4 judge and grader lines'
r '(?i)\b(?:llm-rubric|model-graded\w*|g-?eval|GEval|factuality|answer-relevance|context-faithfulness|judge|grader|rubricPrompt|providers?)\b' "${CF[@]}"
g '§C5 dataset text found in a prompt or call file'
awk -F'\t' 'NR>1 && $3=="dataset" {print $1}' "$EVALS" > "$OUT/ds.txt"
{ awk -F'\t' 'NR>1 && ($3=="call" || $3=="prompt") {print $1}' "$SITES"; rg --files -g '*prompt*.{md,txt,yaml,yml,json}' -g '*few*shot*' -g '!**/node_modules/**' -g '!**/{docs,test,tests}/**' -g '!**/*promptfoo*' . | sed 's|^\./||'; } | sort -u > "$OUT/pf.txt"
python3 -I -c 'import re, sys
rd = lambda p: open(p, errors="replace").read()
ds = rd(sys.argv[1]).split("\n"); pf = rd(sys.argv[2]).split("\n"); S = set()
for d in filter(None, ds):
    S |= {x.strip().lower() for m in re.findall("\"([^\"\\n]{30,})\"|\x27([^\x27\\n]{30,})\x27", rd(d)) for x in m if x}
for f in filter(None, pf):
    t = rd(f).lower()
    for s in sorted(S):
        if s in t: print("%s\tholds dataset text %r" % (f, s[:80]))' "$OUT/ds.txt" "$OUT/pf.txt"
g '§C8 calls that give the model tools'
site '$3=="call" && $14=="y"' '$5'
g '§C8 datasets, with their adversarial cases'
awk -F'\t' 'NR>1 && $3=="dataset" {print $1"\t"$5}' "$EVALS"
g ''
exit $RC
