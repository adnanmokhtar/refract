#!/usr/bin/env bash
# log-signal-scan.sh: log lines that will not help on-call (candidates by class)
# Usage: bash log-signal-scan.sh [root ...]   from the repository root; default root "."
# Prints hits under one heading per class, then the classes with no hit. A hit is a candidate, not a finding.
# CAP=<n> lines printed per heading (default 40). Exit: 0 ran, 1 a search failed (named), 3 nothing ran.
if [ $# -gt 0 ]; then ROOTS=("$@"); else ROOTS=(.); fi
for r in "${ROOTS[@]}"; do [ -e "$r" ] || { echo "NOT-RUN: no such root: $r"; exit 3; }; done
command -v rg >/dev/null 2>&1 || { echo 'NOT-RUN: ripgrep (rg) is absent. Nothing was searched; search by hand.'; exit 3; }
rg --pcre2-version >/dev/null 2>&1 || { echo 'NOT-RUN: this ripgrep has no PCRE2. Nothing was searched; search by hand.'; exit 3; }
O="$(mktemp -d "${TMPDIR:-/tmp}/log-signal-scan.XXXXXX")"
g() { echo "## $1"; echo "## $1" >&2; }
scan() {
X=(-g '!**/node_modules/**' -g '!**/{dist,build,out,target,bin,obj,vendor,.venv,venv,__pycache__,coverage,.next,.nuxt,.output,generated,__generated__}/**'
   -g '!**/{test,tests,__tests__,spec,specs,e2e,fixtures,__fixtures__,mocks,__mocks__,testdata,playwright,cypress}/**'
   -g '!**/*.{spec,test,e2e,e2e-spec,stories,story}.*' -g '!**/*_test.go' -g '!**/test_*.py' -g '!**/conftest.py'
   -g '!**/{migrations,migration,seeders,seeds,db/migrate,alembic/versions}/**' -g '!**/{locales,locale,i18n,translations,messages,lang}/**'
   -g '!**/{docs,ai,.claude}/**' -g '!*.{md,mdx,snap,lock}' -g '!**/*.min.*')
J=(-g '*.{ts,tsx,js,jsx,mjs,cjs}'); PY=(-g '*.py'); GO=(-g '*.go'); JV=(-g '*.{java,kt,kts}'); CS=(-g '*.cs'); RB=(-g '*.rb'); PHP=(-g '*.php')
for d in $(rg -l --pcre2 '"(?:react|react-native|vue|svelte|@angular/core|solid-js|preact|expo)"\s*:' -g '**/package.json' -g '!**/node_modules/**' "${ROOTS[@]}" | xargs -r rg --files-without-match --pcre2 '"(?:@nestjs/core|fastify|express|koa|@hapi/hapi|hono|next|nuxt|@sveltejs/kit|@remix-run/node|pino|winston|bullmq)"\s*:' | xargs -r -n1 dirname); do [ "$d" != . ] && X+=(-g "!${d#./}/**"); done
NC=(rg -v --pcre2 '^[^:]+:\d+:\s*(?://|/\*|\*(?:\s|/|$)|#)')   # drops comment-only hit lines
LGN=$(rg -o --no-filename --pcre2 '\b(?:readonly|private|protected|public|const|let|var)\s+(?:readonly\s+)?\K\w+(?=\s*(?::\s*(?:PinoLogger|Logger|LoggerService|winston\.Logger)\b|=\s*(?:new\s+Logger\(|pino\(|(?:winston\.)?createLogger\()))' "${J[@]}" "${X[@]}" "${ROOTS[@]}" | sort -u | paste -sd'|' -)
LG="\\b(?:logger|log|LOG|LOGGER|_log|self\\.logger|req\\.log|request\\.log|ctx\\.log|(?:this\\.)?(?:logger|log${LGN:+|$LGN}))"
OK="(?:$LG\.\w+\(|\.(?:inc|add|observe|record)\(|recordException|addEvent|captureException|capture_exception|\b(?:next|reject|cb|callback|done)\(\s*\w|\bthrow\b|\braise\b)"
# 0a logger libraries and versions (gate 3); 0b logger construction, serializers, mixins; 0c global error boundaries (§ 39).
g '0a logger libraries and versions'
rg -n --no-heading --pcre2 '"(?:pino|pino-http|pino-pretty|nestjs-pino|winston|bunyan|@nestjs/core|fastify|nestjs-cls|@opentelemetry/(?:sdk-node|instrumentation-pino|instrumentation-winston|auto-instrumentations-node))"\s*:|^(?:structlog|loguru|python-json-logger|asgi-correlation-id|opentelemetry-\S+)\b|go\.uber\.org/zap|rs/zerolog|sirupsen/logrus|<artifactId>(?:logback-classic|log4j-core|logstash-logback-encoder)<' -g '**/{package.json,requirements*.txt,pyproject.toml,go.mod,pom.xml,build.gradle*}' -g '!**/node_modules/**' "${ROOTS[@]}"
g '0b logger setup: read its serializers, formatters and mixin once; they settle whole groups'
rg -n --pcre2 '\bpino\(|\bpinoHttp\(|LoggerModule\.forRoot(?:Async)?\(|createLogger\(|structlog\.configure\(|logging\.config\.dictConfig|zap\.New\w*\(|slog\.New\(|zerolog\.New\(|serializers\s*:|\bformatters\s*:|\bmixin\s*[:(]' "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
g '0c files with a global error boundary: does it log the cause, and at which status'
rg -l --pcre2 '@Catch\(|implements\s+ExceptionFilter|setErrorHandler\(|@ControllerAdvice|@exception_handler|add_exception_handler|rescue_from' "${X[@]}" "${ROOTS[@]}"
# 1a a handler that returns a value not carrying the error, with no log, metric, span event, forward or rethrow. In JS/TS
#    only when its try awaits (a sync parse-or-default is CQ precedent 16); then JVM/C#/PHP, Python, Go.
g '1a a handler returns a fallback value with no log, counter, span event or rethrow (JS/TS)'
rg -n -U --pcre2 "\}\s*catch\s*(?:\(\s*(\w+)\b[^)]*\))?\s*\{(?![^{}]*$OK)(?![^{}]*\breturn\b[^;{}]*\b\1\b)[^{}]*?\breturn\b[^{}]*\}" "${J[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | grep -E ':[0-9]+:[[:space:]]*\}[[:space:]]*catch' | while IFS=: read -r f n _; do
  awk -v n="$n" 'NR<n{L[NR]=$0;next} {d=match($0,/[^ \t]/); for(i=n-1;i>0;i--) if(match(L[i],/[^ \t]/)==d && L[i]~/(^|[^A-Za-z_])try[ \t]*\{/){ for(j=i;j<n;j++) if(L[j]~/(^|[^A-Za-z_])await[ \t(]/){print FILENAME":"n":"$0; exit} exit } exit}' "$f"; done
g '1a the same (JVM, .NET, PHP)'
rg -n -U --pcre2 "\}\s*catch\s*(?:\(\s*(\w+)\b[^)]*\))?\s*\{(?![^{}]*$OK)(?![^{}]*\breturn\b[^;{}]*\b\1\b)[^{}]*?\breturn\b[^{}]*\}" "${JV[@]}" "${CS[@]}" "${PHP[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
g '1a the same (Python)'
rg -n -U --pcre2 '^[ \t]*except\b[^:\n]*:[ \t]*\n(?:[ \t]*(?:#[^\n]*)?\n)*[ \t]+return\b' "${PY[@]}" "${X[@]}" "${ROOTS[@]}"
g '1a the same (Go)'
rg -n -U --pcre2 'if\s+err\s*!=\s*nil\s*\{\s*\n?\s*(?:return\b(?![^\n]*\berr\b)|(?!_\s*=)\w+\s*=)[^\n]*\n?\s*\}' "${GO[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
# 1b .catch(() => fallback) and contextlib.suppress; 1c a catch whose only log is debug / trace / info (debug/trace → §1, info → §4).
g '1b .catch(() => fallback) or contextlib.suppress'
rg -n --pcre2 "\.catch\(\s*(?:\(\s*\w*\s*\)|\w+)\s*=>\s*+(?!\{|undefined\b|null\b|void\b|set[A-Z]|$LG)[^)]|contextlib\.suppress\(|^\s*with\s+suppress\(" "${J[@]}" "${PY[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
g '1c the catch logs only at debug, trace or info (debug and trace are class 1, info is class 4)'
rg -n -U --pcre2 "\bcatch\s*(?:\([^)]*\))?\s*\{[^{}]{0,300}?$LG\.(?:debug|trace|verbose|info|log)\(" "${J[@]}" "${JV[@]}" "${CS[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
# 2a the eval's widened Node grep (message only, String(e), toString(); error(msg, err.stack) excluded), receiver widened to $LG.
g '2a only the message or String(e) reaches the error line (Node)'
rg -n --pcre2 "${J[@]}" "${X[@]}" "$LG"'\.(?:error|warn|fatal)\((?![^\n]*,\s*\w+\.stack\s*[,)])(?:[^()\n]|\([^()\n]*\))*(?:\$\{[^}]*\.message\b|\bString\(\s*(?:e|err|error|ex|exception)\s*\)|\b(?:e|err|error|ex)\.toString\(\))' "${ROOTS[@]}" | "${NC[@]}"
# 2b the catch binding never reaches the error/warn statement (anchored on `} catch (` so an ExceptionFilter.catch() method is no hit).
g '2b the caught error never reaches the error line'
rg -n -U --pcre2 "\}\s*catch\s*\(\s*(\w+)\b[^)]*\)\s*\{(?:(?!\b\1\b)[^{}])*?$LG\.(?:error|warn|fatal)\((?:\\$\{(?:(?!\b\1\b)[^}])*\}|(?!\b\1\b)[^;{}])*\)\s*;" "${J[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
# 2c error(msg, err): err dropped by pino, PinoLogger and the Nest façade over nestjs-pino; 2d { error: err } (read 0b: § 22).
g '2c error('\''msg'\'', err): pino, PinoLogger and the Nest logger over pino drop err'
rg -n -U --pcre2 "$LG\.(?:error|warn|fatal)\(\s*(?:'[^'\n]*'|\"[^\"\n]*\"|\`[^\`]*\`)\s*,\s*(?:e|err|error|ex|exception)\s*,?\s*\)" "${J[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
g '2d { error: err }: lost unless 0b shows an error serializer'
rg -n --pcre2 "$LG\.(?:error|warn|fatal)\(\s*\{[^}\n]*\berror\s*:" "${J[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
# 2e winston loggers with no format.errors; 2f Python error in an except with no exc_info (TRY400 fallback); 2f2 structlog error=str(e);
# 2g Go err.Error() as a string field; 2h Java concatenation / printStackTrace; 2i .NET; 2j Ruby; 2k PHP (starts with '-', so -e).
g '2e winston logger with no format.errors'
rg -l --pcre2 '\bcreateLogger\(' "${J[@]}" "${X[@]}" "${ROOTS[@]}" | xargs -r rg -l --pcre2 '\bwinston\b' | xargs -r rg --files-without-match --pcre2 'format\.errors\('
g '2f log.error in an except with no exc_info (Python)'
rg -n -U --pcre2 '^[ \t]*except\b[^\n]*:[ \t]*\n(?:[ \t]+[^\n]*\n){0,8}?[ \t]+(?:logger|log|LOG|_log|self\.logger|logging)\.error\((?![^\n]*exc_info)[^\n]*' "${PY[@]}" "${X[@]}" "${ROOTS[@]}"
g '2f2 error=str(e) as a field (Python)'
rg -n --pcre2 '\b(?:error|err|exc|exception)\s*=\s*(?:str|repr)\(\s*\w+\s*\)' "${PY[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
g '2g err.Error() as a string field (Go)'
rg -n --pcre2 '(?:zap|slog)\.String\(\s*"(?:err|error)"\s*,\s*\w+\.Error\(\)|WithField\(\s*"(?:err|error)"\s*,\s*\w+\.Error\(\)|"(?:err|error)"\s*,\s*\w+\.Error\(\)' "${GO[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
g '2h concatenated throwable or printStackTrace (JVM)'
rg -n --pcre2 '\.(?:error|warn)\(\s*"[^"]*"\s*\+\s*\w*(?:e|ex|exc|t|err|throwable)\b(?:\.getMessage\(\))?\s*\)|\.printStackTrace\(\)' "${JV[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
g '2i ex.Message or an interpolated exception (.NET)'
rg -n --pcre2 'Log(?:Error|Critical|Warning)\(\s*(?:\w+\.Message\s*\)|\$"[^"]*\{\s*(?:e|ex|exception)\b)' "${CS[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
g '2j e.message (Ruby)'
rg -n --pcre2 'logger\.(?:error|fatal|warn)[ (]+[^\n]*\b(?:e|ex|err|error)\.message\b' "${RB[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
g '2k getMessage() alone (PHP)'
rg -n --pcre2 "${PHP[@]}" "${X[@]}" -e '->(?:error|critical|warning|alert|emergency)\(\s*\$\w+->getMessage\(\)\s*\)' "${ROOTS[@]}" | "${NC[@]}"
# 3a interpolated messages (Node, Python, Go/JVM/.NET); 3b stdout in server code; 3b2 deploy files that run a script (read those
#    scripts as production); 3c Nest bootstraps with no logger hand-off; 3d pretty transports (read the guard).
g '3a data interpolated into the message (Node)'
rg -n --pcre2 "$LG\.(?:trace|debug|info|log|warn|error|fatal)\(\s*\`[^\`]*\\$\{" "${J[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
g '3a the same (Python)'
rg -n --pcre2 '\b(?:logger|logging|log|LOG|_log|self\.logger)\.(?:debug|info|warning|warn|error|exception|critical)\(\s*(?:f["\x27]|["\x27][^"\x27]*["\x27]\s*(?:%|\.format\())' "${PY[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
g '3a the same (Go, JVM, .NET)'
rg -n --pcre2 'slog\.\w+\(\s*(?:ctx\s*,\s*)?fmt\.Sprintf\(|\b(?:log|logger|LOG|LOGGER)\.(?:trace|debug|info|warn|error)\(\s*(?:"[^"]*"\s*\+|String\.format\()|Log(?:Trace|Debug|Information|Warning|Error|Critical)\(\s*(?:\w+\s*,\s*)?(?:\$"|"[^"]*"\s*\+)' "${GO[@]}" "${JV[@]}" "${CS[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
g '3b stdout or console in server code'
rg -n --pcre2 '^\s*(?:console\.(?:log|info|debug|warn|error)\(|print\(|puts\s|var_dump\(|print_r\(|System\.(?:out|err)\.print|Console\.Write|log\.Print|fmt\.Print)' "${J[@]}" "${PY[@]}" "${GO[@]}" "${JV[@]}" "${CS[@]}" "${RB[@]}" "${PHP[@]}" "${X[@]}" -g '!**/{scripts,bin,tools,cli}/**' "${ROOTS[@]}"
g '3b2 deploy files that run a script: read those scripts as production code'
rg -n --pcre2 '\b(?:scripts|bin|tools|cli)/[\w./-]+\.(?:[cm]?[jt]s|py|sh|rb)\b' -g '*.{yml,yaml}' -g '**/Dockerfile*' -g '**/Procfile' -g '**/*cron*' -g '!**/node_modules/**' -g '!**/.github/**' "${ROOTS[@]}" | "${NC[@]}"
g '3c Nest bootstrap with no logger hand-off'
rg -l --pcre2 'NestFactory\.create\w*\s*[<(]' "${J[@]}" "${X[@]}" "${ROOTS[@]}" | xargs -r rg --files-without-match --pcre2 'useLogger\(|bufferLogs|\blogger\s*:'
g '3d pretty printing: is it reachable in the production image'
rg -n --pcre2 'target\s*:\s*["\x27]pino-pretty["\x27]|prettyPrint\s*:\s*true' "${J[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
# 4a request-log config with no level map; 4b exception filters that log at error (read the 4xx branch); 4c log-and-rethrow;
# 4d debug in a config production may load (dev/local/test/staging/override files excluded: precedents § 30).
g '4a request logger with no customLogLevel: every request line is info'
rg -l --pcre2 '\bpinoHttp\s*[:(]|LoggerModule\.forRoot|(?:from\s+|require\(\s*)["\x27]pino-http["\x27]' "${J[@]}" "${X[@]}" "${ROOTS[@]}" | xargs -r rg --files-without-match --pcre2 'customLogLevel'
g '4b exception filter that logs at error: read its 4xx branch'
rg -l --pcre2 '@Catch\(|implements\s+ExceptionFilter|setErrorHandler\(' "${J[@]}" "${X[@]}" "${ROOTS[@]}" | xargs -r rg -n -H --pcre2 "$LG\.error\("
g '4c logs and rethrows the same error'
rg -n -U --pcre2 "\}\s*catch\s*\(\s*(\w+)\b[^)]*\)\s*\{[^{}]*?$LG\.(?:error|exception)\([^{}]*?\bthrow\s+\1\b" "${J[@]}" "${JV[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
g '4d debug level in a file production may load'
rg -n --pcre2 '^\s*(?:"?(?:root|level|LOG_LEVEL|log_level|logLevel|"Default")"?\s*[:=]\s*["\x27]?(?:DEBUG|debug|TRACE|trace|Debug|Trace|verbose)\b)' -g '*.{yml,yaml,json,properties,toml,env,ini,conf}' -g '.env*' -g '!**/*[-_.]{dev,development,local,test,staging,stage,qa}.*' -g '!**/.env.{development,local,test,staging}' -g '!**/docker-compose.override.*' -g '!**/{package,tsconfig}*.json' "${X[@]}" "${ROOTS[@]}"
# 5a a payload serialized into a log call; 5b a log call in a loop body indented under it (constant arrays skipped); 5c no probe ignore.
g '5a a whole payload serialized into a log call'
rg -n --pcre2 "$LG\.\w+\([^\n]*\b(?:JSON\.stringify|json\.dumps|util\.inspect)\(" "${J[@]}" "${PY[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
g '5b a log call in a loop body'
rg -n -U --pcre2 "^([ \t]*)(?:(?:for|while)\b(?![^\n]*\bof\s*\[)[^\n]*[{:]|[^\n]*\.forEach\([^\n]*\{)[ \t]*\n(?:\1[ \t]+[^\n]*\n){0,3}?\1[ \t]+$LG\.(?:info|debug|log|trace)\(" "${J[@]}" "${PY[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
g '5c request logger with no autoLogging.ignore: probes logged at full rate'
rg -l --pcre2 '\bpinoHttp\s*[:(]|LoggerModule\.forRoot|(?:from\s+|require\(\s*)["\x27]pino-http["\x27]' "${J[@]}" "${X[@]}" "${ROOTS[@]}" | xargs -r rg --files-without-match --pcre2 'autoLogging'
# 6a repo level: any request-id mechanism at all; 6b request loggers and Fastify instances with no genReqId (a per-process counter).
g '6a files with any request id mechanism (none listed: no correlation at all)'
rg -l --pcre2 'genReqId|requestIdHeader|x-request-id|nestjs-cls|AsyncLocalStorage|asgi-correlation-id|django-guid|correlation_id|log_tags|MDC\.put|RequestIdMiddleware|chi/middleware' "${X[@]}" "${ROOTS[@]}"
g '6b request logger or Fastify with no genReqId: ids are a per-process counter'
rg -l --pcre2 '\bpinoHttp\s*[:(]|LoggerModule\.forRoot|new\s+FastifyAdapter\(|\bFastify\(\s*\{|\bfastify\(\s*\{' "${J[@]}" "${X[@]}" "${ROOTS[@]}" | xargs -r rg --files-without-match --pcre2 'genReqId'
# 7a jobs, consumers and cron with no context binding in the file; 7b Go slog without ctx; 7c MDC put never cleared; 7d structlog without contextvars.
g '7a job, consumer or cron file with no context binding (read 0b for a mixin first)'
rg -l --pcre2 '@Processor\(|@Process\(|\bWorkerHost\b|new\s+Worker\(|@Cron\(|@Interval\(|@shared_task|@\w+\.task\b|@KafkaListener|@RabbitListener|@SqsListener|@Scheduled\(|@EventPattern\(|@MessagePattern\(' "${X[@]}" "${ROOTS[@]}" | xargs -r rg --files-without-match --pcre2 'ClsService|nestjs-cls|AsyncLocalStorage|bind_contextvars|MDC\.|\b(?:trace_?[iI]d|request_?[iI]d|correlation_?[iI]d)\b|PinoLogger'
g '7b slog call without ctx (Go)'
rg -n --pcre2 '\bslog\.(?:Debug|Info|Warn|Error)\(' "${GO[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
g '7c MDC.put never cleared (JVM)'
rg -l --pcre2 'MDC\.put\(' "${JV[@]}" "${X[@]}" "${ROOTS[@]}" | xargs -r rg --files-without-match --pcre2 'MDC\.(?:remove|clear)\(|MDC\.putCloseable\('
g '7d structlog without merge_contextvars'
rg -l --pcre2 'structlog\.configure\(' "${PY[@]}" "${X[@]}" "${ROOTS[@]}" | xargs -r rg --files-without-match --pcre2 'merge_contextvars'
# 8a tracing SDK files, then log-bridge files (compare the two lists); 8b camelCase trace fields (read the shipper's field names).
g '8a files that set up a tracing SDK (compare with 8a2)'
rg -l --pcre2 '@opentelemetry/sdk-node|NodeSDK\b|opentelemetry\.sdk|go\.opentelemetry\.io/otel/sdk|opentelemetry-javaagent' "${X[@]}" "${ROOTS[@]}"
g '8a2 files that wire a log bridge'
rg -l --pcre2 'instrumentation-pino|instrumentation-winston|auto-instrumentations-node|getNodeAutoInstrumentations|OTEL_PYTHON_LOG_CORRELATION|LoggingInstrumentor|otelslog|otelzap|-javaagent:' "${X[@]}" "${ROOTS[@]}"
g '8b camelCase trace fields: does the log store join on the same name'
rg -n --pcre2 '\b(?:traceId|spanId|traceID|spanID)\s*:' "${J[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
}
scan > "$O/hits" 2> "$O/err"
awk -v cap="${CAP:-40}" -v full="$O/hits" '
  function done() { if (h != "" && !n) none = none "\n  " h; if (n > cap) print "   ... " n - cap " more in " full }
  /^## / { done(); h = substr($0, 4); n = 0; next }
  h != "" { if (++n == 1) print "## " h; if (n <= cap) print }
  END { done(); print "searched, no hit:" (none == "" ? " none" : none) }' "$O/hits"
awk '/^## / { h = substr($0, 4); next } NF { if (!(h in s)) print "NOT-RUN: " h ": " $0; s[h] = 1; bad = 1 } END { exit bad }' "$O/err"
