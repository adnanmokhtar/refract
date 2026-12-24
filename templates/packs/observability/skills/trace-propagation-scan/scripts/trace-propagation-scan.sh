#!/usr/bin/env bash
# trace-propagation-scan.sh: traces that break, never start or drop their errors (candidates by class)
# Usage: bash trace-propagation-scan.sh [root]; default root "."
# Prints hits under one heading per class, then the classes with no hit. A hit is a candidate, not a finding.
# CAP=<n> lines printed per heading (default 40). Exit: 0 ran, 1 a search failed (named), 3 nothing ran.
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "${1:-.}" 2>/dev/null || { echo "NOT-RUN: no such root: $1"; exit 3; }
command -v rg >/dev/null 2>&1 || { echo 'NOT-RUN: ripgrep (rg) is absent. Nothing was searched; search by hand.'; exit 3; }
rg --pcre2-version >/dev/null 2>&1 || { echo 'NOT-RUN: this ripgrep has no PCRE2. Nothing was searched; search by hand.'; exit 3; }
O="$(mktemp -d "${TMPDIR:-/tmp}/trace-propagation-scan.XXXXXX")"
g() { echo "## $1"; echo "## $1" >&2; }
scan() {
X=(-g '!**/node_modules/**' -g '!**/{dist,build,out,target,bin,obj,vendor,.venv,venv,__pycache__,coverage,.next,.nuxt,.output,generated,__generated__}/**'
   -g '!**/{test,tests,__tests__,spec,specs,e2e,fixtures,__fixtures__,mocks,__mocks__,testdata,playwright,cypress}/**'
   -g '!**/*.{spec,test,e2e,stories,story}.*' -g '!**/*_test.go' -g '!**/test_*.py' -g '!**/conftest.py'
   -g '!**/{migrations,migration,seeders,seeds,db/migrate,alembic/versions}/**' -g '!**/{locales,locale,i18n,translations,messages,lang}/**'
   -g '!**/{docs,ai,.claude}/**' -g '!*.{md,mdx,snap,lock}' -g '!**/*.min.*')
J=(-g '*.{ts,tsx,js,jsx,mjs,cjs}'); PY=(-g '*.py'); GO=(-g '*.go'); JV=(-g '*.{java,kt,kts}'); CS=(-g '*.cs')
CODE=(-g '*.{ts,tsx,js,jsx,mjs,cjs,py,go,java,kt,kts,cs,rb,php}')
RUN=(-g '**/Dockerfile*' -g '**/*.dockerfile' -g '**/Procfile*' -g '**/package.json' -g '**/*.{yml,yaml,env,toml,ini,cfg,conf,sh,properties}' -g '**/.env*' -g '**/gunicorn*.py'
     -g '!**/node_modules/**' -g '!**/.github/**' -g '!**/{test,tests,__tests__,e2e,fixtures,__fixtures__,testdata}/**' -g '!**/{pnpm-lock,package-lock}.*')
DOCS=(-g '*.{md,mdx,adoc,rst,txt}' -g '!**/node_modules/**' -g '!**/{CHANGELOG,changelog}*' -g '!**/.claude/skills/**' -g '!**/.claude/agents/**')
NC=(rg -v --pcre2 '^[^:]+:\d+:\s*(?://|/\*|\*(?:\s|/|$)|#)')
# 0a GATE: tracer dependencies and versions (OTel, Datadog, New Relic, Elastic, Micrometer Tracing; Sentry and bullmq-otel listed for 0b/§2)
g '0a GATE tracer dependencies and versions (Node)'
rg -n --no-heading --pcre2 '"(?:@opentelemetry/[\w-]+|dd-trace|newrelic|elastic-apm-node|@sentry/[\w-]+|bullmq-otel|@fastify/otel)"\s*:\s*"[^"]+"' -g '**/package.json' -g '!**/node_modules/**' .
g '0a the same (Python)'
rg -n --no-heading -i --pcre2 '^\s*["\x27]?(?:opentelemetry-[\w-]+|ddtrace|newrelic|sentry-sdk|elastic-apm)\b' -g '**/{requirements*.txt,pyproject.toml,Pipfile,setup.cfg}' -g '!**/node_modules/**' .
g '0a the same (Go)'
rg -n --no-heading --pcre2 '^\s*(?:require\s+)?(?:go\.opentelemetry\.io/(?:otel|contrib)\S*|(?:github\.com|gopkg\.in)/DataDog/dd-trace-go\S*|github\.com/newrelic/go-agent\S*)\s+v\d' -g '**/go.mod' .
g '0a the same (JVM, .NET, Ruby, PHP)'
rg -n --no-heading --pcre2 '<artifactId>(?:opentelemetry-[\w-]+|micrometer-tracing[\w-]*|dd-trace-api)</artifactId>|["\x27](?:io\.opentelemetry[\w.:-]*|io\.micrometer:micrometer-tracing[\w:.-]*)|PackageReference\s+Include="(?:OpenTelemetry[\w.]*|Datadog\.Trace[\w.]*)"|\bgem\s+["\x27](?:opentelemetry-[\w-]+|ddtrace|datadog)["\x27]|"open-telemetry/[\w-]+"\s*:' -g '**/{pom.xml,*.gradle,*.gradle.kts,*.csproj,Directory.Packages.props,Gemfile,composer.json}' -g '!**/node_modules/**' .
# 0b GATE: zero-code wiring and tracing switches in run config (agent, wrappers, preloads, exporter endpoints, tracker tracing keys)
g '0b GATE agent, wrapper, preload or exporter in run config'
rg -n --no-heading --pcre2 '\bJAVA_TOOL_OPTIONS\b|-javaagent:|\bopentelemetry-instrument\b|\bddtrace-run\b|\bNODE_OPTIONS\b|--(?:require|import|experimental-loader)\b|\bOTEL_(?:EXPORTER_OTLP\w*|TRACES_EXPORTER|SDK_DISABLED)\b|\bDD_TRACE_ENABLED\b' "${RUN[@]}" . | "${NC[@]}"
g '0b GATE error tracker with tracing switched on (rate 1.0 in production is class 9)'
rg -n --no-heading --pcre2 '\b(?:tracesSampleRate|tracesSampler|traces_sample_rate|traces_sampler|enableTracing|enable_tracing)\b' "${CODE[@]}" "${X[@]}" . | "${NC[@]}"
# 0c process types and their start commands (§5): Dockerfile, Procfile, package.json scripts, compose / k8s command, gunicorn
g '0c process types and their start commands'
rg -n --no-heading --pcre2 '^\s*(?:CMD|ENTRYPOINT)\b|^\s*"(?:start|start:prod|serve|worker|start:worker)"\s*:|^(?:web|worker|clock|release)\s*:\s*\S|^\s*-?\s*(?:command|entrypoint|args)\s*:|\bpreload_app\b|--preload\b|\bdef\s+post_fork\b' "${RUN[@]}" . | "${NC[@]}"
# 1a Go: a fresh root context outside main and tests (R8a)
g '1a a fresh context.Background() or TODO() on request work (Go)'
rg -n --no-heading --pcre2 '\bcontext\.(?:Background|TODO)\(\)' "${GO[@]}" -g '!**/main.go' "${X[@]}" . | "${NC[@]}"
# 1b Python: thread / executor hops in files that never copy the context (R8c); 1c Java/Kotlin executors and GlobalScope with no wrapping (R8d)
g '1b thread or executor hop, file never copies the context (Python)'
rg -l0 --pcre2 '\b(?:ThreadPoolExecutor|ProcessPoolExecutor|threading\.Thread)\(|\.run_in_executor\(' "${PY[@]}" "${X[@]}" . | xargs -0 -r rg --files-without-match --pcre2 'copy_context\(|ThreadingInstrumentor'
g '1c executor, thread or GlobalScope with no context wrapping (JVM; safe under the Java agent)'
rg -l0 --pcre2 '\bExecutors\.new\w+\(|\bnew\s+Thread\(|\bGlobalScope\.(?:launch|async)\b' "${JV[@]}" "${X[@]}" . | xargs -0 -r rg --files-without-match --pcre2 'Context\.(?:taskWrapping|current\(\)\.wrap)\(|asContextElement\('
# 1d .NET flow suppressed; 1e Node: a module-scope timer draining work that request code queued (spans become roots)
g '1d context flow suppressed (.NET)'
rg -n --no-heading --pcre2 '\bThreadPool\.UnsafeQueueUserWorkItem\(|\bExecutionContext\.SuppressFlow\(' "${CS[@]}" "${X[@]}" . | "${NC[@]}"
g '1e module-scope timer or listener that may drain request work (Node)'
rg -n --no-heading --pcre2 '^(?:setInterval|setImmediate|queueMicrotask)\(|^(?!process\.)\w+\.on\(\s*["\x27]\w+["\x27]' "${J[@]}" "${X[@]}" . | "${NC[@]}"
# 2a producers and 2b consumers per client; 2c manual inject / extract and client instrumentation present
g '2a queue producers (BullMQ): is telemetry set on the Queue'
rg -l0 --pcre2 'from\s+["\x27](?:bullmq|bull|@nestjs/bullmq|@nestjs/bull)["\x27]|require\(\s*["\x27](?:bullmq|bull)["\x27]' "${J[@]}" "${X[@]}" . | xargs -0 -r rg -H -n --no-heading --pcre2 '\.add(?:Bulk)?\(\s*["\x27`\[]'
g '2a queue producers (every client)'
rg -n --no-heading --pcre2 '\b\w*(?:[Qq]ueue|[Ff]low[Pp]roducer)\w*\.add(?:Bulk)?\(|\bproducer\.send(?:Batch)?\(|\.(?:publish|sendToQueue)\(|\bnew\s+SendMessage(?:Batch)?Command\(|\b\w*(?:sqs|SQS|queue|Queue)\w*\.send_message\(|\.(?:delay|apply_async)\(|\.perform_async\(|\bkafkaTemplate\.send\(|\brabbitTemplate\.convertAndSend\(|\.WriteMessages\(|\.PublishWithContext\(' "${CODE[@]}" "${X[@]}" . | "${NC[@]}"
g '2b queue consumers: is telemetry or extract present'
rg -n --no-heading --pcre2 '\bnew\s+Worker\(|@Processor\(|\bconsumer\.run\(|\.consume\(|\bnew\s+ReceiveMessageCommand\(|@(?:\w+\.)?(?:task|shared_task)\b|@(?:Kafka|Rabbit|Sqs|Jms)Listener\b|\.ConsumeClaim\(|\.FetchMessage\(|\.ReadMessage\(' "${CODE[@]}" "${X[@]}" . | "${NC[@]}"
g '2c inject, extract and client instrumentation that is present'
rg -n --no-heading --pcre2 '\bpropagation\.(?:inject|extract)\(|\bpropagate\.(?:inject|extract)\(|GetTextMapPropagator\(\)\.(?:Inject|Extract)\(|\btelemetry\s*[,:}]|\bBullMQOtel\b|\b(?:Celery|Kafka|Pika|AioPika|Botocore|Boto3SQS|Requests|HTTPX\w*|AioHttpClient|Threading)Instrumentor\b|@opentelemetry/instrumentation-(?:kafkajs|amqplib|aws-sdk|undici|http|pg|mysql2|ioredis|redis)' "${CODE[@]}" "${X[@]}" . | "${NC[@]}"
# 3a Go outbound with no otelhttp transport; 3b Python client libraries (compare with the 0a instrumentors); 3c JS hand-picked instrumentation lists; 3d header allow-lists on manual propagation
g '3a outbound http with no otelhttp transport (Go)'
rg -l0 --pcre2 '\bhttp\.(?:Get|Post|PostForm|Head)\(|\bhttp\.DefaultClient\b|&http\.Client\{' "${GO[@]}" "${X[@]}" . | xargs -0 -r rg -H -n --no-heading --pcre2 '\bhttp\.(?:Get|Post|PostForm|Head)\(|\bhttp\.DefaultClient\b|&http\.Client\{(?![^}\n]*otelhttp)' | rg -v --pcre2 'otelhttp\.NewTransport'
g '3b client libraries in use: compare with the instrumentors in 0a (Python)'
rg -n --no-heading -i --pcre2 '^\s*["\x27]?(?:requests|httpx|aiohttp|urllib3|grpcio|psycopg2?(?:-binary)?|psycopg|asyncpg|pymongo|redis|sqlalchemy|celery|kafka-python|confluent-kafka|pika|aio-pika|boto3)\b' -g '**/{requirements*.txt,pyproject.toml,Pipfile}' -g '!**/node_modules/**' .
g '3c hand-picked instrumentation list: which client in use is missing (Node)'
rg -n --no-heading --pcre2 '\binstrumentations\s*:\s*\[(?!\s*getNodeAutoInstrumentations)|\benabled\s*:\s*false\b' "${J[@]}" "${X[@]}" . | "${NC[@]}"
g '3d header allow-list near a manual inject: does it drop traceparent'
rg -l0 --pcre2 '\bpropagation\.inject\(|\bpropagate\.inject\(|GetTextMapPropagator\(\)\.Inject\(' "${CODE[@]}" "${X[@]}" . | xargs -0 -r rg -H -n --no-heading --pcre2 '\b(?:pick|omit)\w*\(|\b[A-Z_]*(?:ALLOW|FORWARD|WHITELIST|PASS)[A-Z_]*HEADERS?\b|\bnew\s+Headers\(\s*\)'
# 4a manual span starts (read: ended on every exit, error recorded in the catch); 4b Go start with no deferred End (R8b); 4c catch blocks with no recordException / setStatus in span files
g '4a manual span starts: ended on every exit, error recorded'
rg -n --no-heading --pcre2 '\.startSpan\(|\btracer\.start_span\(|\bspanBuilder\([^\n]*\)\s*\.startSpan\(\)|\.startSpan\(\)|^\s*(?!using\b)[\w<>?]+\s+\w+\s*=\s*\w+\.StartActivity\(' "${CODE[@]}" "${X[@]}" . | "${NC[@]}"
g '4b tracer.Start with no deferred End on the next line (Go)'
rg -n --no-heading -U --pcre2 '\b(\w+)\s*:?=\s*[\w.]+\.Start\([^\n]*\n(?!\s*defer\s+\1\.End\(\))' "${GO[@]}" "${X[@]}" . | rg --pcre2 '\.Start\('
g '4c catch with no recordException or setStatus in a file that starts spans'
rg -l0 --pcre2 '\.start(?:Active)?Span\(|\bstart_span\(|\.startSpan\(\)' "${CODE[@]}" "${X[@]}" . | xargs -0 -r rg -H -n --no-heading -U --pcre2 '\b(?:catch\s*(?:\([^)\n]*\))?\s*\{|except\b[^\n]*:\s*\n)(?:(?!\b(?:recordException|record_exception|setStatus|set_status)\b)(?:[^{}]|\{[^{}]*\}))*?(?:\}|\n\s*\n)' | rg --pcre2 '\b(?:catch|except)\b'
# 5a JS SDK bootstrap files and every import of them (order vs @nestjs/core, fastify, express); ESM packages
g '5a SDK bootstrap files (Node)'
rg -n --no-heading --pcre2 '\bnew\s+NodeSDK\(|\bnew\s+NodeTracerProvider\(|\bregisterInstrumentations\(|\bsdk\.start\(\)|require\(\s*["\x27]dd-trace["\x27]\s*\)\.init\(|^import\s+["\x27]dd-trace/init["\x27]' "${J[@]}" "${X[@]}" . | "${NC[@]}"
g '5a import order: the bootstrap must come before the framework'
rg -l0 --pcre2 '^(?:import\s+|require\(\s*)["\x27](?:\.{1,2}/(?:[\w./-]*/)?(?:tracing|instrumentation|otel|telemetry)(?:\.[cm]?[jt]s)?|dd-trace(?:/init)?)["\x27]' "${J[@]}" "${X[@]}" . | xargs -0 -r rg -H -n --no-heading --pcre2 '^import\s+(?:[^\n]*\bfrom\s+)?["\x27](?:@nestjs/core|@nestjs/platform-\w+|fastify|express|koa|@hapi/hapi|\.{1,2}/(?:[\w./-]*/)?(?:tracing|instrumentation|otel|telemetry)(?:\.[cm]?[jt]s)?|dd-trace(?:/init)?)["\x27]|^require\(\s*["\x27](?:\.{1,2}/(?:[\w./-]*/)?(?:tracing|instrumentation|otel|telemetry)(?:\.[cm]?[jt]s)?|dd-trace(?:/init)?)["\x27]'
g '5a ESM package with a tracer: needs the loader hook as well as --import'
rg -l0 --pcre2 '"(?:@opentelemetry/(?:sdk-node|sdk-trace-node|auto-instrumentations-node)|dd-trace|newrelic|elastic-apm-node)"\s*:' -g '**/package.json' -g '!**/node_modules/**' . | xargs -0 -r rg -H -n --no-heading --pcre2 '"type"\s*:\s*"module"'
# 5b Python: provider + batch processor at import time in a preloaded server (pair with 0c preload_app / post_fork)
g '5b provider built at import time: safe only without a pre-fork server (Python)'
rg -n --no-heading --pcre2 '^\w[^\n]*\bBatchSpanProcessor\(|^\w+\s*=\s*TracerProvider\(' "${PY[@]}" "${X[@]}" . | "${NC[@]}"
# 5c flush: SDK / provider / logger files with no shutdown, sync or flush; exit right after a log (precedents § 44 for CLIs)
g '5c SDK, provider or logger file with no shutdown or flush'
rg -l0 --pcre2 '\bnew\s+NodeSDK\(|\bNodeTracerProvider\(|sdktrace\.NewTracerProvider\(|\bOpenTelemetrySdk\.builder\(|\bSdk\.CreateTracerProviderBuilder\(|\bzap\.New\w*\(|\bpino\.destination\(\s*\{[^}\n]*sync\s*:\s*false' "${CODE[@]}" "${X[@]}" . | xargs -0 -r rg --files-without-match --pcre2 '\.shutdown\(|\.Shutdown\(|\.forceFlush\(|\.ForceFlush\(|\.Sync\(\)|\.flushSync\(|\.close\(\)|\bDispose\(|\bAddOpenTelemetry\('
g '5c exit right after a log line (a CLI is fine)'
rg -n --no-heading -U --pcre2 '\b(?:logger|log|this\.logger|slog|zap\.L\(\))\.\w+\([^\n]*\n(?:[^\n]*\n)?\s*\K(?:process\.exit|os\.Exit|sys\.exit|System\.exit)\(' "${CODE[@]}" "${X[@]}" .
# 6a propagators (env and code) and 6b service identity, per service
g '6a propagators per service: do both ends of a call share one'
rg -n --no-heading --pcre2 '\bOTEL_PROPAGATORS\b|\btextMapPropagator\s*:|\bnew\s+(?:B3|Jaeger|W3CTraceContext|Composite)Propagator\(|\bset_global_textmap\(|\bSetTextMapPropagator\(' "${CODE[@]}" "${RUN[@]}" "${X[@]}" . | "${NC[@]}"
g '6b service names per service: none missing, none shared'
rg -n --no-heading --pcre2 '\bOTEL_SERVICE_NAME\b|\bOTEL_RESOURCE_ATTRIBUTES\b[^\n]*service\.name|\bserviceName\s*:|\bATTR_SERVICE_NAME\b|SERVICE_NAME\b\s*[\]:=,]|["\x27]service\.name["\x27]|\bDD_SERVICE\b|^\s*service_name\s*[:=]|\bspring\.application\.name\b|\bsemconv\.ServiceName(?:Key)?\b|\.AddService\(|-Dotel\.service\.name=' "${CODE[@]}" "${RUN[@]}" "${X[@]}" . | "${NC[@]}"
# 7 span names built from data (template literal, f-string, concatenation, Sprintf, interpolated C#)
g '7 span name built from data'
rg -n --no-heading --pcre2 '\.start(?:Active)?Span\(\s*(?:`[^`\n]*\$\{|["\x27][^"\x27\n]*["\x27]\s*\+)|\bstart_(?:as_current_)?span\(\s*(?:f["\x27]|["\x27][^"\x27\n]*["\x27]\s*(?:%|\.format\())|\.Start\(\s*[\w.()]+\s*,\s*(?:fmt\.Sprintf\(|"[^"\n]*"\s*\+)|\bspanBuilder\(\s*(?:"[^"\n]*"\s*\+|String\.format\()|\bStartActivity\(\s*\$"|\.(?:updateName|update_name|SetName)\(\s*(?:`[^`\n]*\$\{|f["\x27]|fmt\.Sprintf)' "${CODE[@]}" "${X[@]}" . | "${NC[@]}"
# 8a deprecated semconv names in code and in the dashboards / rules that read them; 8b the declared dual-emit window
g '8a deprecated semantic names in code'
rg -n --no-heading --pcre2 '["\x27](?:http\.(?:url|method|status_code|target|scheme|host|user_agent|flavor)|net\.(?:peer|host)\.(?:name|port)|db\.(?:statement|operation)|db\.system(?!\.name)|deployment\.environment(?!\.name))["\x27]|\b(?:SemanticAttributes|SemanticResourceAttributes)\.(?:HTTP_(?:URL|METHOD|STATUS_CODE|TARGET)|DB_STATEMENT|DEPLOYMENT_ENVIRONMENT)\b|\bSEM(?:RES)?ATTRS_(?:HTTP_(?:URL|METHOD|STATUS_CODE|TARGET)|DB_STATEMENT|DEPLOYMENT_ENVIRONMENT)\b' "${CODE[@]}" "${X[@]}" . | "${NC[@]}"
g '8a deprecated names read by dashboards and rules'
rg -n --no-heading --pcre2 '\b(?:http_method|http_status_code|http_url|http_target|http\.method|http\.status_code)\b' -g '**/*.{json,yml,yaml,jsonnet,libsonnet}' -g '!**/node_modules/**' -g '!**/package*.json' -g '!**/{test,tests,fixtures}/**' .
g '8b declared dual-emit window'
rg -n --no-heading --pcre2 '\bOTEL_SEMCONV_STABILITY_OPT_IN\b' "${CODE[@]}" "${RUN[@]}" "${X[@]}" .
# 9a ratio samplers (read: inside ParentBased?); 9b AlwaysOn / rate 1.0 (R9a); 9c Datadog sample rate knobs (dd-trace-py ≥ 3 ignores DD_TRACE_SAMPLE_RATE, precedents § 48)
g '9a ratio sampler: is it inside ParentBased'
rg -n --no-heading --pcre2 '\bTraceIdRatioBased(?:Sampler)?\(|\bTraceIDRatioBased\(|\btraceIdRatioBased\(|OTEL_TRACES_SAMPLER\b[\s"\x27]*[=:]\s*["\x27]?traceidratio\b|^\s*-?\s*value:\s*["\x27]?traceidratio\b' "${CODE[@]}" "${RUN[@]}" "${X[@]}" . | "${NC[@]}"
g '9b always-on sampler or rate 1.0: does production load this file'
rg -n --no-heading --pcre2 '\bAlwaysSample\(\)|\bAlwaysOnSampler\b|\bSampler\.alwaysOn\(\)|\bALWAYS_ON\b|\balways_on\b|\btracesSampleRate\s*:\s*1(?:\.0+)?\b|\btraces_sample_rate\s*=\s*1(?:\.0+)?\b|\bsampling\.probability\s*[:=]\s*1(?:\.0+)?\b' "${CODE[@]}" "${RUN[@]}" "${X[@]}" . | "${NC[@]}"
g '9c Datadog sample rate variables (dd-trace-py 3 ignores DD_TRACE_SAMPLE_RATE)'
rg -n --no-heading --pcre2 '\bDD_TRACE_SAMPLE_RATE\b|\bDD_TRACE_SAMPLING_RULES\b' "${CODE[@]}" "${RUN[@]}" "${X[@]}" .
# 10a the stated error-retention requirement (project docs, ADRs, SLO docs, rules); 10b head-ratio values and tail policies; 10c sampler env per service; 10d sampling before span-derived metrics
g '10a a written rule that every error is traced or kept'
rg -n --no-heading -i --pcre2 '\b100\s*%\s*(?:of\s+)?(?:error|failed)\w*|\b(?:all|every)\s+(?:error|failed)\w*\s+(?:\w+\s+){0,3}(?:trace[ds]?|sampled|kept|retained)\b|\balways[- ]sample[- ]errors?\b' "${DOCS[@]}" .
g '10b sampler settings, tail policies and span-derived metrics'
rg -n --no-heading --pcre2 '\bOTEL_TRACES_SAMPLER(?:_ARG)?\b|\btail_sampling\s*:|\bstatus_code\s*:|\bprobabilistic_sampler\s*:|\bsampling_percentage\s*:|\b(?:spanmetrics|servicegraph)\s*:' "${RUN[@]}" -g '!**/k8s/dev*/**' -g '!**/*{dev,local,test}*.*' .
g '10d pipelines that sample before spanmetrics or servicegraph'
rg -l0 --pcre2 '\b(?:probabilistic_sampler|tail_sampling)\s*:' -g '*.{yml,yaml}' -g '!**/node_modules/**' . | xargs -0 -r rg -H -n --no-heading --pcre2 '^\s*processors:\s*\[[^\]\n]*\b(?:probabilistic_sampler|tail_sampling)\b|^\s*exporters:\s*\[[^\]\n]*\b(?:spanmetrics|servicegraph)\b'
}
scan > "$O/hits" 2> "$O/err"
awk -v cap="${CAP:-40}" -v full="$O/hits" '
  function done() { if (h != "" && !n) none = none "\n  " h; if (n > cap) print "   ... " n - cap " more in " full }
  /^## / { done(); h = substr($0, 4); n = 0; next }
  h != "" { if (++n == 1) print "## " h; if (n <= cap) print }
  END { done(); print "searched, no hit:" (none == "" ? " none" : none) }' "$O/hits"
awk '/^## / { h = substr($0, 4); next } NF { if (!(h in s)) print "NOT-RUN: " h ": " $0; s[h] = 1; bad = 1 } END { exit bad }' "$O/err"
