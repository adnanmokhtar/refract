#!/usr/bin/env bash
# lifecycle-scan.sh: the status graph (status-graph.py) and candidate lines for cross-record statuses, provider events and history.
# Usage: OUT=<run folder outside the repo> bash lifecycle-scan.sh [server-root ...]
#   Run from the repo root. Roots hold the server code (default: .), one argument each.
#   Manifests, migrations and CI files are always searched from the repo root.
# Output: "## <group>" then its hits, path:line:text. Group N feeds class N of SKILL.md. A hit is a candidate, not a finding.
# Exit: 0 every group ran; 2 a root is missing or a group is BLOCKED; 3 NOT-RUN (rg with PCRE2 is absent).
set -u
# Windows (Git Bash): Python ends its lines with CRLF, and `python3` is often the shop's empty stub beside a real `python`.
[[ ! ${OSTYPE:-} =~ ^(msys|cygwin) ]] || python3() {
  local p; p=$(type -P python3) || p=""
  case "$p" in "" | */WindowsApps/*) p=python ;; esac
  PYTHONUTF8=1 "$p" "$@" | tr -d '\r'; return "${PIPESTATUS[0]}"
}
if [ $# -gt 0 ]; then ROOTS=("$@"); else ROOTS=(.); fi
for r in "${ROOTS[@]}"; do [ -e "$r" ] || { echo "BLOCKED: no such root: $r (nothing was searched)"; exit 2; }; done
rg --pcre2-version >/dev/null 2>&1 || { echo "NOT-RUN: rg with PCRE2 is absent. No class was searched: read the files by hand."; exit 3; }
OUT="${OUT:-$(mktemp -d "${TMPDIR:-/tmp}/lifecycle.XXXXXX")}"; mkdir -p "$OUT/none"; BLOCKED=0; echo "run folder: $OUT"
HERE="$(cd "$(dirname "$0")" && pwd)"
h() { printf '## %s\n' "$1"; }
ck() { [ "$2" -lt 2 ] || { BLOCKED=$((BLOCKED + 1)); echo "$1 BLOCKED (rg exit $2): this group was not searched, never 0 hits"; }; }
SG="$HERE/status-graph.py"
at() { local r; for r in "${ROOTS[@]}"; do [ -f "$r/$1" ] && { printf '%s\n' "$r/$1"; return; }; done; printf '%s\n' "${ROOTS[0]}/$1"; }   # the graph prints paths relative to their own root
CODE=(-g '*.{ts,mts,cts,js,mjs,cjs,py,rb,php,java,kt,go,cs}')
X=(-g '!**/node_modules/**' -g '!**/vendor/**' -g '!**/{dist,build,out,target,coverage,.next,.venv,generated,__generated__}/**'
   -g '!**/{test,tests,__tests__,spec,specs,e2e,fixtures,__fixtures__,mocks,__mocks__,testdata,seeds,seeders}/**'
   -g '!**/*.{spec,test,e2e-spec,stories,d}.*' -g '!**/*.test-data.*' -g '!**/*.fixture*.*' -g '!**/test_*.py' -g '!**/*_test.go'
   -g '!**/{migrations,migration,db/migrate}/**' -g '!**/{locales,locale,i18n,translations}/**' -g '!**/{docs,ai,.claude}/**' -g '!**/*.min.*')
M=(-g '**/{migrations,migration,db/migrate}/**' -g '**/*.sql' -g '**/schema.prisma' -g '**/db/schema.rb' -g '!**/node_modules/**' -g '!**/vendor/**')
NC=(rg -v --pcre2 '^[^:]+:\d+:\s*(?://|/\*|\*(?:\s|/|$)|#(?!\[))')   # drops comment-only lines
# 0a the declared graph (§3): a flows file, a state diagram, a lifecycle doc — the first one is passed as --declared
h 0a; rg -l --pcre2 '(?i)stateDiagram|\b\w+\s*(?:→|->|-->)\s*\w+' -g 'ai/business-flows.md' -g '**/docs/**/*.md' -g '**/*{lifecycle,state-machine,workflow,flows}*.md' -g '!**/node_modules/**' . > "$OUT/declared.txt"; ck 0a $?; cat "$OUT/declared.txt"
# G THE GRAPH — §1, §2, §3 directly; writes.tsv feeds §4 and §6
DECL=$(head -1 "$OUT/declared.txt")
if command -v python3 >/dev/null 2>&1 && [ -f "$SG" ]; then python3 -I -B "$SG" "${ROOTS[@]}" --out="$OUT/graph" ${DECL:+--declared="$DECL"} > "$OUT/graph.txt"; g=$?; [ "$g" -eq 0 ] || BLOCKED=$((BLOCKED + 1)); echo "G status-graph exit $g → $OUT/graph.txt"
else echo 'G NOT-RUN (python3 or status-graph.py absent): §1–§3 are read by hand from 0b and the writes, and print Live, unreviewed'; fi
# 0b declarations by grep (the cross-check of the script's machine count; the hand lane when G did not run)
h 0b; rg -n --pcre2 '\b(enum|type)\s+\w*(Status|State|Phase|Stage)\b|\b(const|let)\s+[A-Z_]*(STATUS|STATE|PHASE)(ES|S)?\b\s*(:[^=\n]+)?=|class\s+\w*(Status|State)\s*\([^)]*(Choices|Enum)|\benum\s+:?\w*(status|state)\b|\baasm\b|\bcreateMachine\(|@transition\(' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" > "$OUT/decl.txt"; ck 0b ${PIPESTATUS[0]}; wc -l < "$OUT/decl.txt"
# 4 LC-4 cross-aggregate — files whose writes touch two machines (4a), and which of them open one transaction (4b)
h 4a; awk -F'\t' 'NR>1 && $4!="" && $4!~/,/ {split($1,a,":"); k=a[1]; if (index(m[k], "|"$4"|")==0) {m[k]=m[k]"|"$4"|"; n[k]++}} END {for (k in n) if (n[k]>1) print k"\t"m[k]}' "$OUT/graph/writes.tsv" 2>/dev/null | sort > "$OUT/multi.txt"; cat "$OUT/multi.txt"
F=(); while IFS="$(printf '\t')" read -r f _; do F+=("$(at "$f")"); done < "$OUT/multi.txt"; [ ${#F[@]} -gt 0 ] || F=("$OUT/none")
h 4b; rg -l --pcre2 '\b(transactional|\$transaction|withTransaction|runInTransaction|em\.transactional|atomic\(\)|transaction\.atomic|@Transactional|ActiveRecord::Base\.transaction|DB::transaction)\b' "${F[@]}"; ck 4b $?
# 5 LC-5 provider events — webhook dispatch sites (5a), provider-status maps (5b), declared ignore lists (5c), subscribed types in config (5d)
h 5a; rg -n --pcre2 '(?i)\bcase\s+["\x27](payment_intent|charge|invoice|customer\.subscription|checkout\.session|payout|refund|dispute|order|payment|transaction|subscription)[._][\w.]+["\x27]|\b(event|evt|payload|body|webhook)\w*\.(type|event_?type|event|status)\s*(===?|==)\s*["\x27]\w+[._]\w+' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"; ck 5a ${PIPESTATUS[0]}
h 5b; rg -n --pcre2 '(?i)\b\w*(provider|carrier|psp|gateway|stripe|remote|external|upstream|courier)\w*_?status_?(map|mapping|to_?\w*)\b\s*[:=]|\b(map|to|from)\w*(Provider|Carrier|Gateway|Remote|External|Psp|Courier)\w*Status\w*\s*\(|\bSTATUS_MAP\b|\bstatusMap\b' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"; ck 5b ${PIPESTATUS[0]}
h 5c; rg -n --pcre2 '(?i)\b(ignored|unhandled|skipped|noop|unsupported)_?(events?|event_?types?|statuses)\b\s*[:=]' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"; ck 5c ${PIPESTATUS[0]}
h 5d; rg -n --pcre2 '\benabled_events\b|stripe\s+listen\b[^\n]*--events|\bevents\s*:\s*\[\s*["\x27]\w+\.\w+' -g '**/*.{ts,js,py,rb,php,go,tf,yml,yaml,json,sh}' -g '!**/node_modules/**' -g '!**/{test,tests,__tests__,spec}/**' .; ck 5d $?
# 6 LC-6 history — history tables in the schema (6a); status-writing files with no history / audit insert (6b, the work list)
h 6a; rg -n -i --pcre2 'create\s+table\s+(if\s+not\s+exists\s+)?"?(\w+"?\.)?"?\w*(status_?(history|changes?|log|transitions?)|_history|_transitions|_timeline|_events|audit_?log)\w*' "${M[@]}" .; ck 6a $?
awk -F'\t' 'NR>1 && $8=="" && $5!="ambiguous" {split($1,a,":"); print a[1]}' "$OUT/graph/writes.tsv" 2>/dev/null | sort -u | while IFS= read -r f; do at "$f"; done > "$OUT/writers.txt"
F=(); while IFS= read -r f; do F+=("$f"); done < "$OUT/writers.txt"; [ ${#F[@]} -gt 0 ] || F=("$OUT/none")
h 6b; rg --files-without-match --pcre2 '(?i)\b\w*(history|statusChange|status_change|transition_?log|timeline|audit\w*|activity_?log|recordEvent|logTransition)\w*\s*\.?\s*(create|insert|push|add|record|log|save|persist)\w*\s*\(|insert\s+into\s+"?\w*(history|_changes|_transitions|_timeline|audit\w*|_events)' "${F[@]}" > "$OUT/nohistory.txt"; ck 6b $?; wc -l < "$OUT/nohistory.txt"
if [ "$BLOCKED" -gt 0 ]; then echo "done: $BLOCKED group(s) BLOCKED"; exit 2; fi
echo "done: every group ran"
