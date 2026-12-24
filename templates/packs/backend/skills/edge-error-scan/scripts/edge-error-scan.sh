#!/usr/bin/env bash
# edge-error-scan.sh — error-mapping search lanes at the HTTP edge (read-only)
# Usage: bash edge-error-scan.sh [root ...]      run from the repository root; default root: .
# Output: one labelled line per hit, then which labels had none. A hit is a candidate, not a finding.
# Env:    SCAN=<dir> scratch and full output · DT=<path> dto-types.py · CAP=<n> lines printed per label (40)
# Exit:   0 ran · 1 a search failed (named; that lane did not run) · 3 nothing ran.  bash 3.2, ripgrep with PCRE2.
if [ $# -gt 0 ]; then ROOTS=("$@"); else ROOTS=(.); fi
for r in "${ROOTS[@]}"; do [ -e "$r" ] || { echo "NOT-RUN: no such root: $r"; exit 3; }; done
command -v rg >/dev/null 2>&1 || { echo 'NOT-RUN: ripgrep (rg) is absent. No lane ran; search by hand.'; exit 3; }
rg --pcre2-version >/dev/null 2>&1 || { echo 'NOT-RUN: this ripgrep has no PCRE2. No lane ran; search by hand.'; exit 3; }
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SCAN="${SCAN:-$(mktemp -d "${TMPDIR:-/tmp}/edge-error-scan.XXXXXX")}"; mkdir -p "$SCAN"
scan() {
CODE=(-g '*.{ts,mts,cts,js,mjs,cjs,py,java,kt,cs,go,php,rb,rs}')
X=(-g '!**/node_modules/**' -g '!**/vendor/**' -g '!**/{dist,build,out,target,coverage,.next,.venv,venv,generated,__generated__}/**'
   -g '!**/{test,tests,__tests__,spec,specs,e2e,fixtures,__fixtures__,mocks,__mocks__,testdata}/**'
   -g '!**/*.{spec,test,e2e-spec,stories}.*' -g '!**/test_*.py' -g '!**/*_test.go' -g '!**/*.d.ts' -g '!**/*.min.*'
   -g '!**/{migrations,migration,db/migrate,seeders,seeds}/**' -g '!**/{locales,locale,i18n,translations}/**'
   -g '!**/{openapi,swagger}*.{json,yaml,yml}' -g '!**/{docs,ai,.claude}/**')
NC=(rg -v --pcre2 '^[^:]+:\d+:\s*(?://|/\*|\*(?:\s|/|$)|#(?!\[))')   # drops comment-only lines
# F1 framework, adapter, ORM and error-library versions — ranges from manifests; exact versions from the lockfile (gate 3; V357)
rg -n --no-heading --pcre2 '"(@nestjs/(?:core|platform-fastify|platform-express|graphql)|express|fastify|koa|@trpc/server|@apollo/server|mercurius|express-async-errors|@mikro-orm/core|typeorm|@prisma/client|sequelize|drizzle-orm|knex|mongoose)"\s*:\s*"[^"]+"' -g '**/package.json' -g '!**/node_modules/**' . | L F1
rg -n --no-heading --pcre2 '"node_modules/(?:@nestjs/core|@nestjs/platform-fastify|@nestjs/platform-express|express|fastify|koa|@trpc/server|@apollo/server|mercurius|@mikro-orm/core|typeorm|@prisma/client|sequelize|mongoose)":\s*\{|^\s*["\x27]?/?(?:@nestjs/core|@nestjs/platform-fastify|@nestjs/platform-express|express|fastify|koa|@trpc/server|@apollo/server|mercurius|@mikro-orm/core|typeorm|@prisma/client|sequelize|mongoose)@\d[\w.-]*' -g '**/{package-lock.json,pnpm-lock.yaml,yarn.lock}' -g '!**/node_modules/**' . | L F1
rg -n --no-heading -i --pcre2 '^\s*["\x27]?(django|djangorestframework|fastapi|starlette|flask|sqlalchemy)\b\s*[=<>~!^]|\bspring-boot-starter-web\b|github\.com/(?:gin-gonic/gin|labstack/echo/v4|go-chi/chi/v5|gorilla/mux)\s+v|gorm\.io/gorm\s+v|^\s*(?:axum|actix-web|tower-http)\s*=|gem\s+["\x27](?:rails|activerecord)["\x27]|"laravel/framework"\s*:|<PackageReference Include="Microsoft\.(?:AspNetCore|EntityFrameworkCore)[\w.]*"' -g '**/{pyproject.toml,requirements*.txt,Pipfile,pom.xml,build.gradle*,go.mod,Cargo.toml,Gemfile,composer.json,*.csproj}' -g '!**/node_modules/**' . | L F1
# 0 THE WIRING — every edge mapper (filters, error middleware, handlers, advice, recover layers) and the adapter. Every § reads this first (P5)
W='@Catch\s*\(|\bAPP_FILTER\b|\buseGlobalFilters\s*\(|@UseFilters\s*\(|\bextends\s+BaseExceptionFilter\b|\bimplements\s+(?:Rpc|Ws|Gql)?ExceptionFilter\b|\bnew\s+(?:FastifyAdapter|ExpressAdapter)\s*\(|\bsetErrorHandler\s*\(|\bsetNotFoundHandler\s*\(|\berrorFormatter\b|\bformatError\b|\bEXCEPTION_HANDLER\b|\b(?:add_)?exception_handler\s*\(|\berrorhandler\s*\(|\bregister_error_handler\s*\(|\brescue_from\b|\bexceptions_app\b|\bwithExceptions\s*\(|@(?:RestControllerAdvice|ControllerAdvice|ExceptionHandler)\b|\bproblemdetails\b|\bAddProblemDetails\s*\(|\bUseExceptionHandler\s*\(|\bIExceptionHandler\b|\bInvalidModelStateResponseFactory\b|\bgin\.(?:New|Default)\s*\(\s*\)|\bHTTPErrorHandler\b|\bmiddleware\.Recover(?:er)?\b|\bCatchPanicLayer\b|\bimpl\s+ResponseError\s+for\b'
E4='\(\s*(?:err|error|e)\b[^,()]*,\s*req\w*\b[^,()]*,\s*res\w*\b[^,()]*,\s*next\b[^()]*\)\s*(?:=>|\{|:)'   # Express 4-arity error middleware
rg -n --no-heading --pcre2 "$W|$E4" "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | L 0
rg -n --no-heading --pcre2 'spring\.mvc\.problemdetails\.enabled|server\.error\.\w+' -g '**/application*.{yml,yaml,properties}' -g '!**/node_modules/**' . | L 0
rg -l --null --pcre2 "@Catch\s*\(|\bsetErrorHandler\s*\(|$E4|\berrorhandler\s*\(|\bregister_error_handler\s*\(|\bexception_handler\s*\(|@ExceptionHandler\b|\brescue_from\b|\bwithExceptions\s*\(|\bdef\s+\w*exception_handler\s*\(|\bIExceptionHandler\b|\bHTTPErrorHandler\b|\berrorFormatter\b|\bformatError\b" "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" > "$SCAN/mappers"
echo "0 mapper files: $(tr -cd '\0' < "$SCAN/mappers" | wc -c | tr -d ' ')"
if [ ! -s "$SCAN/mappers" ]; then echo "EE0 no shared error handler found: every failure leaves in the framework's own shape (class 6)"; fi
# 1 catch-alls (1a: read every one WHOLE) · 1b: files that never preserve a framework status · 1c: Nest catch-alls that never read a non-HttpException statusCode
CA='@Catch\s*\(\s*\)|'"$E4"'|\berrorhandler\s*\(\s*Exception\s*\)|\bregister_error_handler\s*\(\s*Exception\b|\bexception_handler\s*\(\s*Exception\s*\)|@ExceptionHandler\s*\(\s*\{?\s*(?:Exception|Throwable|RuntimeException)\.class|\brender\s*\(\s*(?:function|fn)\s*\(\s*\\?(?:Throwable|Exception)\b|\brescue_from\s+(?:StandardError|Exception)\b|\bsetErrorHandler\s*\('
KEEP='\binstanceof\s+HttpException\b|\.getStatus\s*\(|\bsuper\.catch\s*\(|\bisinstance\s*\(\s*\w+\s*,\s*\(?\s*(?:HTTPException|APIException|HttpException)\b|\b(?:err|error|e|ex|exc|exception)\.(?:status|statusCode|status_code)\b|\bResponseStatusException\b|\bgetStatusCode\s*\(|\bisHttpError\b'
xargs -0 -r rg -H -n --no-heading --pcre2 "$CA" < "$SCAN/mappers" | "${NC[@]}" | L 1a
xargs -0 -r rg -l --null --pcre2 "$CA" < "$SCAN/mappers" > "$SCAN/ca"
xargs -0 -r rg --files-without-match --pcre2 "$KEEP" < "$SCAN/ca" | L 1b
xargs -0 -r rg -l --null --pcre2 '@Catch\s*\(\s*\)' < "$SCAN/ca" | xargs -0 -r rg --files-without-match --pcre2 '\.statusCode\b|\bisHttpError\b|\bsuper\.catch\s*\(' | L 1c
# 2a per ORM present: each lane class → the mapper that names it and the MODULE it is imported from (a same-named domain class hides the gap)
ORMS='mikro-orm|"@mikro-orm/core"|NotFoundError UniqueConstraintViolationException ForeignKeyConstraintViolationException NotNullConstraintViolationException CheckConstraintViolationException OptimisticLockError|@mikro-orm/
typeorm|"typeorm"|QueryFailedError EntityNotFoundError|^typeorm
prisma|"@prisma/client"|PrismaClientKnownRequestError P2002 P2003 P2025|@prisma/|prisma
sequelize|"sequelize"|UniqueConstraintError ForeignKeyConstraintError EmptyResultError|^sequelize
mongoose|"mongoose"|MongoServerError E11000 DocumentNotFoundError|mongo
django|^\s*["\x27]?django\b|IntegrityError ObjectDoesNotExist|^django
sqlalchemy|^\s*["\x27]?sqlalchemy\b|IntegrityError NoResultFound|^sqlalchemy
gorm|gorm\.io/gorm|ErrRecordNotFound ErrDuplicatedKey|gorm
jpa|spring-boot-starter-data-jpa|DataIntegrityViolationException EntityNotFoundException EmptyResultDataAccessException|springframework|persistence
activerecord|gem\s+["\x27]rails["\x27]|RecordNotFound RecordNotUnique InvalidForeignKey|ActiveRecord
eloquent|"laravel/framework"|ModelNotFoundException QueryException|Illuminate
efcore|Microsoft\.EntityFrameworkCore|DbUpdateException DbUpdateConcurrencyException|EntityFrameworkCore'
: > "$SCAN/ormnames"
printf '%s\n' "$ORMS" | while IFS='|' read -r orm pkg names mod; do
  rg -q --pcre2 "$pkg" -g '**/{package.json,pyproject.toml,requirements*.txt,Pipfile,go.mod,pom.xml,build.gradle*,Gemfile,composer.json,*.csproj}' -g '!**/node_modules/**' . || continue
  for n in $names; do echo "$n" >> "$SCAN/ormnames"
    f=$(xargs -0 -r rg -l --pcre2 "\\b$n\\b" < "$SCAN/mappers" | tr '\n' ' ')
    if [ -z "$f" ]; then echo "EE2 $orm $n: named by NO mapper"; continue; fi
    for g in $f; do
      m=$(rg -U -o --no-filename --pcre2 "import\\s+(?:type\\s+)?\\{[^}]*\\b$n\\b[^}]*\\}\\s*from\\s*[\"\\x27]([^\"\\x27]+)|^from\\s+([\\w.]+)\\s+import\\s+[^\\n]*\\b$n\\b|^import\\s+([\\w.]+)\\.$n\\s*;" -r '$1$2$3' "$g" | head -1)
      case "$m" in "") v="UNRESOLVED — read the file" ;; *) if printf '%s' "$m" | grep -Eq -- "$mod"; then v="$m"; else v="$m ≠ the ORM's package: a SAME-NAMED class — the ORM's $n is UNMAPPED here"; fi ;; esac
      echo "EE2 $orm $n: $g (imported from: $v)"
    done
  done
done
rg -n --no-heading --pcre2 '\bfindOneOrFailHandler\b|\bfindExactlyOneOrFailHandler\b|\brejectOnEmpty\b|\bTranslateError\s*:\s*true\b' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | L 2a
rg -c --no-heading --pcre2 '\.(?:findOneOrFail|findOrFail|findOneByOrFail|findOneOrThrow|findUniqueOrThrow|findFirstOrThrow|firstOrFail|findByPkOrFail|getOrFail|sole)\s*\(|::findOrFail\s*\(|\.objects\.get\s*\(|\.getReferenceById\s*\(|\b(?:find|find_by)!\s*\(|\.scalar_one\s*\(\s*\)|\.one\s*\(\s*\)' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | L 2b
# 2c error classes (TS/JS, Python) whose whole parent chain no mapper names (instanceof / @Catch / isinstance / @ExceptionHandler / rescue_from / except / [X.name])
{ rg -o --no-filename --no-heading --pcre2 '\bclass\s+(\w+)\s+extends\s+(?:\w+\.)?(\w+)' -r '$1 $2' -g '*.{ts,mts,cts,js,mjs,cjs}' "${X[@]}" "${ROOTS[@]}"
  rg -o --no-filename --no-heading --pcre2 '^\s*class\s+(\w+)\s*\(\s*(?:\w+\.)*(\w+)' -r '$1 $2' -g '*.py' "${X[@]}" "${ROOTS[@]}"; } | sort -u > "$SCAN/classes"
xargs -0 -r rg -o --no-filename --pcre2 '\binstanceof\s+(\w+)|@Catch\s*\(\s*(\w+)|\bisinstance\s*\(\s*\w+\s*,\s*\(?\s*(\w+)|@ExceptionHandler\s*\(\s*\{?\s*(\w+)|\brescue_from\s+(\w+)|\bexcept\s+\(?\s*(\w+)|\bexception_handler\s*\(\s*(\w+)|\berrorhandler\s*\(\s*(\w+)|\[\s*(\w+)\.name\s*\]' -r '$1$2$3$4$5$6$7$8$9' < "$SCAN/mappers" | sort -u > "$SCAN/mapped"
rg -q --pcre2 '\b(?:from|import)\s+rest_framework\b' -g '*.py' "${X[@]}" "${ROOTS[@]}" && printf '%s\n' APIException ParseError AuthenticationFailed NotAuthenticated PermissionDenied NotFound MethodNotAllowed NotAcceptable UnsupportedMediaType Throttled Http404 >> "$SCAN/mapped"   # DRF's default handler maps these inside DRF views (a plain Django view still answers 500)
awk 'NR==FNR {m[$1]=1; next} {p[$1]=$2} END {
  root="^(Error|Exception|BaseException|TypeError|RangeError)$"
  for (c in p) { x=c; d=0; ok=0; err=0; top=c
    while (x!="" && d<15) { if (x ~ root) {err=1; break}
      if (x in m) ok=1
      if (x ~ /^(BadRequest|Unauthorized|NotFound|Forbidden|NotAcceptable|RequestTimeout|Conflict|Gone|PayloadTooLarge|UnsupportedMediaType|UnprocessableEntity|InternalServerError|NotImplemented|BadGateway|ServiceUnavailable|GatewayTimeout|PreconditionFailed|MethodNotAllowed)Exception$/ && ("HttpException" in m)) ok=1
      if (!(x in p)) { if (x ~ /(Error|Exception)$/) err=1; break }
      top=x; x=p[x]; d++ }
    if (err) { n++; if (!ok) { u[top]++; if (length(ex[top]) < 120) ex[top]=ex[top] " " c } } }
  print "EE2c error classes:", n+0
  for (t in u) print "EE2c family named by NO mapper:", t, "(" u[t] " classes):" ex[t] }' "$SCAN/mapped" "$SCAN/classes" | sort
awk 'NR==FNR {o[$1]=1; next} ($1 in o) {print "EE2 name collision: project class", $1, "extends", $2, "— same name as an error class of the ORM in use"}' "$SCAN/ormnames" "$SCAN/classes"
# 3 under Fastify only: Express-only reply calls in filters, interceptors and middleware (3a, chained calls included); express-typed
#   responses and platform-express interceptors (3b). `.status(` and `.redirect(url, code)` are valid FastifyReply calls (B-D3): never listed
FA=$(rg -l --pcre2 '\bnew\s+FastifyAdapter\b|\bNestFastifyApplication\b' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | wc -l | tr -d ' '); echo "3 Fastify adapter files: $FA (0 → §3 N/A)"
if [ "$FA" -gt 0 ]; then
rg -l --null --pcre2 '@Catch\s*\(|\bimplements\s+(?:NestInterceptor|NestMiddleware|ExceptionFilter)\b|\bHttpAdapterHost\b' -g '*.ts' "${X[@]}" "${ROOTS[@]}" | xargs -0 -r rg -H -n --no-heading --pcre2 '\b(?:res|response|reply)\b(?:\s*\.\s*\w+\s*\([^()\n]*\))*\s*\.\s*(?:json|sendStatus|set|setHeader|locals|render|attachment|sendFile|download|cookie)\s*\(|getResponse\s*<\s*(?:express\.)?Response\s*>' | "${NC[@]}" | L 3a
rg -n --no-heading --pcre2 'import\s+(?:type\s+)?\{[^}]*\bResponse\b[^}]*\}\s+from\s+["\x27]express["\x27]|from\s+["\x27]@nestjs/platform-express["\x27]' -g '*.ts' "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | L 3b
fi
# 4 errors that escape the framework: Express async handlers (4a — a finding only on express ^4 with no wrapper, F1) and wrappers (4b);
#   Koa next() not awaited (4c); Go routers vs recover layers (4d); axum routers vs CatchPanicLayer (4e); gin.New (4f)
echo "4a express async handlers: $(rg -c --no-heading --pcre2 '\.(?:get|post|put|patch|delete|all|use)\s*\([^\n]*\basync\s*(?:function\s*)?\(\s*req\b' -g '*.{ts,js,mjs,cjs}' "${X[@]}" "${ROOTS[@]}" | awk -F: '{s+=$NF} END {print s+0}') · 4b wrappers: $(rg -l --pcre2 'express-async-errors|express-async-handler|\basyncHandler\s*\(|\bcatchAsync\s*\(' -g '*.{ts,js,mjs,cjs}' "${X[@]}" "${ROOTS[@]}" | wc -l | tr -d ' ')"
rg -l --null --pcre2 '\(\s*ctx\w*\s*(?::\s*\w+)?\s*,\s*next\b' -g '*.{ts,js,mjs,cjs}' "${X[@]}" "${ROOTS[@]}" | xargs -0 -r rg -H -n --no-heading --pcre2 '(?:^\s*|[{;]\s*)next\s*\(\s*\)\s*(?:;|$)' | "${NC[@]}" | L 4c
echo "4d go routers: $(rg -l --pcre2 '\bhttp\.NewServeMux\s*\(|\bchi\.NewRouter\s*\(|\bmux\.NewRouter\s*\(|\becho\.New\s*\(|\bgin\.(?:New|Default)\s*\(' -g '*.go' "${X[@]}" "${ROOTS[@]}" | wc -l | tr -d ' ') · recover layers: $(rg -l --pcre2 '\brecover\s*\(\s*\)|\bmiddleware\.Recover(?:er)?\b|\bgin\.(?:Recovery\w*|Default)\s*\(' -g '*.go' "${X[@]}" "${ROOTS[@]}" | wc -l | tr -d ' ') · 4e axum routers: $(rg -l --pcre2 '\bRouter::new\s*\(' -g '*.rs' "${X[@]}" "${ROOTS[@]}" | wc -l | tr -d ' ') · CatchPanicLayer: $(rg -l --pcre2 '\bCatchPanicLayer\b' -g '*.rs' "${X[@]}" "${ROOTS[@]}" | wc -l | tr -d ' ')"
rg -n --no-heading --pcre2 '\bgin\.New\s*\(\s*\)' -g '*.go' "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | L 4f
# 5 reply lifecycle: raw Fastify sends with no return (5a — never inside a Nest controller or filter, B-D8); a send inside a timer or .then (5b);
#   @Res() with no passthrough in a method that returns a value (5c, bounded by the next route decorator); Express status as body (5d);
#   Go http.Error not followed by return (5e); Rails save/update as a bare statement (5f)
rg -l --null --pcre2 '\bFastifyReply\b|\bFastifyInstance\b|from\s+["\x27]fastify["\x27]|require\(\s*["\x27]fastify["\x27]\s*\)|\bfastify\.(?:get|post|put|patch|delete|route|register|addHook)\s*\(' -g '*.{ts,js,mjs,cjs}' "${X[@]}" "${ROOTS[@]}" | xargs -0 -r rg --files-without-match --null --pcre2 '@(?:Controller|Catch|Injectable)\s*\(' | xargs -0 -r rg -H -n --no-heading -U --pcre2 '(?:^[ \t]+|[{;][ \t]*)(?:void\s+)?reply\b[^\n;]*?\.send\s*\((?:[^()\n]|\((?:[^()\n]|\([^()\n]*\))*\))*\)[ \t]*;?+(?![ \t]*\n?[ \t]*return\s+reply\b)' | "${NC[@]}" | L 5a
rg -n --no-heading --pcre2 '(?:setTimeout|setImmediate|\.then)\s*\([^\n]*\b(?:reply|res)\.send\s*\(' -g '*.{ts,js,mjs,cjs}' "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | L 5b
rg -n --no-heading -U --pcre2 '@Res\(\s*\)[^\n]*?\{[^\n]*?\breturn\s+(?!(?:res|reply|response)\b|void\b|;|undefined\b)[^\n;]+|@Res\(\s*\)[^\n]*\n(?:(?![ \t]*@(?:Get|Post|Put|Patch|Delete|All|Head|Options)\b|\}|(?:export\s+)?(?:async\s+)?(?:function|const|class)\b)[^\n]*\n){0,80}?[ \t]+\Kreturn\s+(?!(?:res|reply|response)\b|this\.\w+\(\s*(?:res|reply|response)\b|void\b|;|undefined\b)[^\n;]+' -g '*.ts' "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | L 5c
rg -n --no-heading --pcre2 '\bres\.send\s*\(\s*\d{3}\s*\)|\bres\.status\s*\(\s*["\x27]\d{3}' -g '*.{ts,js,mjs,cjs}' "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | L 5d
rg -n --no-heading -U --pcre2 '\bhttp\.Error\s*\([^\n]*\)[ \t]*\n(?:[ \t]*//[^\n]*\n)*(?:[ \t]*\}[ \t]*\n)?[ \t]+\K(?!\}|return\b|//|break\b|continue\b|panic\b)\S[^\n]*' -g '*.go' "${X[@]}" "${ROOTS[@]}" | L 5e
rg -n --no-heading --pcre2 '^\s+@?\w+(?:\.\w+)*\.(?:save|update)(?:\s*\([^)\n]*\))?\s*$' -g '**/app/controllers/**/*.rb' "${X[@]}" "${ROOTS[@]}" | L 5f
# 6 framework default error paths — the static inputs of the V345 matrix, one line per lane present
rg -l --pcre2 '\bFastAPI\s*\(' -g '*.py' "${X[@]}" "${ROOTS[@]}" | head -1 | grep -q . && echo "6 fastapi: handlers Exception=$(rg -l --pcre2 'exception_handler\s*\(\s*Exception\b' -g '*.py' "${X[@]}" "${ROOTS[@]}" | wc -l | tr -d ' ') RequestValidationError=$(rg -l --pcre2 'exception_handler\s*\(\s*RequestValidationError\b' -g '*.py' "${X[@]}" "${ROOTS[@]}" | wc -l | tr -d ' ') HTTPException=$(rg -l --pcre2 'exception_handler\s*\(\s*(?:Starlette)?HTTPException\b' -g '*.py' "${X[@]}" "${ROOTS[@]}" | wc -l | tr -d ' ')"
rg -l --pcre2 'rest_framework' -g '*.py' "${X[@]}" "${ROOTS[@]}" | head -1 | grep -q . && echo "6 drf: EXCEPTION_HANDLER=$(rg -l --pcre2 '["\x27]EXCEPTION_HANDLER["\x27]' -g '*.py' "${X[@]}" "${ROOTS[@]}" | wc -l | tr -d ' ') (absent: IntegrityError, DoesNotExist and model ValidationError answer HTML 500)"
rg -l --pcre2 '\bFlask\s*\(' -g '*.py' "${X[@]}" "${ROOTS[@]}" | head -1 | grep -q . && echo "6 flask: errorhandler(HTTPException)=$(rg -l --pcre2 '(?:errorhandler|register_error_handler)\s*\(\s*(?:werkzeug\.exceptions\.)?HTTPException\b' -g '*.py' "${X[@]}" "${ROOTS[@]}" | wc -l | tr -d ' ')"
rg -l --pcre2 '\[ApiController\]' -g '*.cs' "${X[@]}" "${ROOTS[@]}" | head -1 | grep -q . && echo "6 aspnet: InvalidModelStateResponseFactory=$(rg -l --pcre2 'InvalidModelStateResponseFactory' -g '*.cs' "${X[@]}" "${ROOTS[@]}" | wc -l | tr -d ' ') AddProblemDetails=$(rg -l --pcre2 'AddProblemDetails\s*\(' -g '*.cs' "${X[@]}" "${ROOTS[@]}" | wc -l | tr -d ' ') UseExceptionHandler=$(rg -l --pcre2 'UseExceptionHandler\s*\(' -g '*.cs' "${X[@]}" "${ROOTS[@]}" | wc -l | tr -d ' ')"
rg -l --pcre2 '@(?:RestController|Controller)\b' -g '*.{java,kt}' "${X[@]}" "${ROOTS[@]}" | head -1 | grep -q . && echo "6 spring: advice=$(rg -l --pcre2 '@(?:RestControllerAdvice|ControllerAdvice)\b' -g '*.{java,kt}' "${X[@]}" "${ROOTS[@]}" | wc -l | tr -d ' ') ResponseEntityExceptionHandler=$(rg -l --pcre2 '\bResponseEntityExceptionHandler\b' -g '*.{java,kt}' "${X[@]}" "${ROOTS[@]}" | wc -l | tr -d ' ')"
rg -n --no-heading --pcre2 '\.(?:Bind|BindJSON|BindQuery|BindUri)\s*\(' -g '*.go' "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | L 6
rg -l --pcre2 '\bfrom\s+["\x27]express["\x27]|require\(\s*["\x27]express["\x27]\s*\)' -g '*.{ts,js,mjs,cjs}' "${X[@]}" "${ROOTS[@]}" | head -1 | grep -q . && echo "6 express: body destructures=$(rg -c --no-heading --pcre2 '\bconst\s*\{[^}]*\}\s*=\s*req\.body\b' -g '*.{ts,js,mjs,cjs}' "${X[@]}" "${ROOTS[@]}" | awk -F: '{s+=$NF} END {print s+0}') json-parser=$(rg -l --pcre2 '\bexpress\.json\s*\(|\bbodyParser\.json\s*\(' -g '*.{ts,js,mjs,cjs}' "${X[@]}" "${ROOTS[@]}" | wc -l | tr -d ' ') 404-handler=$(rg -l --pcre2 '\b(?:app|router)\.use\s*\(\s*(?:async\s*)?\(\s*req\w*\s*(?::\s*\w+)?\s*,\s*res\w*[^,)]*\)\s*=>' -g '*.{ts,js,mjs,cjs}' "${X[@]}" "${ROOTS[@]}" | wc -l | tr -d ' ') schema.parse(req.*)=$(rg -c --no-heading --pcre2 '\.parse\s*\(\s*req\.(?:body|query|params)\b' -g '*.{ts,js,mjs,cjs}' "${X[@]}" "${ROOTS[@]}" | awk -F: '{s+=$NF} END {print s+0}') ZodError-in-mapper=$(xargs -0 -r rg -l --pcre2 '\bZodError\b|\bValidationError\b' < "$SCAN/mappers" | wc -l | tr -d ' ')"
# 7 throwers that break the envelope: an object body to an HttpException, a thrown string or object literal (7a); tRPC plain Error (7b); formatters (7c)
rg -n --no-heading --pcre2 '\bthrow\s+new\s+\w*Exception\s*\(\s*\{|\bthrow\s+["\x27`]|\bthrow\s+\{' -g '*.{ts,mts,cts,js,mjs,cjs}' "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | L 7a
rg -l --null --pcre2 '@trpc/server' -g '*.{ts,js,mjs,cjs}' "${X[@]}" "${ROOTS[@]}" | xargs -0 -r rg -H -n --no-heading --pcre2 '\bthrow\s+new\s+Error\s*\(' | "${NC[@]}" | L 7b
echo "7c graphql/trpc servers: $(rg -l --pcre2 '@trpc/server|@apollo/server|\bmercurius\b|GraphQLModule\.forRoot' -g '*.{ts,js,mjs,cjs}' "${X[@]}" "${ROOTS[@]}" | wc -l | tr -d ' ') · formatters: $(rg -l --pcre2 '\berrorFormatter\b|\bformatError\b' -g '*.{ts,js,mjs,cjs}' "${X[@]}" "${ROOTS[@]}" | wc -l | tr -d ' ')"
# 8 an upstream status handed to our caller as our own
rg -n --no-heading --pcre2 '\.status\s*\(\s*(?:\w+\.)*(?:err|e|error|ex)\.response\.status\b|\.status\s*\(\s*(?:\w+\.)*response\.status(?:Code)?\s*\)|\bnew\s+HttpException\s*\([^\n]*,\s*(?:\w+\.)*(?:response|res)\.status(?:Code)?\b|HTTPException\s*\(\s*status_code\s*=\s*\w+(?:\.response)?\.status_code\b|\bw\.WriteHeader\s*\(\s*\w+\.StatusCode\s*\)|\bc\.(?:Status|JSON|AbortWithStatus\w*)\s*\(\s*\w+\.StatusCode\b|\babort\s*\(\s*\w+\.status_code\b' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | L 8
}
L() { sed "s/^/$1 /"; }
scan 2> "$SCAN/edge-error-scan.err" | sed -E 's/^([0-9][0-9a-z]*|[FR]|F[0-9]) /EE\1 /' > "$SCAN/edge-error-scan.txt"
awk -v cap="${CAP:-40}" -v full="$SCAN/edge-error-scan.txt" '
  { n[$1]++; if (n[$1] <= cap) print; else more[$1]++ }
  END { for (k in more) print k " ... " more[k] " more: grep \"^" k " \" " full }' "$SCAN/edge-error-scan.txt"
none=''; for l in EE0 EE1a EE1b EE1c EE2a EE2b EE2c EE3a EE3b EE4c EE4f EE5a EE5b EE5c EE5d EE5e EE5f EE6 EE7a EE7b EE8; do grep -q "^$l" "$SCAN/edge-error-scan.txt" || none="$none $l"; done
echo "searched, no hit:${none:- none}"
if [ -s "$SCAN/edge-error-scan.err" ]; then echo 'NOT-RUN: a search failed; treat its label as not looked at:'; head -5 "$SCAN/edge-error-scan.err"; exit 1; fi
exit 0
