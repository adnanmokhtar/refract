#!/usr/bin/env bash
# state-transition-scan.sh — state machine events that fail quietly and final states that can be left
# Usage: bash state-transition-scan.sh [root ...]      run from the repository root; default root: .
# Output: one labelled line per hit, then which labels had none. A hit is a candidate, not a finding.
# Env:    SCAN=<dir> scratch and full output · DT=<path> dto-types.py · CAP=<n> lines printed per label (40)
# Exit:   0 ran · 1 a search failed (named; that lane did not run) · 3 nothing ran.  bash 3.2, ripgrep with PCRE2.
if [ $# -gt 0 ]; then ROOTS=("$@"); else ROOTS=(.); fi
for r in "${ROOTS[@]}"; do [ -e "$r" ] || { echo "NOT-RUN: no such root: $r"; exit 3; }; done
command -v rg >/dev/null 2>&1 || { echo 'NOT-RUN: ripgrep (rg) is absent. No lane ran; search by hand.'; exit 3; }
rg --pcre2-version >/dev/null 2>&1 || { echo 'NOT-RUN: this ripgrep has no PCRE2. No lane ran; search by hand.'; exit 3; }
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SCAN="${SCAN:-$(mktemp -d "${TMPDIR:-/tmp}/state-transition-scan.XXXXXX")}"; mkdir -p "$SCAN"
scan() {
CODE=(-g '*.{ts,mts,cts,js,mjs,cjs,py,java,kt,cs,go,php,rb}')
X=(-g '!**/node_modules/**' -g '!**/vendor/**' -g '!**/{dist,build,out,target,coverage,.next,.venv,venv,generated,__generated__}/**'
   -g '!**/{test,tests,__tests__,spec,specs,e2e,fixtures,__fixtures__,mocks,__mocks__,testdata}/**'
   -g '!**/*.{spec,test,e2e-spec,stories}.*' -g '!**/test_*.py' -g '!**/*_test.go' -g '!**/*.d.ts' -g '!**/*.min.*'
   -g '!**/{migrations,migration,db/migrate,seeders,seeds}/**' -g '!**/{locales,locale,i18n,translations}/**' -g '!**/{docs,ai,.claude}/**'
   -g '!**/*.{tsx,jsx,vue,svelte}')
NC=(rg -v --pcre2 '^[^:]+:\d+:\s*(?://|/\*|\*(?:\s|/|$)|#(?!\[))')   # drops comment-only lines
# F1 state-machine libraries with versions — ranges from manifests; exact versions from the lockfile (gate 3; V357). None → §1 and §2 are N/A; the routed rows still print
rg -n --no-heading --pcre2 '"(xstate|@xstate/\w+|javascript-state-machine|typescript-fsm|robot3|fsm-as-promised|@stately/\w+)"\s*:\s*"[^"]+"' -g '**/package.json' -g '!**/node_modules/**' . | L F1
rg -n --no-heading -i --pcre2 '^\s*["\x27]?(transitions|python-statemachine|django-fsm(?:-2)?|viewflow)\b\s*[=<>~!^]|gem\s+["\x27](?:aasm|state_machines(?:-activerecord)?|statesman|workflow)["\x27]|"(?:symfony/workflow|spatie/laravel-model-states|winzou/state-machine)"\s*:|github\.com/(?:looplab/fsm|qmuntal/stateless)\s+v|spring-statemachine-\w+|<PackageReference Include="Stateless"' -g '**/{pyproject.toml,requirements*.txt,Pipfile,Gemfile,composer.json,go.mod,pom.xml,build.gradle*,*.csproj}' -g '!**/node_modules/**' . | L F1
# 0 THE MACHINES — every library machine definition (the graph's source in code) and the declared graph (business pack: ai/business-flows.md, @workflow-integrity)
M='\bcreateMachine\s*\(|\bsetup\s*\(\s*\{[^\n]*\bactors\b|\bnew\s+StateMachine\s*\(|\bMachine\s*\(\s*(?:model\s*=|self\b|\w+\s*,\s*states)|\bclass\s+\w+\s*\(\s*(?:\w+\.)?StateMachine\s*\)|\binclude\s+AASM\b|\baasm\b[^\n]*\bdo\b|\bstate_machine\s*(?::\w+\s*,\s*)?(?:initial:|do\b)|\bfsm\.NewFSM\s*\(|\bstateless\.NewStateMachine\s*\(|@EnableStateMachine(?:Factory)?\b|\bStateMachineBuilder\b|\bFSMField\s*\(|@transition\s*\(|\bStateMachine<\w+\s*,\s*\w+>|\bnew\s+StateMachine<'
rg -l --null --pcre2 "$M" "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" > "$SCAN/machines"
echo "0 machine files: $(tr -cd '\0' < "$SCAN/machines" | wc -c | tr -d ' ') · declared graph: $(ls ai/business-flows.md 2>/dev/null || echo 'none (terminal states come from the machine definitions)')"
xargs -0 -r rg -n --no-heading --pcre2 "$M" < "$SCAN/machines" | "${NC[@]}" | head -40 | L 0
xargs -0 -r rg -n --no-heading --pcre2 '\btype\s*:\s*["\x27]final["\x27]|\bfinal\s*=\s*True\b|\bState\s*\([^)\n]*\bfinal\s*=\s*True|\.end\s*\(\s*\w+|\bterminal\b' < "$SCAN/machines" | "${NC[@]}" | sed 's/^/0 terminal: /' | head -20   # declared final states; otherwise the graph decides
# 1 an illegal event answered as success: swallow settings (1a); XState send in a server file that never asks can() (1b); a Go FSM error dropped (1c);
#   Spring Statemachine sendEvent result ignored (1d); python guarded triggers and unchecked trigger calls in machine files (1e — read whether the result is used)
rg -n --no-heading --pcre2 '\bignore_invalid_triggers\s*=\s*True\b|["\x27]ignore_invalid_triggers["\x27]\s*:\s*True\b|\ballow_event_without_transition\s*=\s*True\b|\bwhiny_transitions:\s*false\b|\bwhiny_persistence:\s*false\b|\bOnUnhandledTrigger(?:Async)?\s*\(' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | sed 's/^/1a /'
rg -l --null --pcre2 'from\s+["\x27]xstate["\x27]|require\(\s*["\x27]xstate["\x27]\s*\)' -g '*.{ts,mts,cts,js,mjs,cjs}' "${X[@]}" "${ROOTS[@]}" | xargs -0 -r rg --files-without-match --null --pcre2 '\.can\s*\(' | xargs -0 -r rg -H -n --no-heading --pcre2 '\.send\s*\(\s*(?:\{\s*type\s*:|["\x27]\w+["\x27])' | "${NC[@]}" | sed 's/^/1b /'
rg -l --null --pcre2 'github\.com/(?:looplab/fsm|qmuntal/stateless)' -g '*.go' "${X[@]}" "${ROOTS[@]}" | xargs -0 -r rg -H -n --no-heading --pcre2 '^\s*(?:_\s*=\s*)?[\w.]+\.(?:Event\s*\(\s*\w+\s*,|Fire(?:Ctx)?\s*\()[^\n]*\)\s*$' | "${NC[@]}" | sed 's/^/1c /'
rg -n --no-heading --pcre2 '^\s*[\w.]*[sS]tate[mM]achine\w*\.sendEvent(?:s|Collect)?\s*\([^\n]*\)\s*(?:\.subscribe\s*\(\s*\))?\s*;\s*$' -g '*.{java,kt}' "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | sed 's/^/1d /'
xargs -0 -r rg -n --no-heading --pcre2 '["\x27]?conditions["\x27]?\s*[=:]|\bunless\s*=|^\s*(?:self\.)?\w+\.(?!save\b|update\b|delete\b|get\b|set\b|add\w*\b|send\b)\w+\s*\(\s*\)\s*$' -g '*.py' < "$SCAN/machines" | "${NC[@]}" | sed 's/^/1e /' | head -40
# 2 a terminal state re-opened: wildcard sources (2a); AASM transitions with no from: (2b); direct status writes on job, webhook, consumer and admin paths in
#   files that touch a library-driven aggregate — a write that bypasses the machine's guard (2c, read against the graph's terminal states)
#   2c's assignment starts a statement (line start, after ; { ) => else then do): `x.state = 'run'` inside SQL text in a template string is a predicate, not a write
rg -n --no-heading --pcre2 '["\x27]source["\x27]\s*:\s*["\x27]\*["\x27]|\bsource\s*=\s*["\x27]\*["\x27]|\badd_transition\s*\(\s*(?:trigger\s*=\s*)?["\x27]\w+["\x27]\s*,\s*(?:source\s*=\s*)?["\x27]\*["\x27]|\bfrom_\.any\s*\(|\bsource\s*=\s*\[?\s*["\x27]\*["\x27]' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | sed 's/^/2a /'
rg -n --no-heading --pcre2 '^\s*transitions\s+(?:(?!\bfrom:)[^\n#])*\bto:' -g '*.rb' "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | sed 's/^/2b /'
ST='(?:^\s*|[;{)]\s*|=>\s*|\b(?:else|then|do)\s+)(?:this\.|self\.|@)?[\w$]+(?:[!?]?\.[\w$]+|\[[^\]\n]+\])*[!?]?\.(?:status|state)\s*=(?!=)|\bset_?[sS]tatus\s*\(|\bupdate!?\s*\(\s*(?:status|state):|\.update\w*\s*\([^)]*["\x27]?(?:status|state)["\x27]?\s*[:=]|\bUPDATE\s+\w+\s+SET\s+(?:status|state)\b'
rg --files "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | rg --pcre2 '(?i)(?:jobs?|workers?|processors?|consumers?|webhooks?|listeners?|subscribers?|handlers?|tasks?|cron|admin)' | tr '\n' '\0' > "$SCAN/paths"
echo "2c status writes on non-HTTP and admin paths: $(xargs -0 -r rg -c --no-heading --pcre2 "$ST" < "$SCAN/paths" | awk -F: '{s+=$NF} END {print s+0}') in $(xargs -0 -r rg -l --pcre2 "$ST" < "$SCAN/paths" | wc -l | tr -d ' ') files (rows only where the aggregate has a machine in grep 0)"
xargs -0 -r rg -n --no-heading --pcre2 "$ST" < "$SCAN/paths" | "${NC[@]}" | head -30 | sed 's/^/2c /'
# R routed rows — counted here, graded by their owners (§ Boundaries)
echo "R → database transaction-scan §8: $(rg -l --null --pcre2 '\.can\s*\(|\bmay_\w+\?|\bcan_\w+\s*\(|\bcan_proceed\s*\(|\.(?:may|is)\w*\s*\(\s*["\x27]\w+["\x27]\s*\)' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | xargs -0 -r rg -l --pcre2 '\.save!?\b|\.save\s*\(\s*\)|\.flush\s*\(|\brepository\.save\s*\(|\.persist(?:AndFlush)?\s*\(' | wc -l | tr -d ' ') files decide a transition then save the whole entity (lost update without a status predicate or version)"
echo "R → security logic-race-scan §3: $(rg -c --no-heading --pcre2 '\.(?:status|state)\s*=\s*(?:req|request|ctx\.request|body|dto|params|input)\.(?:body\.)?(?:status|state)\b|\b(?:update|create|save|patch|set)\w*\s*\([^)\n]*\b(?:status|state)\s*:\s*(?:req|request|ctx\.request|body|dto|params|input)\.(?:body\.)?(?:status|state)\b|\brequest\.data\[["\x27](?:status|state)["\x27]\]|\bparams\[:(?:status|state)\]|\.permit\([^)]*:(?:status|state)\b' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | awk -F: '{s+=$NF} END {print s+0}') status writes taken from input (step skipping; a late provider event re-opening a settled row) · §5: value-field check-then-act"
echo "R → code-quality correctness-smell-scan §5: $(rg -c --no-heading --pcre2 '\bswitch\s*\(\s*[\w.]*\b(?:status|state)\s*\)|\bmatch\s+[\w.]*\b(?:status|state)\s*:|\bwhen\s+[\w.]*\b(?:status|state)\s*$|\bcase\s+[\w.@]*\b(?:status|state)\s*$' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | awk -F: '{s+=$NF} END {print s+0}') hand-written switches on a status (non-exhaustive, silent default)"
}
L() { sed "s/^/$1 /"; }
scan 2> "$SCAN/state-transition-scan.err" | sed -E 's/^([0-9][0-9a-z]*|[FR]|F[0-9]) /ST\1 /' > "$SCAN/state-transition-scan.txt"
awk -v cap="${CAP:-40}" -v full="$SCAN/state-transition-scan.txt" '
  { n[$1]++; if (n[$1] <= cap) print; else more[$1]++ }
  END { for (k in more) print k " ... " more[k] " more: grep \"^" k " \" " full }' "$SCAN/state-transition-scan.txt"
none=''; for l in ST1a ST1b ST1c ST1d ST1e ST2a ST2b ST2c; do grep -q "^$l" "$SCAN/state-transition-scan.txt" || none="$none $l"; done
echo "searched, no hit:${none:- none}"
if [ -s "$SCAN/state-transition-scan.err" ]; then echo 'NOT-RUN: a search failed; treat its label as not looked at:'; head -5 "$SCAN/state-transition-scan.err"; exit 1; fi
exit 0
