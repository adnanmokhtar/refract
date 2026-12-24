#!/usr/bin/env bash
# workflow-scan.sh: durable workflows and sagas
# Usage: bash workflow-scan.sh [root ...]   from the repository root; default root "."
# Prints hits under one heading per class, then the classes with no hit. A hit is a candidate, not a finding.
# Env: WF_BASE=<git ref> or CONTRACT_BASE=<directory that mirrors the repository's paths> turns on 2a.
# CAP=<n> lines printed per heading (default 40). Exit: 0 ran, 1 a search failed (named), 3 nothing ran.
if [ $# -gt 0 ]; then ROOTS=("$@"); else ROOTS=(.); fi
for r in "${ROOTS[@]}"; do [ -e "$r" ] || { echo "NOT-RUN: no such root: $r"; exit 3; }; done
command -v rg >/dev/null 2>&1 || { echo 'NOT-RUN: ripgrep (rg) is absent. Nothing was searched; search by hand.'; exit 3; }
rg --pcre2-version >/dev/null 2>&1 || { echo 'NOT-RUN: this ripgrep has no PCRE2. Nothing was searched; search by hand.'; exit 3; }
O="$(mktemp -d "${TMPDIR:-/tmp}/workflow-scan.XXXXXX")"
g() { echo "## $1"; echo "## $1" >&2; }
scan() {
BASE="${WF_BASE:-}"   # diff-scoped run (§2): the base ref, e.g. origin/main; unset = whole repo
CB="${CONTRACT_BASE:-}"   # /ds-audit --contract-base=<dir>: a base tree mirroring repo-relative paths; §2a's base when BASE is unset (no git history)
CODE=(-g '*.{ts,mts,cts,js,mjs,cjs,py,java,kt,go,cs}')
XB=(-g '!**/node_modules/**' -g '!**/{dist,build,out,coverage,.next,.nuxt,.output,generated,__generated__,vendor,target,bin,obj,.temporal}/**' -g '!**/*.d.ts' -g '!**/*.min.*' -g '!**/{docs,ai,.claude}/**')
X=("${XB[@]}" -g '!**/{test,tests,__tests__,spec,specs,e2e,fixtures,__fixtures__,mocks,__mocks__,testdata,migrations,seeders,seeds}/**'
   -g '!**/*.{spec,test,e2e-spec,stories}.*' -g '!**/{test_*,*_test}.{py,go}' -g '!**/*{Test,Tests,IT}.{java,kt,cs}')
NC=(rg -v --pcre2 '^[^:]+:\d+:\s*(?://|/\*|\*(?:\s|/|$)|#)')
T="$O"
each() { tr '\n' '\0' < "$1" | xargs -0 -r "${@:2}"; }   # run an rg over the files a list names (bash 3.2: no mapfile)
# F1 workflow SDKs, engines and saga frameworks with their declared versions (gate 3: WK1-WK14, BQ8 are read at these); F1L the locked versions (pnpm, npm, yarn); the lockfile wins over the range
g 'F1 workflow engines and saga frameworks'
rg -n --no-heading --pcre2 '"(?:@temporalio/[\w-]+|@restatedev/restate-sdk[\w-]*|@dbos-inc/dbos-sdk|inngest|@trigger\.dev/sdk|durable-functions|@aws-sdk/client-sfn|aws-cdk-lib|@camunda8/sdk|zeebe-node|bullmq|@nestjs/cqrs|@nestjs/workflows)"\s*:\s*"[^"]+"' -g '**/package.json' -g '!**/node_modules/**' .
g 'F1L locked versions'
rg -n --no-heading -U --pcre2 '^[ \t]*["\x27]?/?(?:@temporalio/[\w-]+|@restatedev/restate-sdk[\w-]*|@dbos-inc/dbos-sdk|inngest|@trigger\.dev/sdk|durable-functions|@aws-sdk/client-sfn|aws-cdk-lib|@camunda8/sdk|zeebe-node|bullmq|@nestjs/cqrs|@nestjs/workflows)@\d[\w.-]*|"node_modules/(?:@temporalio/[\w-]+|@restatedev/restate-sdk[\w-]*|@dbos-inc/dbos-sdk|inngest|@trigger\.dev/sdk|durable-functions|@aws-sdk/client-sfn|aws-cdk-lib|@camunda8/sdk|zeebe-node|bullmq|@nestjs/cqrs|@nestjs/workflows)":\s*\{\s*\n\s*"version":\s*"[^"]+"|^"?(?:@temporalio/[\w-]+|@restatedev/restate-sdk[\w-]*|@dbos-inc/dbos-sdk|inngest|@trigger\.dev/sdk|durable-functions|@aws-sdk/client-sfn|aws-cdk-lib|@camunda8/sdk|zeebe-node|bullmq|@nestjs/cqrs|@nestjs/workflows)@[^\n]*:\s*\n\s+version:?\s+"?[\d.]+' -g '**/{pnpm-lock.yaml,package-lock.json,yarn.lock}' -g '!**/node_modules/**' .
g 'F1c engines of other stacks'
rg -n --no-heading -i --pcre2 '\b(?:go\.temporal\.io/sdk|github\.com/microsoft/durabletask-go|github\.com/restatedev/sdk-go|temporalio|Temporalio[\w.]*|Microsoft\.DurableTask[\w.]*|Microsoft\.Azure\.(?:Functions\.Worker|WebJobs)\.Extensions\.DurableTask[\w.]*|azure-functions-durable|dbos(?:-transact)?|restate[_-]sdk|temporal-sdk|temporal-testing|eventuate-tram-sagas[\w-]*|MassTransit|axon-(?:messaging|legacy|modelling)|spring-zeebe[\w-]*|camunda[\w-]*|zeebe[\w-]*)\b' -g '**/{requirements*.txt,pyproject.toml,Pipfile,pom.xml,build.gradle,build.gradle.kts,*.csproj,Directory.Packages.props,go.mod}' -g '!**/node_modules/**' .
# F2 the workflow files, per engine (scoping is mandatory: the same tokens are correct inside activities and steps); one list per lane, then wf.all
g 'F2 workflow and saga files per engine'
rg -l --pcre2 '^\s*import\s+(?!type\b)[^;]*?from\s+["\x27]@temporalio/workflow["\x27]' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" > "$T/wf.ts"
rg -l --pcre2 '\bfunc\s+\w+\s*\(\s*\w+\s+workflow\.Context\b' -g '*.go' "${X[@]}" "${ROOTS[@]}" > "$T/wf.go"
rg -l --pcre2 '@WorkflowImpl\b|\bimplements\s+\w*Workflow\b|\bWorkflow\.newActivityStub\(' -g '*.{java,kt}' "${X[@]}" "${ROOTS[@]}" > "$T/wf.java"
rg -l --pcre2 '@workflow\.defn\b' -g '*.py' "${X[@]}" "${ROOTS[@]}" > "$T/wf.py"
rg -l --pcre2 '^\s*\[Workflow(?:\(|\])|\[OrchestrationTrigger\]|\bTaskOrchestrator<' -g '*.cs' "${X[@]}" "${ROOTS[@]}" > "$T/wf.cs"
rg -l --pcre2 '\bdf\.(?:orchestrator\(|app\.orchestration\()|\.orchestration_trigger\(|\bdf\.Orchestrator\.create\(' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" > "$T/wf.durable"
rg -l --pcre2 '\brestate\.(?:service|object|workflow)\(|@DBOS\.workflow\(|\bDBOS\.registerWorkflow\(|\.createFunction\(\s*\{\s*id\s*:' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" > "$T/wf.step"
rg -l --pcre2 '\baddCompensation\(|\bcompensations?\s*\.\s*(?:push|unshift)\(|\.withCompensation\(|@Saga\(\)|\bMassTransitStateMachine<|@(?:StartSaga|SagaEventHandler)\b|\bnew\s+Saga\(|\bIExecuteActivity<|\bFlowProducer\b' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" > "$T/saga"
cat "$T"/wf.* | sort -u > "$T/wf.all"
for l in ts go java py cs durable step; do printf 'F2 %-8s %s\n' "$l" "$(wc -l < "$T/wf.$l" | tr -d ' ')"; done; echo "F2 sagas    $(wc -l < "$T/saga" | tr -d ' ')"; cat "$T/wf.all" "$T/saga"
rg -l --pcre2 '"StartAt"\s*:|^\s*StartAt\s*:|\bnew\s+(?:sfn|stepfunctions)\.StateMachine\(|\baws_sfn_state_machine\b|^\s*stepFunctions\s*:' -g '*.{json,yml,yaml,tf,ts,py}' "${XB[@]}" . > "$T/sfn"; echo "F2 step-functions $(wc -l < "$T/sfn" | tr -d ' ')"; cat "$T/sfn"
g 'F2 Zeebe job workers'
rg -n --no-heading --pcre2 '\.createWorker\(\s*\{[^\n]*\btaskType\b|\bcreateWorker\(\s*["\x27][\w-]+["\x27]|@JobWorker\b|\.newWorker\(\)\s*\.jobType\(' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
# F3 the gates already in place (gate 4): replay tests and CI lines (tests INCLUDED), worker or deployment versioning, the sandbox switched off
g 'F3 replay tests (control)'
rg -n --no-heading --pcre2 '\brunReplayHistor(?:y|ies)\(|\bWorkflowReplayer\b|\bReplayer\(\s*workflows|\bReplayWorkflowHistory\w*\(|\breplay_workflows?\(' "${CODE[@]}" "${XB[@]}" . | "${NC[@]}"
g 'F3 determinism tools in CI (control)'
rg -n --no-heading --pcre2 '\bworkflowcheck\b|\borchestratorvet\b|\bdotnet_diagnostic\.DURABLE00\d\d|(?i:warnaserror|WarningsAsErrors)[^\n]*DURABLE' -g '*.{yml,yaml,json,toml,csproj,props,editorconfig,mk}' -g 'Makefile' -g '!**/node_modules/**' --hidden -g '!**/{.git,.claude}/**' .
g 'F3 worker versioning, sandbox off'
rg -n --no-heading --pcre2 '\b(?:buildId|useVersioning|UseBuildIdForVersioning|versioningBehavior|VersioningBehavior|WorkerDeploymentVersion|deploymentOptions|DeploymentOptions|applicationVersion|enablePatching)\b|\bUnsandboxedWorkflowRunner\b|\bsandboxed\s*=\s*False\b|\bignoreModules\b' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
# 1 non-determinism, scoped to F2's lists. 1a TS (never Date.now/Math.random/setTimeout: WK1, precedent 25); 1b Python (severity rides on F3's sandbox line); 1c Go fallback; 1d Java; 1e .NET Temporal, then Durable (Task.WhenAll over durable tasks is the documented fan-out there; .Result on one is the hazard); 1f Durable JS/Python orchestrators that are async; 1g Restate/DBOS/Inngest tokens outside a step (read)
g '1a TypeScript workflow code (Date.now, Math.random and setTimeout are safe there)'
each "$T/wf.ts" rg -H -n --no-heading --pcre2 '^\s*import\s+(?!type\b)[^;]*?\s+from\s+["\x27](?:node:\w+|fs|path|os|http|https|net|tls|dns|child_process|crypto|worker_threads|axios|node-fetch|got|undici|pg|mysql2|mongodb|mongoose|ioredis|redis|@prisma/client|typeorm|knex|@mikro-orm/[\w-]+|@aws-sdk/[\w-]+|\.\.?/(?:[\w/-]*/)?activities(?:/[\w.-]+)?)["\x27]|\bprocess\.env\b|\bcrypto\.randomUUID\(|\bfetch\(|\.unsafe\.isReplaying\b|\bnew\s+WeakRef\(|\bsetInterval\(' | "${NC[@]}"
g '1b Python workflow code'
each "$T/wf.py" rg -H -n --no-heading --pcre2 '\bdatetime\.(?:now|utcnow|today)\(|\bdate\.today\(|\btime\.(?:time|time_ns|monotonic|sleep)\(|(?<![\w.])random\.\w+\(|\buuid\.uuid[14]\(|\bthreading\.|\b(?:requests|httpx|aiohttp|boto3)\.|\bos\.(?:environ|getenv)\b|(?<![\w.])open\(|\bsandboxed\s*=\s*False\b' | "${NC[@]}"
g '1c Go workflow code'
each "$T/wf.go" rg -H -n --no-heading --pcre2 '\btime\.(?:Now|Sleep|Since|Until|After|Tick|NewTimer|NewTicker)\(|^\s*go\s+[\w.(]|\bselect\s*\{|\b(?:math/)?rand\.\w+\(|\bos\.(?:Getenv|ReadFile|Stdout)\b|\bhttp\.(?:Get|Post|DefaultClient)\b|\bfor\s+[\w, ]+:=\s*range\s+\w*(?:[Mm]ap|By[A-Z]\w*|[Ii]ndex)\b' | "${NC[@]}"
g '1d Java and Kotlin workflow code'
each "$T/wf.java" rg -H -n --no-heading --pcre2 'System\.currentTimeMillis\(|System\.nanoTime\(|Instant\.now\(|LocalDate(?:Time)?\.now\(|new\s+Random\(|UUID\.randomUUID\(|Thread\.sleep\(|new\s+Thread\(|\bsynchronized\b|CompletableFuture|Executors?\.|System\.getenv\(' | "${NC[@]}"
g '1e .NET workflow and orchestrator code'
each "$T/wf.cs" rg --files-without-match --pcre2 '\[OrchestrationTrigger\]|\bTaskOrchestrator<' | tr '\n' '\0' | xargs -0 -r rg -H -n --no-heading --pcre2 'DateTime(?:Offset)?\.(?:Now|UtcNow|Today)\b|Guid\.NewGuid\(|Task\.(?:Run|Delay|WhenAny|WhenAll|Factory\.StartNew)\(|Thread\.Sleep\(|ConfigureAwait\(\s*false\s*\)|new\s+Random\(|Environment\.GetEnvironmentVariable\(|new\s+HttpClient\(|Stopwatch\.' | "${NC[@]}"
each "$T/wf.cs" rg -l --pcre2 '\[OrchestrationTrigger\]|\bTaskOrchestrator<' | tr '\n' '\0' | xargs -0 -r rg -H -n --no-heading --pcre2 'DateTime(?:Offset)?\.(?:Now|UtcNow|Today)\b|Guid\.NewGuid\(|Task\.(?:Run|Delay|WhenAny|Factory\.StartNew)\(|Thread\.Sleep\(|ConfigureAwait\(\s*false\s*\)|new\s+Random\(|Environment\.GetEnvironmentVariable\(|new\s+HttpClient\(|Stopwatch\.|\.Result\b' | "${NC[@]}"
g '1f Durable Functions orchestrators in JavaScript or Python'
each "$T/wf.durable" rg -H -n --no-heading -U --pcre2 '\bdf\.orchestrator\(\s*async\b|\borchestration\(\s*["\x27][^"\x27]+["\x27]\s*,\s*async\b|\.orchestration_trigger\([^)]*\)\s*\n\s*async\s+def\b|\bnew\s+Date\(|\bDate\.now\(|\bMath\.random\(|\bdatetime\.(?:now|utcnow)\(' | rg --pcre2 'orchestrat\w*\(|async\s+def|Date|random|datetime'
g '1g Restate, DBOS, Inngest: time, random and calls outside a step?'
each "$T/wf.step" rg -H -n --no-heading --pcre2 '\bDate\.now\(|\bnew\s+Date\(\s*\)|\bMath\.random\(|\bcrypto\.randomUUID\(|\bfetch\(|\bprocess\.env\b' | "${NC[@]}"
g '1c Go: the workflowcheck tool'
if [ -s "$T/wf.go" ]; then if command -v workflowcheck >/dev/null 2>&1; then rg --files -g 'go.mod' "${XB[@]}" . | while read -r m; do (cd "$(dirname "$m")" && workflowcheck -show-pos ./...); echo "workflowcheck $(dirname "$m") exit $?"; done; else echo "§1 Go: blocked (workflowcheck not installed; go install go.temporal.io/sdk/contrib/tools/workflowcheck@latest; v0.6.0 dated 2026-10-08)"; fi; fi
g '1e .NET: the Durable analyzers'
if [ -s "$T/wf.cs" ]; then rg -l 'Microsoft\.DurableTask\.Analyzers' -g '*.{csproj,props}' . || echo "§1 .NET Durable: no Microsoft.DurableTask.Analyzers reference; the T lane is: dotnet add package Microsoft.DurableTask.Analyzers (1.26.0), then dotnet build -warnaserror:DURABLE0001,DURABLE0002,DURABLE0003,DURABLE0004,DURABLE0005,DURABLE0006,DURABLE0011 in a scratch copy"; fi
# 2 versioning. 2a diff-scoped: workflow files changed since BASE (or differing from their CONTRACT_BASE copy), with the gate lines the change adds; 2b worker/deployment versioning changed in the diff; 2c whole repo: gate calls per workflow file
g '2a workflow files changed against the base, with the version gates the change adds'
if [ -n "$BASE" ]; then git diff --name-only --diff-filter=MR "$BASE"...HEAD > "$T/chg"; sed 's#^\./##' "$T/wf.all" "$T/sfn" | rg -x -F -f - "$T/chg" > "$T/wfchg"; while read -r f; do echo "2a $f gate-lines-added=$(git diff -U0 "$BASE"...HEAD -- "$f" | rg -c --pcre2 '^\+.*\b(?:patched|deprecatePatch|GetVersion|getVersion|Patched|DeprecatePatch|deprecate_patch|DBOS\.patch)\(' || echo 0)"; done < "$T/wfchg"; git diff "$BASE"...HEAD | rg -n --pcre2 '^\+.*\b(?:buildId|useVersioning|versioningBehavior|VersioningBehavior|WorkerDeploymentVersion|deploymentOptions|applicationVersion)\b'; fi
if [ -z "$BASE" ] && [ -n "$CB" ]; then if [ -d "$CB" ]; then sed 's#^\./##' "$T/wf.all" "$T/sfn" | while read -r f; do [ -f "${CB%/}/$f" ] || continue; cmp -s "${CB%/}/$f" "$f" && continue; echo "2a $f (base: contract-base) gate-lines-added=$(diff "${CB%/}/$f" "$f" | rg -c --pcre2 '^>.*\b(?:patched|deprecatePatch|GetVersion|getVersion|Patched|DeprecatePatch|deprecate_patch|DBOS\.patch)\(' || echo 0)"; done; else echo "2a NOT-RUN (contract-base $CB is not a directory)"; fi; elif [ -z "$BASE" ] && [ -s "$T/wf.all" ]; then echo "2a NOT-RUN (no WF_BASE and no CONTRACT_BASE: which workflow files changed is unknown; 2c is a census, never a change list)"; fi
g '2c version gates per workflow file'
echo "2c version-gate calls per workflow file (absent = 0):"; each "$T/wf.all" rg -H -c --pcre2 '\b(?:patched|deprecatePatch|GetVersion|getVersion|Patched|DeprecatePatch|deprecate_patch)\(|\bDBOS\.patch\('
# 3 activity and engine configuration. 3a an activity with neither Start-To-Close nor Schedule-To-Close (rejected when scheduled, WK6; not "stuck forever"); 3b options with no attempt cap (the default is unlimited, WK6) or an explicit 0;
#   3c activity files that never mark an error non-retryable; 3d heartbeat timeouts vs heartbeat calls; 3e an endless loop in a workflow file with no continue-as-new CALL (WK7, DURABLE0011)
g '3a an activity with no timeout'
rg -n --no-heading -U --pcre2 'proxyActivities(?:<[^>]*>)?\(\s*\{(?:(?!startToCloseTimeout|scheduleToCloseTimeout)[^{}]|\{[^{}]*\})*\}\s*\)|\bActivityOptions\s*\{(?:(?!StartToCloseTimeout|ScheduleToCloseTimeout)[^{}]|\{[^{}]*\})*\}|ActivityOptions\.newBuilder\(\)(?:(?!setStartToCloseTimeout|setScheduleToCloseTimeout)[^;])*;|\bexecute_activity(?:_method)?\((?:(?!start_to_close_timeout|schedule_to_close_timeout)[^()]|\([^()]*\))*\)' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | rg --pcre2 'proxyActivities|ActivityOptions|execute_activity'
g '3b an activity with no attempt cap'
rg -n --no-heading -U --pcre2 'proxyActivities(?:<[^>]*>)?\(\s*\{(?:(?!maximumAttempts)[^{}]|\{(?:(?!maximumAttempts)[^{}])*\})*\}\s*\)|\bActivityOptions\s*\{(?:(?!MaximumAttempts)[^{}]|\{(?:(?!MaximumAttempts)[^{}])*\})*\}|ActivityOptions\.newBuilder\(\)(?:(?!setMaximumAttempts|setRetryOptions)[^;])*;|\bexecute_activity(?:_method)?\((?:(?!retry_policy)[^()]|\([^()]*\))*\)|\b(?:maximumAttempts|MaximumAttempts|maximum_attempts)\s*[:=]\s*0\b' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | rg --pcre2 'proxyActivities|ActivityOptions|execute_activity|[Mm]aximum_?[Aa]ttempts'
g '3c activity files that never mark an error as final'
rg -l --pcre2 'from\s+["\x27]@temporalio/activity["\x27]|@activity\.defn\b|@ActivityInterface\b|@ActivityImpl\b|^\s*\[Activity\]|\bactivity\.(?:RecordHeartbeat|GetInfo|GetLogger)\(' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" > "$T/act"; echo "3c activity files $(wc -l < "$T/act" | tr -d ' ') · with no non-retryable marker:"; each "$T/act" rg --files-without-match --pcre2 '\bnonRetryable\b|\bnon_retryable\b|\bNonRetryable\w*|\bnonRetryableErrorTypes\b|\bdoNotRetry\b|\bNewNonRetryableApplicationError\('
g '3d heartbeat timeouts and heartbeat calls'
echo "3d heartbeat timeouts:"; rg -n --no-heading --pcre2 '\b(?:heartbeatTimeout|HeartbeatTimeout|heartbeat_timeout|setHeartbeatTimeout)\b' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"; echo "3d heartbeat calls in activity files: $(each "$T/act" rg -c --pcre2 '\bContext\.current\(\)\.heartbeat\(|\bactivity\.(?:heartbeat|RecordHeartbeat)\(|\bActivityExecutionContext\.Current\.Heartbeat\(|(?<![\w.])heartbeat\(' | awk -F: '{s+=$NF} END {print s+0}')"
g '3e an endless loop with no continue-as-new'
each "$T/wf.all" rg -l --pcre2 '\bwhile\s*\(\s*true\s*\)|\bwhile\s+True\s*:|^\s*for\s*\{\s*$|\bfor\s*\(\s*;\s*;\s*\)' > "$T/loop"; echo "3e endless loops with no continue-as-new call:"; each "$T/loop" rg --files-without-match --pcre2 '\bcontinueAsNew\s*(?:<[^>]*>)?\(|\bcontinue_as_new\(|\bNewContinueAsNewError\(|\bWorkflow\.continueAsNew\(|\bContinueAsNew\w*\(|\bCreateContinueAsNewException\b'
# 3f signal-then-poll-query (an Update belongs); 3g Step Functions Task states with no TimeoutSeconds (default 99,999,999 s, WK9); 3h BullMQ flows: children with no failure policy (parent waits forever, BQ8)
g '3f signal, then a loop of queries'
rg -n --no-heading -U --pcre2 '\.signal\([^)]*\)[\s\S]{0,400}?(?:while|for)\s*\([^)]*\)[\s\S]{0,200}?\.query\(' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | rg --pcre2 '\.signal\('
g '3g Step Functions tasks with no TimeoutSeconds'
each "$T/sfn" rg -H -n --no-heading -U --pcre2 '\{(?=(?:[^{}]|\{[^{}]*\})*"Type"\s*:\s*"Task")(?:(?!"TimeoutSeconds)[^{}]|\{[^{}]*\})*\}' | rg --pcre2 '"Type"\s*:\s*"Task"'
g '3h BullMQ flow children with no failure policy'
each "$T/saga" rg -H -n --no-heading -U --pcre2 '\{\s*name\s*:[^{}]*\bqueueName\s*:(?:(?!failParentOnFailure|ignoreDependencyOnFailure|removeDependencyOnFailure|continueParentOnFailure)[^{}]|\{(?:(?!failParentOnFailure|ignoreDependencyOnFailure|removeDependencyOnFailure|continueParentOnFailure)[^{}])*\})*\}' | rg --pcre2 'queueName' | uniq
# 4 missing compensation. 4a Eventuate participant step with no .withCompensation (not the last); 4b the pairing listing per saga file (forward calls vs registrations, for reading);
#   4c hand-rolled sagas: a catch that awaits an undo verb with an argument (no workflow engine needed); file:line of the undo
g '4a a participant step with no compensation'
rg -n --no-heading -U --pcre2 '\.step\(\)(?:\s|//[^\n]*)*\.invokeParticipant\((?:[^()]|\([^()]*\))*\)(?!(?:\s|//[^\n]*)*\.withCompensation)(?=(?:\s|//[^\n]*)*\.(?:step\(\)|build\(\)))' -g '*.{java,kt}' "${X[@]}" "${ROOTS[@]}" | rg 'invokeParticipant'
g '4b forward calls and undo registrations, in line order (read the pairs)'
each "$T/saga" rg -H -n --no-heading --pcre2 '^\s*(?:(?:const|let|var)\s+\w+\s*=\s*)?(?:await\s+|yield\s+)?(?:this\.)?\w+(?:\.\w+)?\([^;]*\)\s*;?\s*(?://.*)?$|compensations?\.(?:push|unshift)\(|\baddCompensation\(|\.withCompensation\(' | rg -v --pcre2 ':\d+:\s*(?:if|for|while|switch|return|function|export|import|throw|catch|\}|super)\b'
g '4c a catch that undoes by hand'
rg -n --no-heading -U --pcre2 '\bcatch\s*(?:\(\s*\w+(?:\s*:\s*\w+)?\s*\))?\s*\{(?:[^{}]|\{[^{}]*\})*?\bawait\s+(?:this\.)?[\w.]*\.(?:release|refund|revert|undo|cancel|void|reverse|unreserve|restore|compensate)\w*\(\s*[^)\s]' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | rg --pcre2 '\bawait\s+(?:this\.)?[\w.]*\.(?:release|refund|revert|undo|cancel|void|reverse|unreserve|restore|compensate)\w*\('
# 5 compensation order and context. 5a push + forward iteration with no reverse; 5b a catch that compensates and never rethrows; 5c Go compensation on the workflow ctx in a file with no disconnected ctx; 5d a registration on the line after the call it undoes; unless the next line calls the undo's own noun (`releaseX` then `allocateX`: registered before its own call, precedent 27)
g '5a undo steps run in forward order'
each "$T/saga" rg -l 'compensations?\.push\(' | tr '\n' '\0' | xargs -0 -r rg --files-without-match --pcre2 '\.reverse\(\)|\.unshift\(|\btoReversed\(|\.length\s*-\s*1\s*;\s*\w+\s*>=\s*0' | tr '\n' '\0' | xargs -0 -r rg -H -n --no-heading --pcre2 'for\s*\(\s*(?:const|let)\s+\w+\s+of\s+compensations?\b|compensations?\.forEach\('
g '5b a catch that undoes and never throws again'
rg -n --no-heading -U --pcre2 '\bcatch\s*(?:\(\s*\w+(?:\s*:\s*\w+)?\s*\))?\s*\{(?:(?!\bthrow\b|\braise\b)[^{}]|\{(?:(?!\bthrow\b)[^{}])*\})*(?:\bcompensat\w*|\.(?:release|refund|revert|undo|unreserve)\w*\(\s*[^)\s])(?:(?!\bthrow\b|\braise\b)[^{}]|\{(?:(?!\bthrow\b)[^{}])*\})*\}' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | rg --pcre2 '\bcatch\b'
g '5c Go undo on the cancelled context'
each "$T/wf.go" rg --files-without-match 'NewDisconnectedContext' | tr '\n' '\0' | xargs -0 -r rg -H -n --no-heading --pcre2 'workflow\.ExecuteActivity\(\s*ctx\s*,\s*\w*(?:Refund|Cancel|Release|Revert|Undo|Compensat|Rollback)\w*'
g '5d undo registered after the call it undoes'
each "$T/saga" rg -H -n --no-heading -U --pcre2 '^[^\n]*\b(?:await\s+)?(?:this\.)?\w+(?:\.\w+)?\([^\n;]*\)\s*;?[ \t]*(?://[^\n]*)?\n\s*(?:compensations?\.(?:push|unshift)|\w+\.addCompensation)\((?>(?:[^\n]*?(?:\.|::)[a-z]+([A-Z]\w*)\b)?)[^\n]*+(?!\n[ \t]*(?:(?:const|let|var|final|val)\s+\w+\s*=\s*)?(?:await\s+|yield\s+)?(?:this\.)?\w+(?:\.\w+)*\.[a-z]+\1\()' | rg --pcre2 'push\(|unshift\(|addCompensation\('
# 6 compensation state and idempotency. 6a in-memory sagas; 6b a persisted saga state anywhere (schemas included); 6c saga files whose undo calls carry no idempotency marker; 6d irreversible effects in saga files (read their position)
g '6a sagas held in memory'
rg -n --no-heading --pcre2 '@Saga\(\)' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
g '6b saga state stored somewhere (control)'
rg -n --no-heading -i --pcre2 '\bsaga_?(?:state|instance|log|step)s?\b|\bprocess_?manager\b|\bSagaStateMachineInstance\b|\bISagaRepository\b|\bWorkflowStore\b' "${CODE[@]}" -g '*.{sql,prisma}' "${XB[@]}" "${ROOTS[@]}" | "${NC[@]}" | head -20
g '6c undo calls with no idempotency marker'
each "$T/saga" rg -l --pcre2 '\b(?:refund|release|revert|cancel|void|reverse|unreserve)\w*\s*\(' | tr '\n' '\0' | xargs -0 -r rg --files-without-match --pcre2 '(?i:idempotency_?key|idempotency-key)|\bON\s+CONFLICT\b|\bsagaId\b|\bsaga_id\b|\bworkflowId\b|\bactivityId\b'
g '6d steps nobody can undo: what can still fail after them?'
each "$T/saga" rg -H -n --no-heading --pcre2 '\b(?:send\w*(?:Email|Mail|Sms|Notification)|notify\w*|createShipment|ship\w*|publish\w*)\s*\(' | "${NC[@]}"

}
scan > "$O/hits" 2> "$O/err"
awk -v cap="${CAP:-40}" -v full="$O/hits" '
  function done() { if (h != "" && !n) none = none "\n  " h; if (n > cap) print "   ... " n - cap " more in " full }
  /^## / { done(); h = substr($0, 4); n = 0; next }
  h != "" { if (++n == 1) print "## " h; if (n <= cap) print }
  END { done(); print "searched, no hit:" (none == "" ? " none" : none) }' "$O/hits"
awk '/^## / { h = substr($0, 4); next } NF { if (!(h in s)) print "NOT-RUN: " h ": " $0; s[h] = 1; bad = 1 } END { exit bad }' "$O/err"
