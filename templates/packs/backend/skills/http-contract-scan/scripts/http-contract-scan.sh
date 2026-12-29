#!/usr/bin/env bash
# http-contract-scan.sh — HTTP contract search lanes for http-contract-scan (read-only)
# Usage: bash http-contract-scan.sh [root ...]      run from the repository root; default root: .
# Output: one labelled line per hit, then which labels had none. A hit is a candidate, not a finding.
# Env:    SCAN=<dir> scratch and full output · DT=<path> dto-types.py · CAP=<n> lines printed per label (40)
# Exit:   0 ran · 1 a search failed (named; that lane did not run) · 3 nothing ran.  bash 3.2, ripgrep with PCRE2.
# Windows (Git Bash): Python ends its lines with CRLF, and `python3` is often the shop's empty stub beside a real `python`.
[[ ! ${OSTYPE:-} =~ ^(msys|cygwin) ]] || python3() {
  local p; p=$(type -P python3) || p=""
  case "$p" in "" | */WindowsApps/*) p=python ;; esac
  PYTHONUTF8=1 "$p" "$@" | tr -d '\r'; return "${PIPESTATUS[0]}"
}
if [ $# -gt 0 ]; then ROOTS=("$@"); else ROOTS=(.); fi
for r in "${ROOTS[@]}"; do [ -e "$r" ] || { echo "NOT-RUN: no such root: $r"; exit 3; }; done
command -v rg >/dev/null 2>&1 || { echo 'NOT-RUN: ripgrep (rg) is absent. No lane ran; search by hand.'; exit 3; }
rg --pcre2-version >/dev/null 2>&1 || { echo 'NOT-RUN: this ripgrep has no PCRE2. No lane ran; search by hand.'; exit 3; }
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SCAN="${SCAN:-$(mktemp -d "${TMPDIR:-/tmp}/http-contract-scan.XXXXXX")}"; mkdir -p "$SCAN"
DT="${DT:-}"; for d in "$HERE/../../validation-boundary-scan/scripts/dto-types.py" .claude/skills/validation-boundary-scan/scripts/dto-types.py; do [ -z "$DT" ] && [ -f "$d" ] && DT="$d"; done
scan() {
CODE=(-g '*.{ts,mts,cts,js,mjs,cjs,py,java,kt,cs,go,php,rb,rs}')
X=(-g '!**/node_modules/**' -g '!**/vendor/**' -g '!**/{dist,build,out,target,coverage,.next,.venv,generated,__generated__}/**'
   -g '!**/{test,tests,__tests__,spec,specs,e2e,fixtures,__fixtures__,mocks,__mocks__,testdata}/**'
   -g '!**/*.{spec,test,e2e-spec,stories}.*' -g '!**/test_*.py' -g '!**/*_test.go' -g '!**/*.d.ts' -g '!**/*.min.*'
   -g '!**/{migrations,migration,db/migrate,seeders,seeds}/**' -g '!**/{locales,locale,i18n,translations}/**'
   -g '!**/{openapi,swagger}*.{json,yaml,yml}' -g '!**/{docs,ai,.claude}/**' -g '!**/{venv,site-packages}/**' -g '!**/pkg/mod/**')
L() { sed "s/^/$1 /"; }   # labels every row with its grep id
NC=(rg -v --pcre2 '^[^:]+:\d+:\s*(?://|/\*|\*(?:\s|/|$)|#(?!\[))')   # drops comment-only lines
UNSAFE='cancel|delete|remove|destroy|approve|reject|confirm|unsubscribe|activate|deactivate|enable|disable|reset|sync|run|trigger|retry|send|resend|publish|archive|restore|void|refund|charge|execute'
# F1 framework, router, client and spec-tool versions — ranges from manifests, exact from lockfiles (gate 3; V357)
rg -n --no-heading --pcre2 '"(@nestjs/(?:core|platform-fastify|platform-express|swagger|graphql)|express|fastify|koa|@koa/router|koa-router|@trpc/server|@apollo/server|mercurius|graphql|dataloader|@fastify/multipart|multer|busboy|axios|undici|got|node-fetch)"\s*:\s*"[^"]+"' -g '**/package.json' -g '!**/node_modules/**' . | L F1
rg -n --no-heading --pcre2 '"node_modules/(?:express|fastify|@nestjs/core|koa|@fastify/multipart|axios)":\s*\{|^\s*["\x27]?/?(?:express|fastify|@nestjs/core|koa|axios)@\d[\w.-]*' -g '**/{package-lock.json,pnpm-lock.yaml,yarn.lock}' -g '!**/node_modules/**' . | L F1
rg -n --no-heading -i --pcre2 '^\s*["\x27]?(django|djangorestframework|fastapi|flask|starlette|requests|httpx)\b\s*[=<>~!^]|^go\s+1\.\d+|github\.com/(gin-gonic/gin|labstack/echo/v4|go-chi/chi/v5)\s+v|^\s*(axum|actix-web)\s*=|"laravel/framework"\s*:|spring-boot-starter-web\b' -g '**/{pyproject.toml,requirements*.txt,Pipfile,poetry.lock,go.mod,Cargo.toml,composer.json,pom.xml,build.gradle*}' -g '!**/node_modules/**' . | L F1
# 0 THE WIRING — adapter, response interceptors, the list kernel, the idempotency store. Every § reads this first (P5)
rg -n --no-heading --pcre2 '\bnew\s+(?:Fastify|Express)Adapter\s*\(|\bNestFactory\.create\s*<\s*Nest(?:Fastify|Express)Application|\bAPP_INTERCEPTOR\b|\buseGlobalInterceptors\s*\(|\bset\s*\(\s*["\x27]query parser["\x27]|\bGODEBUG=[^\n]*httpmuxgo121' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | L W0
rg -n --no-heading --pcre2 '\b(?:export\s+)?(?:async\s+)?(?:function|class|const|def|func)\s+\w*(?:[Pp]aginat|[Pp]age(?:Query|Request|Result|Params|Options|d)\b|[Cc]ursor(?:Page|Paginat))\w*|\b(?:MAX_PAGE_SIZE|MAX_LIMIT|max_page_size|maxPageSize|max_limit)\b\s*[:=]|\bpagination_class\s*=|DEFAULT_PAGINATION_CLASS' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | L W0-kernel
rg -n --no-heading --pcre2 '\b(?:class|function|const|def|func|interface)\s+\w*[Ii]dempoten\w*' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | L W0-idem
echo "W0-idem route-level uses: $(rg -c --pcre2 '@Idempotent\w*\s*\(|[Ii]dempotency-?[Kk]ey["\x27]?\s*\)' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | awk -F: '{s+=$NF} END {print s+0}')"
# 1, 2, 4, 5, 8 (Nest): dto-types HANDLER / PARAM / PROP rows — route, verb, declared return, @HttpCode, @Res, decorator BLOCKS
if command -v python3 >/dev/null 2>&1 && [ -f "$DT" ]; then python3 -I "$DT" --params --decorator-blocks "${ROOTS[@]}" > "$SCAN/hc.tsv" 2> "$SCAN/hc.ledger"; echo "dto-types exit $?"; head -3 "$SCAN/hc.ledger"; else echo 'dto-types NOT-RUN (python3 or validation-boundary-scan absent): HC1/HC2/HC4/HC5/HC8 Nest rows blocked'; : > "$SCAN/hc.tsv"; fi
T="$SCAN/hc.tsv"
awk -F'\t' '$1=="HANDLER" && $7 ~ /post-no-httpcode/ && $7 ~ /action=/ {print "HC1a", $2, $5, $7}' "$T"
awk -F'\t' '$1=="HANDLER" && $4=="POST" && $7 ~ /(^| )res/ && $7 !~ /httpcode=/ && $7 ~ /action=/ {print "HC1b", $2, $5, ($7 ~ /res-no-status/ ? "res-no-status (the reply keeps the POST default 201)" : $7)}' "$T"
awk -F'\t' '$1=="HANDLER" && $7 ~ /204-returns/ {print "HC1c", $2, $5, $7}' "$T"
awk -F'\t' '$1=="HANDLER" && $4 ~ /^(GET|HEAD)$/ && $7 ~ /returns-nullable/ {print "HC2", $2, $5, $6}' "$T"
awk -F'\t' -v W="$UNSAFE" '$1=="HANDLER" && $4 ~ /^(GET|HEAD|ALL)$/ {n=split($5, seg, "/"); for (i=1;i<=n;i++) if (seg[i] ~ "^(" W ")$" || seg[i] ~ "-(" W ")$") {print "HC4", $2, $4, $5; break}}' "$T"
awk -F'\t' '$1=="PARAM" && $3 ~ /(^|>)Body$/ && $11 ~ /^PUT / && ($7=="mapped" || $6 ~ /^(Partial|Update|Patch|Edit)/) {print "HC5", $2, $11, $6, $7}' "$T"
awk -F'\t' '$1=="HANDLER" && $4=="POST" {n=split($5, seg, "/"); for (i=1;i<=n;i++) if (seg[i] ~ /^(bulk|batch)([-_].*)?$|[-_](bulk|batch)$/) {print "HC8", $2, $5; break}}' "$T"
awk -F'\t' '$1=="PROP" && $6 ~ /@ApiPropertyOptional/ && $6 !~ /@(IsOptional|ValidateIf|IsAbsentOr)/ && $6 ~ /@(IsDefined|IsNotEmpty|ArrayMinSize|IsNotEmptyObject)/ {print "HC10-optionality(spec optional, server requires)", $2, $3}' "$T"
# 1 other stacks: 201 sites in files that never set Location (1d); 204 sent with a body (1e)
rg -l0 --pcre2 '\.(?:status|code)\s*\(\s*201\s*\)|\bHttpStatus\.CREATED\b|\bHTTP_201_CREATED\b|status_code\s*=\s*201\b|\bWriteHeader\s*\(\s*http\.StatusCreated\s*\)|\bStatusCode\s*\(\s*201\s*\)' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | xargs -0 -r rg --files-without-match -i --pcre2 '\blocation\b|ResponseEntity\.created\s*\(|CreatedAtAction|CreatedAtRoute|get_success_headers' | L HC1d
rg -n --no-heading --pcre2 '\.(?:status|code)\s*\(\s*204\s*\)\s*\.\s*(?:json|send)\s*\(\s*[^)\s]' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | L HC1e
# 2 hexagonal and other stacks: a use case injected into a controller whose output admits null (2b); a find result returned as-is (2c)
rg -n --no-heading --pcre2 '\bUseCase\s*<[^>\n]*\|\s*(?:null|undefined)\s*>|\bres\.(?:json|send)\s*\(\s*await\s+[\w.]+\.(?:findOne|findUnique|findFirst|findById|findByPk|get)\w*\s*\(|\.orElse\s*\(\s*null\s*\)\s*\)?\s*;|\.filter\([^\n]*\)\.first\(\)' -g '**/*{controller,Controller,views,handlers,routes,router,resource,Resource}*.*' "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | L HC2b
rg -n --no-heading --pcre2 '\breturn\s+(?:await\s+)?this\.\w+(?:\.\w+)*\.(?:findOne|findUnique|findFirst|findById|findByPk|findOneBy)\s*\(' -g '**/*.controller.{ts,js}' -g '**/*Controller.{java,kt}' "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | L HC2c
# 3 method and media negotiation: catch-all parsers, routers with no allowedMethods, any 405/415 at all
rg -n --no-heading --pcre2 '\baddContentTypeParser\s*\(\s*["\x27]\*["\x27]|\bexpress\.(?:json|text|raw)\s*\(\s*\{[^}\n]*\btype\s*:\s*["\x27]\*/\*|["\x27](?:koa-router|@koa/router)["\x27]' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | L HC3
echo "allowedMethods(: $(rg -c --pcre2 '\ballowedMethods\s*\(' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | awk -F: '{s+=$NF} END {print s+0}') · 405/415 emitted or documented: $(rg -c --pcre2 '\b(?:405|415)\b|METHOD_NOT_ALLOWED|UNSUPPORTED_MEDIA_TYPE|MethodNotAllowed|UnsupportedMediaType' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | awk -F: '{s+=$NF} END {print s+0}')"
# 4 other stacks: a GET route literal whose WHOLE segment is an unsafe word (never a substring: B-D11)
rg -n --no-heading --pcre2 '(?:\b(?:app|router|r|api|route|mux|e|g|v1|group)\.(?:get|Get|GET|head|all)\s*\(|@(?:GetMapping|HttpGet)\s*\()\s*["\x27\x60][^"\x27\x60\n]*(?:^|/)(?:cancel|delete|remove|destroy|approve|reject|confirm|unsubscribe|activate|deactivate|enable|disable|reset|sync|run|trigger|retry|send|resend|publish|archive|restore|void|refund|charge|execute)(?:[-_]\w+)?(?:/|$|[?"\x27\x60])' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | L HC4b
rg -n --no-heading --pcre2 '\b(?:re_)?path\s*\(\s*r?["\x27][^"\x27\n]*(?:^|/)(?:'"$UNSAFE"')(?:[-_]\w+)?(?:/|$|["\x27])' -g '*.py' "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | L 'HC4b-django(method unknown: read the view)'   # path() routes every method; a @require_POST view clears it
# 5 PUT that merges (5b); initialisers on Update/Patch DTOs, BV-14 (5c); partial and patch dialects (5d)
rg -n --no-heading -U --pcre2 '\.put\s*\(\s*["\x27][^"\x27\n]+["\x27][^\n]*\n?(?:[^\n]*\n){0,12}?[^\n]*(?:Object\.assign\s*\(\s*\w+\s*,\s*(?:req\.body|body|dto|data)\b|\{\s*\.\.\.\w+\s*,\s*\.\.\.(?:req\.body|body|dto|data)\b)' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | rg --pcre2 'Object\.assign|\.\.\.' | L HC5b
awk -F'\t' '$1=="PROP" && $3 ~ /^[A-Za-z]*(Update|Patch|Edit)[A-Za-z]*\./ && $5 ~ /initialiser\(/ {print "HC5c-dto", $2, $3, $5}' "$T"   # Nest DTOs: a validated field with a default; the rg below covers the rest
rg -l0 --pcre2 '\bclass\s+(?:Update|Patch|Edit)\w*(?:Dto|Input|Body|Request|Command)\b' -g '*.ts' "${X[@]}" "${ROOTS[@]}" | xargs -0 -r rg -H -n --no-heading --pcre2 '^\s+(?:readonly\s+)?\w+[?!]?\s*(?::\s*[^=;\n]+)?\s=\s(?!>)[^;\n]+;' | "${NC[@]}" | L HC5c
rg -n --no-heading --pcre2 '\bpartial\s*=\s*True\b|\bdef\s+update\s*\(|application/merge-patch\+json|application/json-patch\+json|\bfast-json-patch\b|\bapplyPatch\s*\(' -g '*.{py,ts,js,java,kt,go}' "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | L HC5d
# 6 Idempotency-Key HTTP semantics inside the store grep 0 found: key composition, body fingerprint, in-flight state; then the S §4 / HC §6 split by route
rg -l0 --pcre2 '\b(?:class|function|const|def|func)\s+\w*[Ii]dempoten\w*' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | xargs -0 -r rg -H -n --no-heading -i --pcre2 '\b(?:tenant|principal|actor|caller|user_?id|userId|sub)\w*\b[^\n]{0,60}(?:key|token|scope)|\b(?:fingerprint|bodyHash|body_hash|requestHash|request_hash)\b|\b(?:in[-_]?flight|in[-_]?progress|lease|locked_at|OUTCOME_UNKNOWN)\b' | "${NC[@]}" | head -30 | L HC6
rg -l0 --pcre2 '\b(?:class|function|const|def|func)\s+\w*[Ii]dempoten\w*' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | xargs -0 -r rg -l0 -i --pcre2 '(?:headers?|META)\s*(?:\[\s*|\.get\s*\(\s*)["\x27](?:idempotency-key|HTTP_IDEMPOTENCY_KEY)["\x27]|\b(?:get|header|getHeader)\s*\(\s*["\x27]idempotency-key["\x27]|@(?:Headers?|RequestHeader)\s*\(\s*(?:name\s*=\s*)?["\x27]idempotency-key["\x27]' > "$SCAN/hc-idem.l0"   # the absences, in the files that read the request header
xargs -0 -r rg --files-without-match -i --pcre2 '\b(?:tenant\w*|principal\w*|actor\w*|caller\w*|user_?id|user\.id|(?:req|request)\.user|account_?id|org_?id|merchant_?id|sub)\b' < "$SCAN/hc-idem.l0" | L 'HC6-no-principal(the stored key names no caller or tenant: read the key composition)'
xargs -0 -r rg --files-without-match -i --pcre2 '\b(?:fingerprint\w*|body_?hash|request_?hash|payload_?hash|sha256|hashlib|createHash|digest)\b' < "$SCAN/hc-idem.l0" | L 'HC6-no-fingerprint(a replay never compares the body: read the replay branch)'
awk -F'\t' '$1=="HANDLER" && $8 ~ /@Idempotent/ {s = ($5 ~ /(^|\/|-)(pay|payment|payments|charge|charges|refund|refunds|payout|payouts|transfer|transfers|credit|credits|wallet|order|orders|checkout|invoice|invoices|webhook|webhooks|sms|otp|send)([-\/]|$)/) ? "S4" : "HC6"; n[s]++} END {print "HC6-split @Idempotent routes:", n["S4"]+0, "-> security logic-race-scan §4 (money/credit/order/paid-send/webhook);", n["HC6"]+0, "-> HC §6"}' "$T"
# 7 pagination, sites that bypass the kernel: one non-unique sort key with a limit (7a), a limit from input with no bound (7b), cursors (7c), DRF over an unordered queryset (7d)
rg -n --no-heading -U --pcre2 '\b(?:take|limit|first)\s*:\s*(?!1\s*[,}\n])[^,}\n]+,[^;]{0,240}?\borderBy\s*:\s*\{\s*(?:(?!id\s*:)\w+\s*:\s*[^,{}\n]+)\}|\borderBy\s*:\s*\{\s*(?:(?!id\s*:)\w+\s*:\s*[^,{}\n]+)\}[^;]{0,240}?\b(?:take|limit|first)\s*:\s*(?!1\s*[,}\n])|\.orderBy\s*\(\s*["\x27](?![\w]+\.id["\x27]|id["\x27])[\w.]+["\x27]\s*(?:,\s*["\x27](?:ASC|DESC|asc|desc)["\x27])?\s*\)\s*\.\s*(?:take|limit)\s*\(' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | rg --pcre2 'orderBy' | "${NC[@]}" | L HC7a
rg -n --no-heading -i -U --pcre2 '\border\s+by\s+(?![\w"]+\."?id\b|"?id\b)[\w."]+(?:\s+(?:asc|desc))?\s+(?:nulls\s+(?:first|last)\s+)?limit\s+(?!1\b)' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | L HC7a
awk -F'\t' '$1=="PROP" && $3 ~ /\.(limit|take|pageSize|page_size|perPage|per_page|size|first|last|top|count)$/ && $6 !~ /@Max\(/ {print "HC7b(limit-like DTO field, no @Max)", $2, $3, $6}' "$T"
rg -n --no-heading --pcre2 '\b(?:take|limit|perPage|per_page|pageSize|page_size|size)\s*[:=]\s*(?:Number\s*\(\s*|parseInt\s*\(\s*|int\s*\(\s*|\+)?(?:req\.query|request\.query|request\.args|request\.GET|request\.query_params|ctx\.query)(?:\.\w+|\.get\s*\(\s*["\x27]\w+["\x27][^)]*\)|\[["\x27]\w+["\x27]\])' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | L HC7b
rg -n --no-heading --pcre2 '\b(?:take|limit|skip|offset)\s*:\s*(?:q|query)\.\w+\s*[,})]' -g '*.{js,mjs,cjs}' "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | L HC7b
rg -n --no-heading --pcre2 '(?i:cursor)\w*\s*[:=][^\n]*(?:base64|btoa\s*\(|toString\s*\(\s*["\x27]base64)|\b(?:encodeCursor|decodeCursor)\s*\(' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | L HC7c
rg -l0 --pcre2 '\bpagination_class\s*=|\bPaginator\s*\(' -g '*.py' "${X[@]}" "${ROOTS[@]}" | xargs -0 -r rg -H -n --no-heading --pcre2 '\bqueryset\s*=\s*\w+\.objects\.(?:all|filter)\s*\((?![^\n]*\border_by\s*\()' | L HC7d
# 7e files that page a read and never name an order: read each one (the order may sit in the model or a shared helper)
rg -l0 --pcre2 '(?i)\b(?:take|skip|offset)\s*:|\.(?:limit|offset|take|skip)\s*\(|\blimit\s+(?:\$|\?|:|%s|\d)|\bpaginat\w*|\bPaginator\b|\b(?:ListAPIView|ListCreateAPIView|ListModelMixin|ModelViewSet|ReadOnlyModelViewSet)\b|\bPageRequest\.of\s*\(' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | xargs -0 -r rg --files-without-match --pcre2 '(?i)\border_?by\b|\bordering\b|\border\s*[:(]|\bsort\w*\s*[:(.]|\border\s+by\b' | L HC7e
# 8 batch: per-item try/catch in a loop under one status (read only the loops an HC8 route reaches)
rg -n --no-heading -U --pcre2 '\bfor\s*\(\s*(?:const|let)\s+\w+\s+of\s+[^)\n]+\)\s*\{\s*\n?\s*try\s*\{|\bfor\s+\w+\s+in\s+[^:\n]+:\s*\n\s*try\s*:|\bPromise\.allSettled\s*\(' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | rg --pcre2 'for|allSettled' | "${NC[@]}" | L HC8b
# 9 deprecation signalling
rg -n --no-heading --pcre2 '\bdeprecated\s*[:=]\s*(?:true|True)\b|@ApiOperation\s*\(\s*\{[^}\n]*\bdeprecated\b|["\x27](?:Deprecation|Sunset)["\x27]\s*[,:]' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | L HC9
# 10 spec drift: committed specs and their response-object links, generators, CI diff steps (flag present?), runtime fuzzers
rg --files -g '**/{openapi,swagger}*.{json,yaml,yml}' -g '**/*.{openapi,oas}.{json,yaml,yml}' -g '!**/node_modules/**' . | head -20 | L HC10-spec
rg -c --pcre2 '^\s*["\x27]?links["\x27]?\s*:' -g '**/{openapi,swagger}*.{json,yaml,yml}' -g '!**/node_modules/**' . | L HC10-links
rg -n --no-heading --pcre2 '\bSwaggerModule\.createDocument\s*\(|\bOpenApiGeneratorV3\d?\b|\bzod-to-openapi\b|\bdrf_spectacular\b|\bspringdoc\b|\bswaggo/swag\b|\bget_openapi\s*\(|\bfastify-swagger\b|@fastify/swagger\b' "${CODE[@]}" -g '**/package.json' -g '**/{pyproject.toml,requirements*.txt,go.mod,pom.xml,build.gradle*}' "${X[@]}" . | "${NC[@]}" | head -20 | L HC10-gen
rg -n --no-heading --hidden --pcre2 '\boasdiff\b[^\n]*|\bschemathesis\b|\bst\s+run\b|\bprism\s+proxy\b' -g '**/.github/workflows/*.{yml,yaml}' -g '**/.gitlab-ci.yml' -g '**/{Makefile,Justfile,Taskfile.yml,package.json,*.sh,Dockerfile*}' -g '!**/node_modules/**' -g '!**/{.git,.claude}/**' . | awk '{ t = ($0 ~ /oasdiff.*breaking/ && $0 !~ /--fail-on/) ? "  <- NOT-RUN (no --fail-on)" : ""; if ($0 ~ /oasdiff[[:space:]]+changelog/) t = "  <- informational (changelog never fails: not the gate)"; if ($0 ~ /npx @tufin\/oasdiff|npm i(nstall)? .*oasdiff/) t = "  <- NOT-RUN (npm has no oasdiff)"; print $0 t }' | L HC10-ci
# 11 router and framework traps by version: Express 5 route syntax (11a), query-parser reads (11b), path compares in middleware (11c), Fastify hooks and plugins (11d), GraphQL lists and DataLoader (11e), axum 0.7 paths (11f), Express-only imports under the Fastify adapter (11g)
rg -n --no-heading --pcre2 '\.(?:get|post|put|patch|delete|all|use|route)\s*\(\s*["\x27\x60][^"\x27\x60\n]*(?:/:\w+\?|/\*(?![\w{])|/:\w+\()' -g '*.{ts,mts,js,mjs,cjs}' "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | L HC11a
rg -n --no-heading --pcre2 '\breq\.query\.\w+\.\w+|\breq\.query\[[^\]\n]+\]\.\w+|\breq\.query\.\w+\s*=(?!=)|\breq\.query\s*=(?!=)' -g '*.{ts,mts,js,mjs,cjs}' "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | L HC11b
rg -n --no-heading --pcre2 '\breq\.(?:path|url|originalUrl)\s*===?\s*["\x27]|\breq\.(?:path|url|originalUrl)\.startsWith\s*\(' -g '*.{ts,mts,js,mjs,cjs}' "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | L HC11c
rg -n --no-heading -U --pcre2 '\baddHook\s*\(\s*["\x27]onRequest["\x27](?:(?!\baddHook\b)[\s\S]){0,800}?\b(?:request|req)\.body\b' -g '*.{ts,mts,js,mjs,cjs}' "${X[@]}" "${ROOTS[@]}" | rg --pcre2 'addHook|\.body\b' | L HC11d
rg -l0 --pcre2 '\b(?:export\s+default\s+)?(?:async\s+)?function\s*\w*\s*\(\s*(?:fastify|instance|app|server)\s*[:,)]' -g '*.{ts,mts,js,mjs,cjs}' "${X[@]}" "${ROOTS[@]}" | xargs -0 -r rg -l0 --pcre2 '\.addHook\s*\(|\.setErrorHandler\s*\(' | xargs -0 -r rg --files-without-match --pcre2 '\bfastify-plugin\b|\bfp\s*\(' | L HC11d-nofp
{ rg -n --no-heading --pcre2 '\[\w+!\]!' -g '*.{graphql,gql}' "${X[@]}" "${ROOTS[@]}"; rg -l0 --pcre2 '\btypeDefs\b|\bbuildSchema\s*\(|\bmakeExecutableSchema\s*\(' -g '*.{ts,js,mjs}' "${X[@]}" "${ROOTS[@]}" | xargs -0 -r rg -H -n --no-heading --pcre2 '\[\w+!\]!'; } | head -20 | L HC11e
rg -n --no-heading --pcre2 '^(?:export\s+)?(?:const|let|var)\s+\w+\s*=\s*new\s+DataLoader\s*(?:<[^\n]*?>)?\s*\(' -g '*.{ts,mts,js,mjs,cjs}' "${X[@]}" "${ROOTS[@]}" | L HC11e
rg -n --no-heading --pcre2 '\.route\s*\(\s*"[^"\n]*/:\w+' -g '*.rs' "${X[@]}" "${ROOTS[@]}" | L HC11f
for r in "${ROOTS[@]}"; do rg -q --pcre2 '\bFastifyAdapter\b' -g '*.ts' "${X[@]}" "$r" && rg -n --no-heading --pcre2 "from\s+[\"\x27](?:@nestjs/platform-express|express|body-parser|multer)[\"\x27]" -g '*.ts' "${X[@]}" "$r" | "${NC[@]}" | L HC11g; done   # per root: an Express app beside a Fastify one is not a trap
# 12 outbound responses: Go bodies never closed (12a), Python streams outside a with block (12b), the redirect setting (12c-setting), POST callers with default redirects (12c)
rg -l0 --pcre2 '"net/http"' -g '*.go' "${X[@]}" "${ROOTS[@]}" | xargs -0 -r rg -l0 --pcre2 '\b(?:resp|res|response|rsp|r)\w*\s*,\s*\w+\s*:?=\s*[\w.]+\.(?:Do|Get|Post|PostForm|Head)\s*\(' | xargs -0 -r rg --files-without-match --pcre2 '\.Body\.Close\s*\(\s*\)' | L HC12a
rg -n --no-heading --pcre2 '^(?!\s*(?:with|async\s+with)\b)[^\n]*\bstream\s*=\s*True\b' -g '*.py' "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | L HC12b
rg -n --no-heading --pcre2 '\bredirect\s*:\s*["\x27](?:manual|error|follow)["\x27]|\bmaxRedirects\s*:|\bbeforeRedirect\b|\bfollow_redirects\s*=|\ballow_redirects\s*=' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | L HC12c-setting
rg -l0 --pcre2 '\bfetch\s*\(|\baxios(?:\.(?:post|request|create))?\s*\(|\bgot(?:\.post)?\s*\(|\bundici\.request\s*\(|\brequests\.(?:post|request)\s*\(|\bhttpx\.(?:post|Client|AsyncClient)\b' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | xargs -0 -r rg -l0 -i --pcre2 '\bmethod\s*[:=]\s*["\x27]post["\x27]|\b(?:axios|got|requests|httpx|client)\.post\s*\(' | xargs -0 -r rg --files-without-match --pcre2 '\bredirect\s*:\s*["\x27](?:manual|error)["\x27]|\bmaxRedirects\s*:\s*0\b|\bbeforeRedirect\b|\ballow_redirects\s*=\s*False|\bfollow_redirects\s*=\s*False' | L HC12c
# 13 multipart: a file callback reading fields (13a), part loops and field reads (13b), stream-to-storage completion (13c)
rg -n --no-heading -U --pcre2 '\b(?:fileFilter|destination|filename)\s*[:(][^}]{0,400}?\breq\.body\.\w+' -g '*.{ts,mts,js,mjs,cjs}' "${X[@]}" "${ROOTS[@]}" | rg --pcre2 'req\.body' | "${NC[@]}" | L HC13a
rg -l0 --pcre2 '\b(?:request|req)\.(?:file|parts|files)\s*\(' -g '*.{ts,mts,js,mjs,cjs}' "${X[@]}" "${ROOTS[@]}" | xargs -0 -r rg -H -n --no-heading --pcre2 '\b(?:request|req)\.(?:file|parts|files)\s*\(|\.fields\.\w+|\bpart\.(?:type|fieldname)\b' | L HC13b
rg -n --no-heading -U --pcre2 '\bfinally\s*\{[^}]{0,300}?\b[Cc]omplete[Mm]ultipart[Uu]pload|\bUpload-Offset\b|\bnew\s+Upload\s*\(\s*\{' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | rg --pcre2 'Complete|Upload' | "${NC[@]}" | L HC13c
}
scan > "$SCAN/http-contract-scan.txt" 2> "$SCAN/http-contract-scan.err"
awk -v cap="${CAP:-40}" -v full="$SCAN/http-contract-scan.txt" '
  { n[$1]++; if (n[$1] <= cap) print; else more[$1]++ }
  END { for (k in more) print k " ... " more[k] " more: grep \"^" k " \" " full }' "$SCAN/http-contract-scan.txt"
none=''; for l in HC1a HC1b HC1c HC1d HC1e HC2 HC2b HC2c HC3 HC4 HC4b HC5 HC5b HC5c HC5d HC6 HC7a HC7b HC7c HC7d HC7e HC8 HC8b HC9 HC10-spec HC10-ci HC10-optionality HC11a HC11b HC11c HC11d HC11d-nofp HC11e HC11f HC11g HC12a HC12b HC12c HC13a HC13b HC13c; do grep -q "^$l" "$SCAN/http-contract-scan.txt" || none="$none $l"; done
echo "searched, no hit:${none:- none}"
if [ -s "$SCAN/http-contract-scan.err" ]; then echo 'NOT-RUN: a search failed; treat its label as not looked at:'; head -5 "$SCAN/http-contract-scan.err"; exit 1; fi
exit 0
