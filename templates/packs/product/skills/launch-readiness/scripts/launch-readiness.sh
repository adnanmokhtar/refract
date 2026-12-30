#!/usr/bin/env bash
# launch-readiness.sh [root]: the inputs of the launch gate, then the score of the repo and of every feature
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
g() { rg "$@"; s=$?; [ "$s" -eq 2 ] && echo "BLOCKED (rg exit 2): rg $*" >&2; return 0; }
# 0. inputs the script reads; dot-directories are listed explicitly
echo '# 0 inputs the script reads; dot-directories are listed explicitly'
for f in ai/product/success/*.md ai/product/assumptions.md CODEOWNERS .github/CODEOWNERS docs/CODEOWNERS .gitlab/CODEOWNERS; do [ -f "$f" ] && echo "input: $f"; done
g --files --hidden "${X[@]}" -g '**/catalog-info.y*ml' -g '**/cortex.y*ml' -g '!**/.git/**' .
# 1. same-day owner ledgers: the only reports a ledger row may cite
echo '# 1 same-day owner ledgers: the only reports a ledger row may cite'
TODAY=$(date +%F); ls -1 ai/audits/"$TODAY"-*.md 2>/dev/null
# 2. the success files' typed fields (the events feed tracking-plan-scan §2)
echo '# 2 the success files typed fields (the events feed tracking-plan-scan §2)'
[ -d ai/product/success ] && g -n --pcre2 '^\s*(?:[-*]\s+)?(?:stage|metric_event|counter_event|review_date|owner)\s*:' ai/product/success
# 3. template placeholders in the documents the gate reads
echo '# 3 template placeholders in the documents the gate reads'
for d in ai/product docs/runbooks runbooks; do [ -d "$d" ] && g -n --pcre2 '<[^<>\n]{1,60}>|\b(?:TBD|TODO|FIXME)\b|\?\?\?' -g '*.md' "$d"; done
# 4. load-test scripts, runbooks and rollback documents
echo '# 4 load-test scripts, runbooks and rollback documents'
g --files "${X[@]}" -g '**/*.k6.{js,ts}' -g '**/locustfile*.py' -g '**/{load-test,load-tests,loadtest,loadtests,gatling,k6}/**' -g '**/artillery*.{yml,yaml}' .
g --files "${X[@]}" -g '**/{runbook,runbooks}/**/*.md' -g '**/*{runbook,rollback}*.md' .
# 5. the score (the evidence TSV is written by the agent from steps 1 and the tool runs, under $TMPDIR).
echo '# 5 the score (the evidence TSV is written by the agent from steps 1 and the tool runs, under $TMPDIR).'
#    --repo scores the repo scorecard AND every feature that has a success file: the feature-scope rules
#    (PRR-LR-1, PRR-RB-1, PRR-LR-5) are N/A at repo scope, so a repo run without the per-feature pass
#    would never grade them.
command -v python3 >/dev/null 2>&1 || { echo "NOT-RUN: python3 is not installed: nothing was scored"; exit 0; }
RS=(python3 -I "$SK/launch-readiness/scripts/readiness-score.py" --repo=.
    --out="${TMPDIR:-/tmp}")
EVIDENCE="${EVIDENCE:-${TMPDIR:-/tmp}/readiness-evidence.tsv}"   # EVIDENCE=<tsv>: the rows of § 7, written in this run
if [ -f "$EVIDENCE" ]; then RS+=(--evidence="$EVIDENCE"); echo "evidence: $EVIDENCE"; else echo "evidence: none yet, so every owner, tool and query rule reads UNVERIFIED"; fi
if [ -n "${SLUG:-}" ]; then SLUGS=("$SLUG"); else
  "${RS[@]}" --scope=repo; echo "scope=repo exit $?"
  SLUGS=(); for f in ai/product/success/*.md; do [ -f "$f" ] && SLUGS+=("$(basename "$f" .md)"); done
fi
for s in ${SLUGS[@]+"${SLUGS[@]}"}; do "${RS[@]}" --feature="$s"; echo "feature=$s exit $?"; done
