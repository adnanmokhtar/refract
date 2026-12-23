#!/usr/bin/env bash
# data-exposure-scan: prints candidate lines per group. A hit is a candidate to read, never a finding.
# Usage: bash data-exposure-scan.sh [root]    (default: the current directory)
# The last line lists the groups that ran and found nothing. NOT-RUN = that lane was not searched.
cd "${1:-.}" || exit 2
command -v rg >/dev/null 2>&1 || { echo "NOT-RUN: every group. ripgrep (rg) is not installed; search by hand from the skill page."; exit 3; }
echo x | command rg -q --pcre2 x 2>/dev/null || { echo "NOT-RUN: every group. This rg has no PCRE2 support; search by hand from the skill page."; exit 3; }
_g=setup
h() { _g="$1"; printf '\n== %s  %s\n' "$1" "$2"; }
rg() { command rg "$@"; local r=$?; [ "$r" -le 1 ] || echo "NOT-RUN: $_g (rg exit $r; its error is above, hits shown are partial)" >&3; return "$r"; }

{ exec 3>&1
# Shared scope. --hidden because .env.production / .well-known are dotfiles rg skips by default.
# Every command passes an explicit `.`: with no path and a non-tty stdin (an agent's shell) rg
# reads stdin and hangs. Tests, mocks, snapshots, lockfiles, tooling scripts and Refract's own trees
# (ai/, .claude/) are not runtime sinks: on a real monorepo they were half of every grep.
X=(--hidden -g '!.git' -g '!**/node_modules/**' -g '!**/vendor/**' -g '!**/dist/**' -g '!**/build/**' -g '!**/.next/**' -g '!**/target/**' -g '!**/*.min.js' -g '!**/*.map' -g '!*.md'
   -g '!**/*.{lock,snap}' -g '!**/*-lock.{json,yaml}' -g '!**/{test,tests,__tests__,__mocks__,__snapshots__,e2e,scripts}/**' -g '!**/*.{spec,test,mock}.*' -g '!**/*.e2e-spec.*' -g '!ai/**' -g '!.claude/**')

# 1a. The universe: every error handler / exception filter / rescue. Read each one (§1).
h 1a 'every error handler, filter and rescue: read each one'
rg -n --pcre2 '\(\s*(err|error|e|ex|exception)\s*,\s*req\s*,\s*res\s*,\s*next\s*\)|@Catch\(|implements\s+ExceptionFilter|setErrorHandler|exception_handler|errorhandler\(|handler500|EXCEPTION_HANDLER|@(Rest)?ControllerAdvice|@ExceptionHandler|rescue_from|exceptions_app|withExceptions|set_exception_handler|HTTPErrorHandler|ErrorHandler\s*:' "${X[@]}" .
# 1b. Exception internals anywhere but a log call: the finding set. Log lines are filtered out, so a
#     multi-line body (`stack: err.stack,` on its own line) still surfaces — and so does the continuation
#     line of a multi-line `logger.warn(` call: read one line up before counting it.
h 1b 'exception internals outside a log call'
rg -n --pcre2 '\b(err|error|e|ex|exc|exception)\.(stack|message|sqlMessage|sql|original|parent|getMessage\(\)|getStackTrace\(\)|Error\(\)|backtrace|full_message)|->(getMessage|getTraceAsString)\(\)|traceback\.format_exc\(\)|(str|repr)\((e|err|exc|ex|error)\)|printStackTrace\(' "${X[@]}" . \
  | rg -v --pcre2 '\b(log|logger|console|logging|slog|Log|Sentry)\s*(\.|::)\s*\w+\s*\(|process\.std(out|err)\.write\('
# 1c. A catch-all that copies raw error text into a FIELD — a result row, a persisted `lastError`, a note —
#     before the global filter ever sees the error. Follow each value to where it is served. Also the plain copy with
#     no `instanceof` (`errorMessage: error.message.slice(0, 800)`) and a helper in between (`error: errorText(e)`).
h 1c 'raw error text copied into a field that is served later'
rg -n --pcre2 '\b\w*([Ee]rror|[Rr]eason|[Mm]essage|[Dd]etail|[Nn]ote|[Ff]ailure)\w*["\x27]?\s*[:=]\s*[^;\n]*?\binstanceof\s+\w*(Error|Exception)\s*\?\s*\w+\.message\b|["\x27]?\b\w*(error|detail|message|reason|note)["\x27]?\s*[:=]\s*(str\(\s*(e|exc|err|ex)\s*\)|(e|err|ex)\.(Error\(\)|getMessage\(\)))|\b\w*([Ee]rror|[Rr]eason|[Mm]essage|[Dd]etail|[Nn]ote|[Ff]ailure)\w*["\x27]?\s*:\s*(\w+\()?\s*(e|err|error|ex|cause)\.message\b|\b\w*([Ee]rror|[Rr]eason|[Mm]essage|[Dd]etail|[Nn]ote|[Ff]ailure)\w*["\x27]?\s*:\s*\w*(Text|Reason|Message)(Of)?\(\s*(e|err|error|ex|cause)\s*\)' "${X[@]}" .

# 2a. Debug / verbose-error switches, including a default-on fallback (§2).
h 2a 'debug and verbose-error switches'
rg -n --pcre2 '^\s*DEBUG\s*=\s*True|DEBUG\s*=.*(environ\.get|getenv|env|config)\(.*,\s*["\x27]?(True|true|1)["\x27]?\)|DEBUG_PROPAGATE_EXCEPTIONS\s*=\s*True|\.run\([^)]*debug\s*=\s*True|FLASK_DEBUG\s*=\s*1|(FastAPI|Starlette)\([^)]*debug\s*=\s*True|include-(stacktrace|message|exception|binding-errors)\s*[:=]\s*["\x27]?(always|on[-_]param|true)|consider_all_requests_local\s*=\s*true|APP_DEBUG\s*=\s*true|env\(\s*["\x27]APP_DEBUG["\x27]\s*,\s*true\)|display_errors\s*=\s*(On|1)|\.Debug\s*=\s*true|h2\.console\.enabled\s*[:=]\s*true' "${X[@]}" .
# 2b. What the deploy actually sets: an Express app with NODE_ENV unset prints stacks.
h 2b 'what the deploy sets'
rg -n 'NODE_ENV|RAILS_ENV|APP_ENV|APP_DEBUG|DJANGO_SETTINGS_MODULE|SPRING_PROFILES_ACTIVE|GIN_MODE' -g 'Dockerfile*' -g '*compose*.y*ml' -g 'Procfile' -g 'package.json' -g '*.toml' -g '**/k8s/**' -g '**/helm/**' -g '**/deploy/**' "${X[@]}" .

# 3. Debug, admin, metrics and docs surfaces (§3). GraphQL has its own grep, 11.
#    Anchored: bare `[Ss]wagger` matched every `@nestjs/swagger` decorator, `[Hh]orizon` the word "horizontal",
#    `/metrics` every `observability/metrics.ts` path. App-written debug routes and env dumps count too.
h 3 'debug, admin, metrics and docs surfaces'
rg -n --pcre2 'management\.endpoints|exposure\.include|^\s*include:\s*["\x27]?\*|show-(details|values)\s*[:=]\s*always|/actuator|jolokia|net/http/pprof|"expvar"|/debug/(pprof|vars)|__debug__|debug_toolbar|/_profiler|laravel/telescope|Telescope::|laravel/horizon|Horizon::|debugbar|web-console|better_errors|Sidekiq::Web|bull-board|express-status-monitor|SwaggerModule\.setup|swagger-ui|swaggerUi|setup_swagger|SpectacularSwaggerView|springdoc|api-docs|redoc|docs_url|openapi_url|FastAPI\(|phpinfo|prom-client|promhttp|(?<![\w.-])/metrics(?![\w.-])|admin\.site\.urls|rails_admin|ActiveAdmin|\.well-known|@(Controller|Get|All|Post)\(\s*["\x27][^"\x27]*\b(debug|_?internal|diag\w*|env)\b|\b(env|environment|config)\s*:\s*process\.env\s*[,}\n]|(json|send)\(\s*process\.env\s*\)|(jsonify|JsonResponse)\([^\n]*os\.environ' "${X[@]}" .

# 4a. Entity / row / whole model handed to the serializer (§4).
h 4a 'a whole row or model sent back'
rg -n --pcre2 'res\.(json|send)\(\s*(req\.user|user|users|account|customer|member|profile|row|rows|result|record|entity|doc|docs)\s*\)|render\s+json:\s*@?\w+\s*$|fields\s*=\s*["\x27]__all__["\x27]|model_to_dict\(|->toArray\(\)|response\(\)->json\(\s*\$\w+\s*\)|SELECT\s+\*|\.select\(\s*["\x27]\*["\x27]\s*\)|findAll\(\s*\)' "${X[@]}" .
# 4b. Fields that must never serialize, where the model declares them (`*entit*` catches `*.orm-entity.ts`)...
h 4b 'fields that must never leave'
rg -n -i --pcre2 '\b\w*(password_?hash|hashed_?password|passwd|reset_?(token|code)|verification_?token|otp_?secret|totp_?secret|mfa_?secret|api_?key|api_?token|refresh_?token|recovery_?codes?|national_?id|ssn|_?encrypted|token_?hash|key_?hash|secret_?hash)\b' -g '*.prisma' -g '*.sql' -g '**/models/**' -g '**/model/**' -g '**/entities/**' -g '**/entity/**' -g '*entit*.*' -g '*model*.*' -g '**/schemas/**' -g '**/domain/**' "${X[@]}" .
# 4c. ...and the exclusion primitives. A 4b field whose model has no 4c line is a candidate.
h 4c 'exclusion primitives (a 4b model with no 4c line is a candidate)'
rg -n --pcre2 '@Exclude\(|ClassSerializerInterceptor|select:\s*false|omit:|json:"-"|@JsonIgnore|WRITE_ONLY|write_only|exclude\s*=|response_model|\$hidden|\$visible|JsonResource|as_json|ActiveModel::Serializer|jbuilder|\bhidden\s*:\s*true|\blazy\s*:\s*true|\bserializer\s*:' "${X[@]}" .
# 4d. Every read of a model 4b flagged. Each must reach the response through a projection.
M='user|account|customer|member'   # replace with the model names 4b found
h 4d 'reads of the models named in MODELS'
rg -n -i --pcre2 "\b(prisma\.($M)\.find\w*|($M)(Repository|Repo|Model)?\.(find\w*|where|all|first)\(|($M)\.objects\.|($M)::(find|where|all|first)|getRepository\(\s*($M)\w*\s*\)|\bem\.(find\w*|count|getReference)\(\s*($M)\w*\s*,)" "${X[@]}" .
# 4e. Projection-first code (no serializer; reads select `fields: [...]` and map rows to views), where 4c is empty by
#     design: controllers typed to return anything, and the files with an identity projection (`toItem: (r) => r`)
#     whose `fields:` list selects a 4b field. Read whether that row reaches a response before a map drops the field.
h 4e 'controllers typed to return anything'
rg -n --pcre2 'Promise<\s*(unknown|any|object|Record<string,\s*(unknown|any)>)\s*>' -g '*controller*' "${X[@]}" .
h 4e-map 'identity projections that select a secret field'
rg -l --pcre2 '\b(toItem|map|project\w*|toView|view)\s*:\s*\(?(\w+)\)?(:\s*\w+)?\s*=>\s*\2\s*[,})]' "${X[@]}" . | xargs -r rg -n -i -U --pcre2 '\b(fields|attributes)\s*:\s*\[[^\]]*?\b\w*(password_?hash|hashed_?password|passwd|reset_?(token|code)|verification_?token|otp_?secret|totp_?secret|mfa_?secret|api_?key|api_?token|refresh_?token|recovery_?codes?|national_?id|ssn|_?encrypted|token_?hash|key_?hash|secret_?hash)\b'

# 5a. Auth messages that distinguish "no such account" (§5).
h 5a 'messages that say whether an account exists'
rg -n -i --pcre2 '(user|account|email|member)\s+(not\s+found|does\s*n.?t\s+exist)|no\s+(such\s+)?(user|account)|(unknown|incorrect|wrong)\s+(user(name)?|email|password)|(email|username)\s+(is\s+)?already\s+(taken|registered|exists|in\s+use)|USER_NOT_FOUND|EMAIL_(TAKEN|EXISTS)|(INVALID|WRONG)_PASSWORD|account\s+(is\s+)?(locked|disabled|suspended)' "${X[@]}" .
# 5b. Password-verify sites, hexagonal ones included (`this.hasher.verify(`), and the decoy hash whose presence
#     or absence answers the timing half. Read the unknown-user branch for the skipped-hash gap.
h 5b 'password checks and decoy hashes'
rg -n --pcre2 'bcrypt\.compare|argon2\.verify|verify_password|check_password|password_verify|checkpw|CompareHashAndPassword|passwordEncoder\.matches|authenticate\(|\b\w*[Hh]asher\.verify\(|\.verify\(\s*[\w.]*[Hh]ash|\b(decoy|dummy|fake)_?\w*[Hh]ash|\b(DECOY|DUMMY)_\w*HASH' "${X[@]}" .
# 5c. 403 THROW sites, not the class name. Read only those that follow a find* (existence confirmed to a non-owner).
h 5c '403 thrown (read those that follow a find)'
rg -n --pcre2 'throw\s+new\s+\w*(Forbidden|PermissionDenied|AccessDenied)\w*\(|raise\s+\w*(PermissionDenied|Forbidden)\w*|abort\(\s*403|\bstatus\(\s*403\s*\)|HttpStatus\.FORBIDDEN|HTTP_403|:forbidden\b|http\.StatusForbidden|ResponseEntity\.status\(\s*403' -g '!**/{i18n,locales,guards}/**' -g '!**/*.messages.*' "${X[@]}" .
# 5d. The client-IP derivation every per-IP bound (throttles, daily budgets) is only as good as.
h 5d 'how the client IP is derived'
rg -n --pcre2 '\btrust_?[Pp]roxy\b|trust proxy|ProxyFix|TRUSTED_PROXIES|ForwardedHeaders\w*|set_real_ip_from|real_ip_header|use-forwarded-headers|TRUST_PROXY\w*' "${X[@]}" .

# 6a. Secret-shaped values on a log call (§6): Node, Django/Flask, Go, Spring, Rails, Laravel loggers.
#     No \b before the names: `accessToken=${…}` must match.
h 6a 'secret-shaped values in a log call'
rg -n -i --pcre2 '(console\.(log|info|warn|error|debug)|\blogger\.\w+|\blog\.\w+|logging\.\w+|Rails\.logger\.\w+|\bslog\.\w+|fmt\.Print\w*|\bprint\(|System\.out\.print\w*|error_log|Log::\w+|process\.std(out|err)\.write)\s*\(?[^\n]*(req\.(body|headers|cookies)|request\.(body|headers|data|json|form|POST|META|cookies)|params\.inspect|authorization|password|passwd|secret|token|api_?key|otp|cvv|card_?number|ssn|session_?id)' "${X[@]}" .
# 6b. Whole request objects folded into a log record or an error-tracker event.
h 6b 'whole request objects in a log or tracker event'
rg -n --pcre2 '\b(body|headers|payload|params|data|cookies)\s*:\s*(req|request|ctx\.request)\.(body|headers|cookies|query)\b|JSON\.stringify\(\s*(req|request)\.(body|headers)|httputil\.DumpRequest|setInclude(Payload|Headers)\(\s*true|log-request-details\s*[:=]\s*true|sendDefaultPii\s*:\s*true|send_default_pii\s*=\s*True' "${X[@]}" .
# 6c. Redaction present at all? A logger in 6a/6b with no 6c primitive is unredacted. Present is not complete: 6d.
h 6c 'redaction primitives (none = every 6b hit is a finding)'
rg -n --pcre2 'redact\s*:|redactPaths|filter_parameters|filter_attributes|sensitive_variables|sensitive_post_parameters|SafeExceptionReporterFilter|ReplaceAttr|LogValue\(\)|MaskingJsonGeneratorDecorator|RewritePolicy|pushProcessor|SensitiveParameter|beforeSend|before_send|maskAllInputs|maskAllText' "${X[@]}" .
# 6d. Every credential header NAME the app accepts (guards, webhook-verifier registries, API-key headers), deduped.
#     Diff it against the redact list 6c points at — and against any second redactor (a webhook ledger, an audit or
#     trace scrubber). Add 7b's query / path secrets. A name the log list lacks is a candidate.
h 6d 'credential header names the app accepts: compare with the redact list'
rg -o -N --no-filename --pcre2 '["\x27`](?i:x-[a-z0-9-]*(token|key|secret|signature|sig|auth|hmac)[a-z0-9-]*|([a-z0-9]+-)*authorization(-[a-z0-9]+)*|[a-z0-9]+(-[a-z0-9]+)*-(token|api-?key|secret|signature|hmac))["\x27`]' "${X[@]}" . | tr 'A-Z' 'a-z' | sort -u
#     The QUERY credential names an app declares in config objects (a webhook-verifier registry, a provider table:
#     `tokenParam: 'hub.verify_token'`, `callbackToken: { query: 't' }`, `{ from: 'query', key: 'token' }`) — 7b's
#     `req.query` / `@Query(` shapes never see them. Each value goes into the same diff against the redact list.
h 6d-query 'credential query names declared in config'
rg -o -N --no-filename --pcre2 "\b\w*(?i:token|secret|key|sig|signature|auth)\w*(Param|Query|QueryParam|Field)\s*:\s*['\"\x60][\w.-]+['\"\x60]|\b(query|queryParam|param|searchParam)\s*:\s*['\"\x60][\w.-]+['\"\x60]|\bfrom\s*:\s*['\"\x60]query['\"\x60]\s*,\s*(key|name|param)\s*:\s*['\"\x60][\w.-]+['\"\x60]" "${X[@]}" . | sort -u
# 6e. A payload serialized INTO a log call, multi-line, outbound vendor bodies included. A secret-only deny-list
#     (`redact(body, secretFields)`) over a body of names, phones and addresses is still a PII sink.
h 6e 'a payload serialised into the message'
rg -n -U --pcre2 '\b(console|logger|log|logging|Log)\s*\.\s*(log|info|debug|warn|error|verbose|trace)\s*\([^;]{0,240}?\b(JSON\.stringify|json\.dumps|inspect|util\.format|to_json|Marshal)\s*\(' "${X[@]}" .
# 6f. Traces are a log sink: span attributes, exception events and status messages (`recordException`) carry the same
#     error text and URLs. A URL scrub at span start does not reach events and status set later.
h 6f 'traces'
rg -n --pcre2 '\b(getNodeAutoInstrumentations|NodeSDK|registerInstrumentations|\w*SpanProcessor|\w*SpanExporter|recordException|TracerProvider|\w+Instrumentor|dd-trace|ddtrace)\b|opentelemetry-instrument|-javaagent:\S*opentelemetry' "${X[@]}" .
# 6g. The edge access log is a second sink for every URL and header secret (§6, §7): Caddy's JSON log writes
#     `request.uri` and `request.headers`, nginx's `$request` the full query. Then the collector that ships it, and retention.
h 6g 'edge access logs, shippers, retention'
rg -n --pcre2 '^\s*(access_log|log_format)\b|^\s*log\s*\{|^\s*format\s+(json|console|filter)\b|\b(accessLog|access-log|enable-access-log|log-format-upstream|CustomLog|LogFormat)\b|\bloki\.(write|source\.\w+)|\b(promtail|fluent-?bit|fluentd|otelcol)\b|\[sinks\.|retention_period' -g '*Caddyfile*' -g '*.conf' -g '*.y*ml' -g '*.toml' -g '*.alloy' -g '*.river' "${X[@]}" .
# 6h. Personal data handed to a log call by field name (§6, PII sink): `{ name: …, phone, address }`, `"email", u.Email`,
#     `email=${…}`, `${address}`, `order.customerPhone`. Keys are anchored to `{ , (`, so prose ("send email: …") and
#     `queueName: 'email'` stay out; a bare `name` key is not listed (measured: 9 of 9 were metric, job or error names).
h 6h 'personal data by field name in a log call'
rg -n -U --pcre2 '\b(console|logger|log|logging|Log|slog)\s*\.\s*(log|info|debug|warn|warning|error|verbose|trace|Info|Debug|Warn|Error)\s*\([^;]{0,240}?(?:(?<!\$)[{,(]\s*["\x27]?(?:first_?[Nn]ame|last_?[Nn]ame|full_?[Nn]ame|customer_?[Nn]ame|phone|phone_?[Nn]umber|mobile|address|street|post_?code|zip_?code|e_?mail|dob|date_?of_?birth|birth_?date)["\x27]?\s*[:=,}]|\b(?:phone|mobile|address|e_?mail|dob)=(?:\$\{|%|\{)|\$\{\s*(?:phone|mobile|address|e_?mail|dob)\s*\}|\.(?:e_?mail|phone(?:_?[Nn]umber)?|mobile|dob|date_?of_?birth|(?:first|last|full|customer)_?[Nn]ame|customer_?(?:[Pp]hone|[Ee]mail)|(?:delivery|billing|shipping|home)_?[Aa]ddress)\b(?!\s*\())' "${X[@]}" .

# 6i. AI lane (LG-1, routed here by ai-engineering llm-gateway-audit §R and security llm-trust-scan): log calls inside the
#     files that call a model. The prompt input and the completion rarely carry a telling name (`notes`, `text`), so the
#     lane is the FILE, not the variable. LLM_FILES = llm-trust-scan's `llm-files.txt` when it ran; else the inline list.
LLMF="${LLM_FILES:-$(mktemp "${TMPDIR:-/tmp}/de-llm.XXXXXX")}"
[ -s "$LLMF" ] || rg -l --pcre2 '/chat/completions\b|/v1/responses\b|:generateContent\b|\b(?:max_completion_tokens|tool_choice|toolChoice|response_format|stream_options)\b\s*["\x27]?\s*[:=]|(?:\bfrom\s+|\brequire\(\s*|\bimport\(\s*)["\x27](?:openai|@anthropic-ai/sdk|ai|@ai-sdk/[\w-]+|@langchain/[\w-]+|@google/genai|@openai/agents)["\x27]|^\s*(?:from|import)\s+(?:openai|anthropic|langchain\w*|litellm)\b|\brole\s*:\s*["\x27](?:system|developer)["\x27]|\b\w*(?:complete|chat|generate|invoke)\w*\(\s*(?:system|messages|prompt)\s*=|\bmessages\s*[:=]\s*\[\s*\{\s*["\x27]?role["\x27]?\s*[:=]' -g '*.{ts,tsx,mts,js,jsx,mjs,py,go,rb,java,kt,cs,php}' "${X[@]}" . > "$LLMF"
h 6i 'log calls in files that call a model'
[ -s "$LLMF" ] && tr '\n' '\0' < "$LLMF" | xargs -0 rg -n --pcre2 '\b(console|logger|log|logging|Log|slog|this\.logger)\s*\.\s*(log|info|debug|warn|warning|error|verbose|trace|Info|Debug|Warn|Error)\s*\(' || echo "6i: 0 LLM files"
# 7. Credentials in URLs, and the Referrer-Policy that decides how far they travel (§7).
h 7a 'credentials written into a URL'
rg -n -i --pcre2 '[?&](access_?token|id_?token|refresh_?token|token|api_?key|apikey|secret|password|passwd|pwd|session_?id|sid|otp|ssn)=' "${X[@]}" .
h 7b 'credentials read from a URL'
rg -n --pcre2 '(req\.query|request\.(args|GET|query_params)|params\[|@RequestParam|c\.Query\(|\$_GET\[|URL\.Query\(\)\.Get\()[^\n]*(token|api_?key|apiKey|secret|password|session|otp)|@Query\(\s*["\x27]\w*(token|key|secret|sig|signature|password|otp)|@Param\(\s*["\x27]\w*(secret|token)' "${X[@]}" .
h 7c 'Referrer-Policy'
rg -n 'Referrer-Policy|referrerPolicy|referrer_policy|SECURE_REFERRER_POLICY|ReferrerPolicy' "${X[@]}" .

# 8. Fingerprinting: what is set, and every app that must remove X-Powered-By (§8).
h 8a 'banners set or hidden'
rg -n --pcre2 '(?i:x-powered-by)|poweredBy|expose_php|server\.server-header|\bX-Runtime\b|X-Debug-Token|helmet\(|hidePoweredBy|(set|header|setHeader)\(\s*["\x27]Server["\x27]' "${X[@]}" .
h 8b 'app instances (each must hide X-Powered-By)'
rg -n --pcre2 '\bexpress\(\)|\bfastify\(|new\s+Koa\(|NestFactory\.create|new\s+(Fastify|Express)Adapter' "${X[@]}" .

# 9. Cache policy on responses that carry per-user data (§9). Case-sensitive `Vary`: `-i` matched SQL `character varying`.
h 9 'cache policy'
rg -n --pcre2 '(?i:cache-control|cache_control)|cacheControl|cache_page|never_cache|@Cacheable|expires_in|fresh_when|s-maxage|max-age|\brevalidate\s*[:=]|unstable_cache|force-cache|force-static|\b(?i:etag)\b|\bVary\b' "${X[@]}" .

# 10a. Internal files COMMITTED under a served directory (§10). git ls-files = what ships.
#      A mount from 10b whose directory is not in this name list: add it to the alternation.
h 10a 'internal files committed under a served folder'
git ls-files | rg -i --pcre2 '(^|/)(public|static|staticfiles|www|wwwroot|webroot|htdocs|assets|media|uploads)/(.*/)?(\.env(\.[^/]*)?$|\.DS_Store$|[^/]*\.(bak|old|orig|swp|tmp|sql|sqlite3?|db|dump|log|pem|key|p12|pfx|map|zip|tar|gz|tgz|7z|rar)$|[^/]*~$|\.htpasswd$|web\.config$|phpinfo\.php$|(composer|package)(-lock)?\.json$)' \
  | rg -v --pcre2 '(^|/)packages/[^/]+/(uploads|assets|media)/(.*/)?package\.json$'   # a workspace subpath export, not a served dir
# 10b. Every static mount. Flag one rooted at the project root / cwd / ".", or one that allows dotfiles.
h 10b 'static mounts'
rg -n --pcre2 'express\.static\(|serveStatic\(|useStaticAssets\(|ServeStaticModule|@fastify/static|koa-static|StaticFiles\(|static_folder|http\.FileServer|static-locations|dotfiles\s*:\s*["\x27]allow' "${X[@]}" .
# 10c. A deploy that copies the whole checkout (with .git/) into a web root.
h 10c 'a deploy that copies the checkout into a web root'
rg -n --pcre2 '^\s*(COPY|ADD)\s+\.\s+/(var/www|usr/share/nginx/html|srv/www|app/public)' -g 'Dockerfile*' "${X[@]}" .

# 11. GraphQL servers and their disclosure switches (§11).
h 11 'GraphQL servers and their switches'
rg -n --pcre2 'ApolloServer|graphqlHTTP|createYoga|GraphQLModule\.forRoot|mercurius|graphene|strawberry|ariadne|gqlgen|spring\.graphql|GraphQL::Schema|introspection\s*[:=]|graphiql\s*[:=]|playground\s*[:=]|ApolloServerPluginLandingPage|NoSchemaIntrospectionCustomRule|DisableIntrospection|blockFieldSuggestions|hideSchemaDetailsFromClientErrors' "${X[@]}" .

# 12. Error text that names the failing check, or forwards an upstream's body (§12). Matches the
#     value placed into a body / field (`error: err.name`), not a branch on it (`if (err.code === …)`).
h 12 'error text that names the failing check or forwards an upstream body'
rg -n --pcre2 '(:|=>|=|\()\s*\$?(err|e|error|ex|exc)(\.|->)(name|code|errno|constraint|detail|table|column)\b(?!\s*(===?|!==?|==|!=))|\b(err|e|error)\.response\.(data|body)\b' "${X[@]}" . \
  | rg -v --pcre2 '\b(log|logger|console|logging|slog|Log|Sentry)\s*(\.|::)\s*\w+\s*\(|process\.std(out|err)\.write\('

# 13a. A secret compared with short-circuiting equality (§13), including names with no keyword (`stored !== codeHash`).
#      Null checks and Redis lock-ownership checks (`held === token`) filtered out. Browser code is out: the attacker owns
#      the clock there, and its cache-key compares (`token === lastToken`) were 16 of 26 hits on a real monorepo. A web app
#      that emits SERVER code as a string (an Apps Script body) needs one run without the two client globs.
h 13a 'a secret compared with short-circuit equality'
rg -n -i --pcre2 '(token|secret|signature|sig(?!n)|hmac|digest|api_?key|otp|nonce|csrf)\w*["\x27]?\]?\)?\s*(===?|!==?|!=)\s*[\w$@]|(===?|!==?|!=)\s*[\w$@.>\[\]-]*(token|secret|signature|sig(?!n)|hmac|digest|api_?key|otp|nonce|csrf)|\b(stored|expected|computed|presented|given)\w*\s*(===?|!==?)\s*\w|\.equals\(\s*\w*(token|secret|signature|hmac|digest|key|otp)|(token|secret|signature|key)\w*\.equals\(|bytes\.Equal\(|strcmp\(' "${X[@]}" -g '!**/*.{tsx,jsx,vue,svelte}' -g '!**/{web,frontend,client}/src/**' . \
  | rg -v --pcre2 '(===?|!==?|!=)\s*(null|undefined|None|nil|true|false|""|\x27\x27)(\W|$)|\bheld\s*(===?|!==?)'
# 13b. The constant-time primitive, where one exists.
h 13b 'constant-time compares present'
rg -n 'timingSafeEqual|compare_digest|constant_time_compare|ConstantTimeCompare|hmac\.Equal|MessageDigest\.isEqual|secure_compare|hash_equals' "${X[@]}" .
} | awk '/^rg [A-Za-z0-9]+ exit [01]$/{next} /^== /{if(t!="")z=z" "id; t=$0; id=$2; next} $0==""&&t!=""{next} {if(t!=""){print "\n" t; t=""} print} END{if(t!="")z=z" "id; print "\nRan, no hits:" (z==""?" none":z)}'
