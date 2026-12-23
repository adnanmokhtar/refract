#!/usr/bin/env bash
# error-tracking-scan.sh: errors the tracker never sees or cannot explain (candidates by class)
# Usage: bash error-tracking-scan.sh [root ...]   from the repository root; default root "."
# Prints hits under one heading per class, then the classes with no hit. A hit is a candidate, not a finding.
# CAP=<n> lines printed per heading (default 40). Exit: 0 ran, 1 a search failed (named), 3 nothing ran.
if [ $# -gt 0 ]; then ROOTS=("$@"); else ROOTS=(.); fi
for r in "${ROOTS[@]}"; do [ -e "$r" ] || { echo "NOT-RUN: no such root: $r"; exit 3; }; done
command -v rg >/dev/null 2>&1 || { echo 'NOT-RUN: ripgrep (rg) is absent. Nothing was searched; search by hand.'; exit 3; }
rg --pcre2-version >/dev/null 2>&1 || { echo 'NOT-RUN: this ripgrep has no PCRE2. Nothing was searched; search by hand.'; exit 3; }
O="$(mktemp -d "${TMPDIR:-/tmp}/error-tracking-scan.XXXXXX")"
g() { echo "## $1"; echo "## $1" >&2; }
scan() {
X=(-g '!**/node_modules/**' -g '!**/{dist,build,out,target,bin,obj,vendor,.venv,venv,__pycache__,coverage,.next,.nuxt,.output,generated,__generated__}/**'
   -g '!**/{test,tests,__tests__,spec,specs,e2e,fixtures,__fixtures__,mocks,__mocks__,testdata,playwright,cypress}/**'
   -g '!**/*.{spec,test,e2e,e2e-spec,stories,story}.*' -g '!**/*_test.go' -g '!**/test_*.py' -g '!**/conftest.py'
   -g '!**/{migrations,migration,seeders,seeds,db/migrate,alembic/versions}/**' -g '!**/{locales,locale,i18n,translations,messages,lang}/**'
   -g '!**/{docs,ai,.claude}/**' -g '!*.{md,mdx,snap,lock}' -g '!**/*.min.*' -g '!**/{jest,vitest}.setup.*' -g '!**/setup{Tests,-tests}.*')
J=(-g '*.{ts,tsx,js,jsx,mjs,cjs}'); PY=(-g '*.py'); GO=(-g '*.go'); JV=(-g '*.{java,kt,kts}'); CS=(-g '*.cs'); RB=(-g '*.rb'); PHP=(-g '*.php')
CFG=(-g '*.{yml,yaml,json,toml,env,tf,properties}' -g '**/Dockerfile*' -g '**/Procfile' -g '.env*' -g '!**/node_modules/**' -g '!**/package-lock.json' -g '!**/{docs,ai,.claude}/**')
BUILD=(-g '**/{vite,webpack,rollup,next,nuxt,astro,svelte,remix}.config.*' -g '**/angular.json' -g '**/vue.config.*' -g '**/metro.config.*' -g '!**/node_modules/**')
NC=(rg -v --pcre2 '^[^:]+:\d+:\s*(?://|/\*|\*(?:\s|/|$)|#)')   # drops comment-only hit lines
TR='\b(?:Sentry\.(?:init|start)|sentry_sdk\.init|sentry\.Init|SentrySdk\.Init|UseSentry|SentryAndroid\.init|SentrySDK\.start|Bugsnag\.(?:start|configure)|Rollbar\.(?:init|configure)|new\s+Rollbar\s*\(|datadogRum\.init|Honeybadger\.configure|Raven\.config)\s*\('
CAP='captureException|capture_exception|CaptureException|Sentry\.capture|Bugsnag\.notify|\.notify\(|rollbar\.(?:error|critical)|Rollbar\.(?:error|critical)|Honeybadger\.notify|addError\('
# 0a GATE: tracker SDKs, bundler plugins and CLIs with versions (gate 3) — Sentry, Bugsnag, Rollbar, Datadog RUM / APM error tracking, Honeybadger, Crashlytics.
g '0a GATE tracker SDKs, bundler plugins and CLIs'
rg -n --no-heading --pcre2 '"(?:@sentry/[\w-]+|@bugsnag/[\w-]+|rollbar|@datadog/browser-(?:rum|logs)|dd-trace|@honeybadger-io/[\w-]+|@sentry/cli|@bugsnag/source-maps|@datadog/datadog-ci)"\s*:|^(?:sentry-sdk|bugsnag|rollbar|ddtrace|honeybadger)\b|getsentry/sentry-go|bugsnag/bugsnag-go|<artifactId>sentry[\w-]*<|io\.sentry:|Sentry(?:\.AspNetCore)?"\s+Version|gem\s+["\x27](?:sentry-\w+|bugsnag|rollbar)|"sentry/sentry(?:-laravel|-symfony)?"|firebase-crashlytics' -g '**/{package.json,requirements*.txt,pyproject.toml,go.mod,pom.xml,build.gradle*,*.csproj,Gemfile,composer.json}' -g '!**/node_modules/**' "${ROOTS[@]}"
# 0b process types and their start commands (§2): Dockerfile CMD / ENTRYPOINT, compose command, Procfile, k8s command, package.json start scripts.
g '0b process types and their start commands'
rg -n --pcre2 '^\s*(?:CMD|ENTRYPOINT)\b|^\s*command:\s*\S|^\w[\w-]*:\s+\S|"(?:start(?::\w+)?|worker|cron)"\s*:\s*"' -g '**/Dockerfile*' -g '**/{docker-compose,compose}*.y*ml' -g '**/Procfile' -g '**/package.json' -g '!**/node_modules/**' "${ROOTS[@]}"
# 1a tracker inits; 1b init files with no release; 1c with no environment (read the object: a spread or a factory hides keys); 1d the deploy-side env that supplies them.
INIT=(); while IFS= read -r f; do INIT+=("$f"); done < <(rg -l --pcre2 "$TR" "${X[@]}" "${ROOTS[@]}")
g '1a tracker inits: read the object, a spread or factory hides keys'
[ ${#INIT[@]} -gt 0 ] && rg -n -H --pcre2 "$TR" "${INIT[@]}" | "${NC[@]}"
g '1b init file with no release'
[ ${#INIT[@]} -gt 0 ] && rg --files-without-match --pcre2 '\brelease\b|\bappVersion\b|\bcode_version\b|\bversion\s*[:=]' "${INIT[@]}"
g '1c init file with no environment'
[ ${#INIT[@]} -gt 0 ] && rg --files-without-match --pcre2 '\benvironment\b|\breleaseStage\b|\benv\s*:' "${INIT[@]}"
g '1d release and environment supplied by the deploy'
rg -n --pcre2 '\b(?:SENTRY_(?:RELEASE|ENVIRONMENT)|DD_(?:VERSION|ENV)|BUGSNAG_(?:APP_VERSION|RELEASE_STAGE)|ROLLBAR_(?:ENV|CODE_VERSION)|VITE_(?:SENTRY_)?RELEASE|NEXT_PUBLIC_SENTRY_RELEASE)\b' -g '**/.github/workflows/*' "${BUILD[@]}" "${CFG[@]}" "${ROOTS[@]}" | "${NC[@]}"
# 2a process-level hooks wired to a log or a tracker; 2b Node server / worker / cron entry files; 2c Go goroutine spawns in files with no recover().
g '2a process-level hooks that exist'
rg -n --pcre2 'process\.on\(\s*["\x27](?:unhandledRejection|uncaughtException)|\b(?:sys|threading)\.excepthook\s*=|set_exception_handler\(|TaskScheduler\.UnobservedTaskException|AppDomain\.CurrentDomain\.UnhandledException|setDefaultUncaughtExceptionHandler\(|Thread\.UncaughtExceptionHandler' "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
g '2b server, worker and cron entry files: each process needs a hook'
rg -l --pcre2 'NestFactory\.create\w*\s*[<(]|\.listen\(\s*(?:\{|\d|port|PORT|process\.env)|new\s+Worker\s*\(|@Processor\(|cron\.schedule\(|new\s+CronJob\(|consumer\.run\(' "${J[@]}" "${X[@]}" "${ROOTS[@]}"
g '2c goroutines in a file with no recover (Go)'
rg -l --pcre2 '^\s*go\s+(?:func\b|\w+(?:\.\w+)*\()' "${GO[@]}" "${X[@]}" "${ROOTS[@]}" | xargs -r rg --files-without-match --pcre2 '\brecover\(\)'
# 3a builds that emit source maps; 3b upload mechanisms (bundler plugin, sentry-cli, datadog-ci, bugsnag-source-maps); 3c release names on the build side; 3d removed CLI verbs (precedents § 49).
g '3a builds that emit source maps'
rg -n --pcre2 '\bsourcemap\s*:\s*(?:true|["\x27](?:hidden|inline)["\x27])|\bdevtool\s*:\s*["\x27][\w-]*source-map|\bproductionBrowserSourceMaps\s*:\s*true|"sourceMap"\s*:\s*true|\bGENERATE_SOURCEMAP\s*=\s*true' -g '**/.env*' "${BUILD[@]}" "${ROOTS[@]}" | "${NC[@]}"
g '3b upload steps that exist'
rg -n --pcre2 'sentry(?:Vite|Webpack|Rollup|Esbuild)Plugin\(|withSentryConfig\(|@sentry/(?:vite|webpack|rollup|esbuild)-plugin|sentry-cli\s+(?:sourcemaps\s+(?:inject|upload)|debug-files\s+upload)|datadog-ci\s+sourcemaps\s+upload|bugsnag-source-maps\s+upload|filesToDeleteAfterUpload' -g '**/package.json' -g '**/.github/workflows/*' -g '*.{sh,mk}' -g '**/Makefile' "${BUILD[@]}" "${CFG[@]}" "${ROOTS[@]}" | "${NC[@]}"
g '3c release names on the build side'
rg -n -U --pcre2 'release\s*:\s*\{[^}]{0,200}?\bname\s*:\s*[^,\n}]+' "${BUILD[@]}" "${ROOTS[@]}"
g '3d sentry-cli verbs that version 3 removed'
rg -n --pcre2 'sentry-cli\s+(?:sourcemaps\s+explain|releases\s+files)' -g '**/.github/workflows/*' -g '*.{sh,mk}' -g '**/Makefile' -g '**/package.json' "${CFG[@]}" "${ROOTS[@]}"
# 4a boundary handlers that map an exception to a status (filters, advice, error middleware, framework hooks);
# 4b of those, the files with no tracker capture and no error-level log (read the 5xx branch of each).
BH=(); while IFS= read -r f; do BH+=("$f"); done < <(rg -l --pcre2 '@Catch\(|implements\s+ExceptionFilter|setErrorHandler\(|\(\s*err\w*\s*(?::\s*\w+)?\s*,\s*req\w*\s*(?::\s*\w+)?\s*,\s*res\w*\s*(?::\s*\w+)?\s*,\s*next\b|@(?:Rest)?ControllerAdvice|@ExceptionHandler\(|exception_handler\(|add_exception_handler\(|errorhandler\(|def\s+process_exception\(|handler500\s*=|UseExceptionHandler\(|IExceptionHandler\b|rescue_from\b|->renderable\(|function\s+render\(\s*\$request\s*,\s*Throwable' "${X[@]}" "${ROOTS[@]}")
g '4a files that map exceptions to a status'
echo "boundary handlers: ${#BH[@]}"; [ ${#BH[@]} -gt 0 ] && printf '  %s\n' "${BH[@]}"
g '4b of those, files with no tracker capture and no error log'
[ ${#BH[@]} -gt 0 ] && rg --files-without-match --pcre2 "$CAP|\b(?:logger|log|LOG|LOGGER|_log|this\.logger|self\.logger|Log|logging)\.(?:error|exception|critical|fatal|warn(?:ing)?|LogError|LogCritical)\(|\bLog(?:Error|Critical)\(|console\.(?:error|warn)\(|process\.stderr\.write\(|System\.err\.|printStackTrace\(|traceback\.print_exc\(|super\.catch\(|\braise\b|\bthrow\b(?!\s+new\s+HttpException)" "${BH[@]}"
# R routed to security when installed (listed, never graded here): event payload policy (precedents § 47) and maps a build ships to its public output.
g 'R routed to security: event payload policy'
rg -n --pcre2 '\b(?:sendDefaultPii|send_default_pii|dataCollection|include_local_variables|includeLocalVariables|beforeSend|before_send)\b' "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
}
scan > "$O/hits" 2> "$O/err"
awk -v cap="${CAP:-40}" -v full="$O/hits" '
  function done() { if (h != "" && !n) none = none "\n  " h; if (n > cap) print "   ... " n - cap " more in " full }
  /^## / { done(); h = substr($0, 4); n = 0; next }
  h != "" { if (++n == 1) print "## " h; if (n <= cap) print }
  END { done(); print "searched, no hit:" (none == "" ? " none" : none) }' "$O/hits"
awk '/^## / { h = substr($0, 4); next } NF { if (!(h in s)) print "NOT-RUN: " h ": " $0; s[h] = 1; bad = 1 } END { exit bad }' "$O/err"
