#!/usr/bin/env bash
# deploy-safety-scan.sh [root] : deploy units, migrations, locks, environments, rollout waits, shutdown and config per environment
# Every row is a candidate, never a finding. The number that opens a group is the class (§) in SKILL.md.
# A tool or lane that did not run prints NOT-RUN or blocked with the reason: that is never a clean result.
# Reads only; working files go to $SCAN (or a new folder under $TMPDIR). bash 3.2 and later.
# Windows (Git Bash): Python ends its lines with CRLF, and `python3` is often the shop's empty stub beside a real `python`.
[[ ! ${OSTYPE:-} =~ ^(msys|cygwin) ]] || python3() {
  local p; p=$(type -P python3) || p=""
  case "$p" in "" | */WindowsApps/*) p=python ;; esac
  PYTHONUTF8=1 "$p" "$@" | tr -d '\r'; return "${PIPESTATUS[0]}"
}
root="${1:-.}"; cd "$root" 2>/dev/null || { echo "NOT-RUN: no such folder: $root" >&2; exit 2; }
command -v rg >/dev/null 2>&1 || { echo "NOT-RUN: ripgrep (rg) is not installed. Nothing was searched: read the files with the questions in SKILL.md."; exit 2; }

X=(--hidden -g '!.git/**' -g '!**/node_modules/**' -g '!**/{dist,build,out,target,vendor,.venv,venv,__pycache__,coverage,.next,.turbo,generated}/**'
   -g '!**/{test,tests,__tests__,spec,e2e,fixtures,__fixtures__,mocks,__mocks__,testdata,examples}/**' -g '!**/*.{spec,test,e2e-spec}.*'
   -g '!**/{docs,ai,.claude}/**' -g '!*.{md,mdx,snap,lock,svg,map}' -g '!**/migrations/**' -g '!**/{locales,i18n}/**')
CI=(--hidden -g '.github/workflows/*.{yml,yaml}' -g '**/.gitlab-ci*.yml' -g '.gitlab/**/*.{yml,yaml}' -g '.circleci/*.{yml,yaml}' -g '**/bitbucket-pipelines.yml'
    -g '**/azure-pipelines*.yml' -g '**/Jenkinsfile*' -g '!**/{node_modules,vendor,fixtures,__fixtures__,testdata}/**')
SH=(-g '*.{sh,bash}' -g '**/Makefile' -g '**/Justfile' -g '!**/{node_modules,vendor,test,tests,fixtures,__fixtures__,testdata,docs,.claude,.git}/**')   # an include glob overrides hidden: exclude agent tooling
CODE=(-g '*.{ts,js,mjs,cjs,py,go,rb,java,kt,cs,php,ex,exs,rs}' -g '!*.d.ts')
NC=(rg -v --pcre2 '^[^:]+:\d+:\s*(#|//|\*|/\*)')   # drops comment-only hit lines
MIG='\bgetMigrator\(\)\s*\.\s*up\(|\bmikro-orm(-esm)?\s+migration:up\b|\bprisma\s+migrate\s+deploy\b|migrationsRun\s*:\s*true|\.runMigrations\(|\bmanage\.py\s+migrate\b|\brails\s+db:(migrate|prepare)\b|\balembic\s+upgrade\b|\bknex\s+migrate:latest\b|\bsequelize(-cli)?\s+db:migrate\b|\bdrizzle-kit\s+migrate\b|\bDatabase\.Migrate\(\)|\bphp\s+artisan\s+migrate\b|\bgoose\s+(-\S+\s+)*up\b|\bflyway\s+(-\S+\s+)*migrate\b|\bliquibase\s+(--\S+\s+)*update\b|\bspring\.(flyway|liquibase)\.enabled\s*[=:]\s*true'
SIG="process\.(on|once)\(\s*(['\"](SIGTERM|SIGINT)['\"]|[A-Za-z_\$][\w\$]*\s*,)|\benableShutdownHooks\s*\(|signal\.Notify(Context)?\(|\.Shutdown\(\s*\w*[cC]tx|server\.shutdown\s*[=:]\s*graceful|IHostApplicationLifetime|ApplicationStopping|\bSignal\.trap\(|@godaddy/terminus|\bcreateTerminus\(|\blightship\b|http-terminator|close-with-grace|\bcloseWithGrace\("
G=.claude/scripts/ci-graph.py; [ -f "$G" ] || G="$HOME/.claude/templates/repo-baseline/.claude/scripts/ci-graph.py"
SCAN="${SCAN:-$(mktemp -d "${TMPDIR:-/tmp}/deploy-safety.XXXXXX")}"; echo "SCAN=$SCAN"
RENDERS() { find "$SCAN" -maxdepth 1 -name 'render-*.yaml' | sort; }   # no bare glob: zsh aborts on a glob with no match
echo '# 0a inventory: CI files, deploy scripts, platform release files; service roots (a server or worker dependency)'
rg --files "${CI[@]}" . | sort; rg --files "${SH[@]}" . | sort; rg --files . -g '{Procfile,fly.toml,render.yaml,app.json,railway.*,app.yaml}' -g '!**/node_modules/**'
{ rg -l --pcre2 -g '**/package.json' "${X[@]}" '"(express|fastify|@nestjs/core|koa|@hapi/hapi|hono|bullmq|bull|bee-queue|@nestjs/microservices)"\s*:' .
  rg -l --pcre2 -g '**/{requirements*.txt,pyproject.toml,Pipfile}' "${X[@]}" '(?i)^\s*["\x27]?(gunicorn|uvicorn|hypercorn|django|flask|fastapi|celery)\b' .
  rg -l -g '**/*.go' "${X[@]}" -e '^package main$' . | while IFS= read -r f; do d=${f%/*}; while [ "$d" != "." ] && [ ! -f "$d/go.mod" ]; do d=${d%/*}; done; echo "$d/go.mod"; done
  rg -l -g '**/Gemfile' "${X[@]}" -e '\b(rails|puma|sidekiq)\b' .
  rg -l -g '**/{pom.xml,build.gradle,build.gradle.kts}' "${X[@]}" -e 'spring-boot' .; rg -l -g '**/*.csproj' "${X[@]}" -e 'Microsoft\.NET\.Sdk\.Web' .
} | sed 's|/[^/]*$||' | sort -u > "$SCAN/roots.txt"
[ "$(wc -l < "$SCAN/roots.txt")" -gt 1 ] && sed -i.bak '/^\.$/d' "$SCAN/roots.txt"; ROOTS=(); while IFS= read -r r; do ROOTS+=("$r"); done < "$SCAN/roots.txt"; echo "roots: ${ROOTS[*]:-none}"
echo '# 0b render (offline, isolated kubeconfig); reuse the infrastructure render when it is there'
if [ -z "$(RENDERS)" ]; then RS=.claude/skills/k8s-render-scan/scripts/render.sh
  if [ -f "$RS" ]; then bash "$RS" . --out="$SCAN" --quiet; echo "render.sh exit=$?"; else
    rg --files . -g '**/kustomization.{yml,yaml}' "${X[@]}" | sed 's|/[^/]*$||' | while IFS= read -r d; do
      kubectl --kubeconfig="$SCAN/none.kubeconfig" kustomize "$d" > "$SCAN/render-$(echo "$d" | tr '/.' '__').yaml" 2>>"$SCAN/render.err" || echo "render FAILED: $d"; done
    rg --files . -g '**/Chart.yaml' "${X[@]}" | sed 's|/[^/]*$||' | while IFS= read -r d; do
      helm template x "$d" --kubeconfig "$SCAN/none.kubeconfig" > "$SCAN/render-$(echo "$d" | tr '/.' '__').yaml" 2>>"$SCAN/render.err" || echo "render FAILED: $d"; done; fi; fi
ls "$SCAN" | rg '^render-.*\.yaml$'
echo '# 0c graph (GitHub): deploy jobs, concurrency, gating; exit 2 = NOT-RUN, never clean'
if [ -n "$(rg --files --hidden -g '.github/workflows/*.{yml,yaml}' .)" ]; then python3 "$G" . --check=deploy-gate,deploy-concurrency --deploy-ancestors ${SETTINGS_DIR:+--settings-dir="$SETTINGS_DIR"} > "$SCAN/graph.txt"; echo "ci-graph exit=$?"
  rg 'deploys=yes|publishes=yes|DEPLOY-|GROUP-NOT-ENV|ENV-SPLIT|WORKFLOW_RUN|ENVIRONMENT|NOT-RUN|UNREADABLE' "$SCAN/graph.txt"; else echo 'ci-graph: N/A (no GitHub workflow)'; fi
echo '# 0d deploy units on every platform and in scripts: verbs, environment, mutex, unwaited verbs, smoke, version check, migrate order'
# The program text is written from inside the working folder: bash keeps a here-document in a folder it can write to, and the root may be read-only.
( cd "$SCAN" && cat > deploy-files.awk <<'AWK'
function flush() { if (u != "" && (nv || env == "yes")) printf "%s:%d: UNIT %s unit=%s verbs=%d unwaited=%d env=%s mutex=%s interruptible=%s smoke=%s version=%s migrate=%s first=%s\n", FILENAME, (ml ? ml : ul), p, u, nv, pend, (p == "script" ? "n/a" : env), mtx, intr, smk, ver, mig, mut
  u=""; mut="-"; ml=0; nv=0; pend=0; env="no"; mtx=wmx; intr="no"; smk="no"; ver="no"; mig="no" }
function start(n) { flush(); u=n; ul=FNR }
BEGIN { V = "kubectl([ \t]+[^ \t|;&]+)*[ \t]+(apply|set[ \t]+image|replace|rollout[ \t]+(restart|undo)|create)([^A-Za-z0-9_-]|$)|kustomize[ \t]+edit[ \t]+set[ \t]+image|helm[ \t]+(upgrade|install|rollback)|terraform[ \t]+apply|tofu[ \t]+apply|pulumi[ \t]+up|fly(ctl)?[ \t]+deploy|railway[ \t]+up|vercel.*--prod|netlify[ \t]+deploy.*--prod|aws[ \t]+(ecs[ \t]+update-service|lambda[ \t]+update-function-code)|gcloud[ \t]+run[ \t]+deploy|az[ \t]+webapp[ \t]+deploy|serverless[ \t]+deploy|cdk[ \t]+deploy|argocd[ \t]+app[ \t]+sync" }
FNR==1 { p = (FILENAME ~ /\.github\/workflows/) ? "gh" : (FILENAME ~ /gitlab/) ? "gl" : (FILENAME ~ /Jenkinsfile/) ? "jenkins" : (FILENAME ~ /\.(sh|bash)$|Makefile|Justfile/) ? "script" : "ci"
  wmx="no"; injobs=0; if (p != "gh" && p != "gl" && p != "jenkins") start("(file)") }
/^[ \t]*(#|\/\/)/ || /^[ \t]*(\|\|[ \t]*)?(die|echo|say|warn|printf|log|info|fail)[ \t(]/ { next }
p=="gh" && /^jobs:/ { injobs=1; next }
p=="gh" && /^concurrency:/ { wmx="workflow-group" }
p=="gh" && injobs && /^  [A-Za-z0-9_-]+:[ \t]*$/ { n=$1; sub(/:$/, "", n); start(n); next }
p=="gl" && /^[A-Za-z0-9_.-]+:[ \t]*$/ { n=$1; sub(/:$/, "", n); if (n !~ /^(stages|variables|default|workflow|include|image|services|cache|before_script|after_script)$/) start(n); next }
p=="jenkins" && /disableConcurrentBuilds|lock[ \t]*\(/ { wmx="jenkins-lock"; mtx=wmx }
p=="jenkins" && /stage[ \t]*\([ \t]*['"]/ { n=$0; sub(/.*stage[ \t]*\([ \t]*['"]/, "", n); sub(/['"].*/, "", n); start(n) }
u=="" { next }
/^[ \t]+(environment|deployment_tier|deployment)[ \t]*:/ || (p=="jenkins" && /input[ \t]*\(/) { env="yes" }
/^[ \t]+(concurrency|resource_group)[ \t]*:/ { mtx = ($1 ~ /resource_group/) ? "resource_group" : "job-group" }
p=="script" && /flock|mkdir[^#]*\.lock|--lock|(^|[^a-z])lease([^a-z]|$)/ { mtx="script-lock" }
/interruptible[ \t]*:[ \t]*true/ { intr="yes" }
{ w = match($0, /rollout[ \t]+status|--wait|--rollback-on-failure|--atomic|services-stable|argocd[ \t]+app[ \t]+wait|rollouts[ \t]+status|kubectl([ \t]+[^ \t|;&]+)*[ \t]+wait([^A-Za-z0-9_-]|$)/); wp = RSTART }
$0 ~ V {
  nv++; vp = match($0, V); if (!w) { if ($0 !~ /kustomize[ \t]+edit/) pend++ } else if (wp < vp && pend > 0) pend--; if (mut == "-") { mut=$0; sub(/^[ \t-]*(run:|sh)?[ \t'"]*/, "", mut); mut=substr(mut, 1, 40); gsub(/[ \t]/, "_", mut); ml=FNR }; next }
w && pend > 0 { pend-- }
/curl|wget|smoke|k6[ \t]+run|hey[ \t]/ { smk="yes"; if ($0 ~ /version|[Ss][Hh][Aa]|COMMIT/) ver="yes" }
/jsonpath=[^ ]*image/ && ver == "no" { ver="spec" }
/getMigrator|migration:up|migrate[ \t]+deploy|manage\.py[ \t]+migrate|db:migrate|db:prepare|alembic[ \t]+upgrade|migrate:latest|drizzle-kit[ \t]+migrate|artisan[ \t]+migrate|goose[ \t].*up|flyway.*migrate|liquibase.*update/ { mig = (nv == 0) ? "before" : "AFTER-DEPLOY" }
END { flush() }
AWK
) || echo "NOT-RUN: could not write deploy-files.awk into $SCAN: its rows below are missing, not clean"
rg --files "${CI[@]}" "${SH[@]}" . | sort | while IFS= read -r f; do awk -f "$SCAN/deploy-files.awk" "$f"; done
echo '# 1a migrate signals x where they run'
rg -n --pcre2 "${X[@]}" "$MIG" . | "${NC[@]}" | sort | awk -F: '{w="boot-code"; f=$1
  if (f ~ /(Dockerfile|Containerfile|entrypoint)/) w="image/entrypoint"; else if (f ~ /\.(sh|bash)$|Makefile|Justfile/) w="script"; else if (f ~ /(\.github\/|gitlab-ci|\.gitlab\/|\.circleci|Jenkinsfile|azure-pipelines|bitbucket-pipelines)/) w="ci-step"
  else if (f ~ /\.(ya?ml|tpl)$/) w="manifest"; else if (f ~ /(Procfile|fly\.toml|render\.yaml|app\.json|railway)/) w="platform-release"; else if (f ~ /package\.json$/) w="npm-script"; print w "\t" $0 }'
echo '# 1b placement: initContainers, hooks, Jobs; hooks with no delete policy'
rg -n --pcre2 -g '*.{yml,yaml,tpl}' "${X[@]}" '^\s*initContainers\s*:|helm\.sh/hook["\x27]?\s*:|argocd\.argoproj\.io/hook["\x27]?\s*:|^\s*kind\s*:\s*Job\b' . | "${NC[@]}"
rg -l --pcre2 -g '*.{yml,yaml,tpl}' "${X[@]}" 'helm\.sh/hook["\x27]?\s*:' . | while IFS= read -r f; do rg -q --pcre2 'helm\.sh/hook-delete-policy["\x27]?\s*:' "$f" || echo "$f: HOOK-NO-DELETE-POLICY"; done
echo '# 1c replica floor per rendered workload (replicas, HPA minReplicas, KEDA minReplicaCount) and on platform files'
FLOOR='/^---/ { k=""; n="" } /^kind:/ { k=$2 } /^  name:/ && n == "" { n=$2 } /^metadata:.*name:/ && n == "" { n=$0; sub(/.*name:[ \t]*/, "", n); sub(/[ ,}].*/, "", n) } /^  (replicas|minReplicas|minReplicaCount):/ { print F ": " k "/" n " " $1 " " $2 }'
if [ -n "$(RENDERS)" ]; then RENDERS | while IFS= read -r f; do awk -v F="${f##*/}" "$FLOOR" "$f"; done
else rg -l --pcre2 -g '*.{yml,yaml}' "${X[@]}" '^kind:\s*(Deployment|StatefulSet|HorizontalPodAutoscaler|ScaledObject)\b' . | while IFS= read -r f; do awk -v F="raw:$f" "$FLOOR" "$f"; done; fi
rg -n --pcre2 "${X[@]}" '\b(min_machines_running|desired_count|min_instances|instance_count|numInstances|minScale)\b\s*[=:]\s*["\x27]?\d+' . | "${NC[@]}"
echo '# 1d controls: release phases (Heroku, Fly, Render), leader gates, lock switches (Prisma, Rails advisory_locks, Laravel --isolated)'
rg -n --pcre2 -g 'Procfile*' -g 'fly.toml' -g 'render.yaml' -g 'app.json' -g 'railway.*' "${X[@]}" '^\s*release\s*:|\brelease_command\b|\bpreDeployCommand\b|\bpredeploy\b' .
rg -n --pcre2 "${X[@]}" '\b(RUN_MIGRATIONS|MIGRATE_ON_BOOT|PRISMA_SCHEMA_DISABLE_ADVISORY_LOCK)\b|advisory_locks\s*:\s*false|\bmigrate\b[^\n]*--isolated\b|\bpg_(try_)?advisory_(xact_)?lock\b' . | "${NC[@]}"
echo '# 1e auto-rollback in a deploy unit; contract statements in migration dirs (database migration-safety decides)'
rg -n --pcre2 "${CI[@]}" "${SH[@]}" '(?:--atomic|--rollback-on-failure)\b|\brollout\s+undo\b|\bautoRollback\b|deployment_circuit_breaker' . | "${NC[@]}" | tee "$SCAN/autorollback.txt"
[ -s "$SCAN/autorollback.txt" ] && rg -l -i --pcre2 -g '**/migrations/**' -g '!**/node_modules/**' '\bdrop\s+(column|table)\b|\brename\s+(column|to)\b|\balter\s+column\b[^\n]*\b(type|set\s+not\s+null)\b' . | sort
echo '# 2 non-GitHub mutex lines (the UNIT rows carry mutex= per unit)'
rg -n --pcre2 "${CI[@]}" '^\s*interruptible\s*:\s*true\b|^\s*resource_group\s*:|\bdisableConcurrentBuilds\s*\(|\block\s*\(' . | "${NC[@]}"
echo '# 5a per service root: a shutdown signal in code, or a server that owns it (python/ruby/jvm: read the timeout)'
while IFS= read -r r; do [ -z "$r" ] && continue
  if [ -n "$(rg -n --pcre2 "${CODE[@]}" "${X[@]}" "$SIG" "$r" | "${NC[@]}" | head -1)" ]; then echo "$r: handler present"
  elif [ -n "$(rg -l --pcre2 -g '**/{requirements*.txt,pyproject.toml,Pipfile,Gemfile,pom.xml,build.gradle*}' '(?i)\b(gunicorn|uvicorn|hypercorn|celery|puma|sidekiq|spring-boot)\b' "$r")" ]; then echo "$r: server-managed (read the graceful timeout, 5c)"
  else echo "$r: NO-SHUTDOWN-HANDLER"; fi; done < "$SCAN/roots.txt"
echo '# 5b NestJS: lifecycle hooks vs enableShutdownHooks / a manual SIGTERM handler (comment lines dropped)'
while IFS= read -r r; do rg -q '"@nestjs/core"' "$r/package.json" 2>/dev/null || continue
  H=$(rg -n --pcre2 "${CODE[@]}" "${X[@]}" '\b(onModuleDestroy|beforeApplicationShutdown|onApplicationShutdown)\s*\(' "$r" | "${NC[@]}" | wc -l | tr -d ' ')
  E=$(rg -n --pcre2 "${CODE[@]}" "${X[@]}" '\benableShutdownHooks\s*\(' "$r" | "${NC[@]}" | head -1)
  M=$(rg -n --pcre2 "${CODE[@]}" "${X[@]}" "process\.(on|once)\(\s*(['\"](SIGTERM|SIGINT)['\"]|[A-Za-z_\$][\w\$]*\s*,)" "$r" | "${NC[@]}" | head -1)
  if [ -n "$E" ]; then echo "$r: hooks=$H enableShutdownHooks: $E"; elif [ -n "$M" ]; then echo "$r: hooks=$H manual handler (read: awaits app.close()?): $M"
  else echo "$r: NEST-HOOKS-INERT hooks=$H"; fi; done < "$SCAN/roots.txt"
echo '# 5c drain numbers the app sets (infrastructure k8s-availability-scan §7 does the THR-SHUTDOWN-GRACE arithmetic)'
rg -n --pcre2 -g '*.{conf,toml,ini,yml,yaml,properties}' "${CODE[@]}" "${X[@]}" '(?i)\b(shutdown|drain|grace(ful)?)[_-]?(drain[_-]?)?(timeout|delay|period|seconds|ms)\w*\s*[:=]\s*[\d_.]+|--graceful-timeout[ =]\d+|--timeout-graceful-shutdown[ =]\d+|timeout-per-shutdown-phase|\bforceCloseConnections\b|ShutdownTimeout' . | "${NC[@]}"
echo '# 6a read set (code) vs declared set (.env.example, compose, rendered env); envFrom refs make the declared set partial'
: > "$SCAN/env-read.txt"; [ ${#ROOTS[@]} -gt 0 ] && rg -o --no-filename --pcre2 "${CODE[@]}" "${X[@]}" -r '$1$2$3$4$5$6$7$8' -e 'process\.env\.([A-Z][A-Z0-9_]+)' -e "process\.env\[['\"]([A-Z][A-Z0-9_]+)" -e 'import\.meta\.env\.([A-Z][A-Z0-9_]+)' -e "os\.(?:environ\[|environ\.get\(|getenv\()['\"]([A-Z][A-Z0-9_]+)" -e 'os\.Getenv\("([A-Z][A-Z0-9_]+)' -e "ENV(?:\.fetch\(|\[)['\"]([A-Z][A-Z0-9_]+)" -e 'System\.getenv\("([A-Z][A-Z0-9_]+)' -e 'env::var\("([A-Z][A-Z0-9_]+)' "${ROOTS[@]}" | sort -u > "$SCAN/env-read.txt"
{ rg -o --no-filename --hidden --pcre2 -r '$1' -g '**/.env.{example,sample,template,dist}' -g '!**/node_modules/**' '^\s*(?:export\s+)?([A-Z][A-Z0-9_]+)=' .
  rg -o --no-filename --pcre2 -r '$1$2' -g '*compose*.{yml,yaml}' -g '!**/node_modules/**' '^\s+([A-Z][A-Z0-9_]+)\s*:|^\s+-\s*([A-Z][A-Z0-9_]+)=' .
  RENDERS | while IFS= read -r f; do rg -o --no-filename --pcre2 -r '$1$2' '^\s*-\s*name\s*:\s*["\x27]?([A-Z][A-Z0-9_]+)|^\s*-\s*([A-Z][A-Z0-9_]+)=' "$f"; done; } | sort -u > "$SCAN/env-declared.txt"
echo "read=$(wc -l < "$SCAN/env-read.txt" | tr -d ' ') declared=$(wc -l < "$SCAN/env-declared.txt" | tr -d ' ')"
echo "read, not declared: $(comm -23 "$SCAN/env-read.txt" "$SCAN/env-declared.txt" | tr '\n' ' ')"; echo "declared, never read: $(comm -13 "$SCAN/env-read.txt" "$SCAN/env-declared.txt" | tr '\n' ' ')"
rg -n --pcre2 -g '*.{yml,yaml}' "${X[@]}" '\b(secretRef|configMapRef)\s*:|\benv_file\s*:' . | "${NC[@]}"
echo '# 6b runtime versions per environment: version files, engines, FROM per Dockerfile, CI setup-*'
rg -n --pcre2 --hidden -g '.nvmrc' -g '.node-version' -g '.python-version' -g '.tool-versions' -g '!**/node_modules/**' '\S' .
rg -n --pcre2 -g '**/package.json' "${X[@]}" '"node"\s*:\s*"[^"]+"' .
rg -n --pcre2 -g '**/Dockerfile*' -g '**/*.dockerfile' -g '**/Containerfile*' "${X[@]}" '^\s*FROM\s+(\S+/)?(node|python|golang|ruby|eclipse-temurin|openjdk|php|dotnet/aspnet):\S+' .
rg -n --pcre2 "${CI[@]}" '\b(node-version|python-version|go-version|ruby-version|java-version)\s*:\s*\S+' . | "${NC[@]}"
