#!/usr/bin/env bash
# validation-boundary-scan.sh — request values that reach a handler unchecked or changed
# Usage: bash validation-boundary-scan.sh [root ...]      run from the repository root; default root: .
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
SCAN="${SCAN:-$(mktemp -d "${TMPDIR:-/tmp}/validation-boundary-scan.XXXXXX")}"; mkdir -p "$SCAN"
VB="$HERE"
scan() {
CODE=(-g '*.{ts,mts,cts,js,mjs,cjs,py,java,kt,cs,go,php,rb}')
X=(-g '!**/node_modules/**' -g '!**/vendor/**' -g '!**/{dist,build,out,target,coverage,.next,.venv,generated,__generated__}/**'
   -g '!**/{test,tests,__tests__,spec,specs,e2e,fixtures,__fixtures__,mocks,__mocks__,testdata}/**'
   -g '!**/*.{spec,test,e2e-spec,stories}.*' -g '!**/test_*.py' -g '!**/*_test.go' -g '!**/*.d.ts' -g '!**/*.min.*'
   -g '!**/{migrations,migration,db/migrate,seeders,seeds}/**' -g '!**/{locales,locale,i18n,translations}/**'
   -g '!**/{openapi,swagger}*.{json,yaml,yml}' -g '!**/{docs,ai,.claude}/**')
NC=(rg -v --pcre2 '^[^:]+:\d+:\s*(?://|/\*|\*(?:\s|/|$)|#(?!\[))')   # drops comment-only lines (doctrine comments were 7 of 106 @ValidateNested hits)
# F1 validator, framework and binder versions — ranges from manifests, exact from lockfiles (gate 3; V357)
rg -n --no-heading --pcre2 '"(@nestjs/(?:common|core|platform-fastify|platform-express|microservices|websockets)|class-validator|class-transformer|zod|joi|yup|valibot|ajv|fastify|@fastify/ajv-compiler|express|nestjs-i18n|nestjs-zod)"\s*:\s*"[^"]+"' -g '**/package.json' -g '!**/node_modules/**' . | L F1
rg -n --no-heading --pcre2 '"node_modules/(?:@nestjs/common|class-validator|class-transformer|zod|fastify|@fastify/ajv-compiler)":\s*\{|^\s*["\x27]?/?(?:@nestjs/common|class-validator|class-transformer|zod|fastify)@\d[\w.-]*' -g '**/{package-lock.json,pnpm-lock.yaml,yarn.lock}' -g '!**/node_modules/**' . | L F1
rg -n --no-heading -i --pcre2 '^\s*["\x27]?(pydantic|pydantic-settings|djangorestframework|django|fastapi|marshmallow)\b\s*[=<>~!^]|\b(jackson-databind|spring-boot-starter-(?:web|validation))\b|github\.com/(gin-gonic/gin|labstack/echo/v4|go-playground/validator/v10)\s+v|"laravel/framework"\s*:|<PackageReference Include="(FluentValidation[\w.]*)"' -g '**/{pyproject.toml,requirements*.txt,Pipfile,poetry.lock,pom.xml,build.gradle*,go.mod,composer.json,*.csproj}' -g '!**/node_modules/**' . | L F1
# 0 THE WIRING — every pipe and its options, quoted; the bootstrap that registers it; transports that bypass it. Every later § reads this first (P5)
rg -n --no-heading -U --pcre2 '\bnew\s+\w*ValidationPipe\s*\((?:[^()]|\((?:[^()]|\([^()]*\))*\))*\)|\bclass\s+\w+\s+extends\s+\w*ValidationPipe\b|\bAPP_PIPE\b|\buseGlobalPipes\s*\(|@UsePipes\s*\(|\bStandardSchemaValidationPipe\b|\bZodValidationPipe\b|\bconnectMicroservice\s*\(|\binheritAppConfig\b|@WebSocketGateway\s*\(' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | L 0
rg -n --no-heading --pcre2 '\bajv\s*:\s*\{|\bcustomOptions\s*:|\bnew\s+Ajv\s*\(|\b(?:removeAdditional|coerceTypes)\s*:|\bsetValidatorCompiler\s*\(|\b(?:celebrate|validateRequest|zValidator|validator)\s*\(\s*\{|\bmodel_config\s*=|\bclass\s+Config\s*:|\bextra\s*=\s*["\x27](?:forbid|ignore|allow)|\bpartial\s*=\s*True\b|\[ApiController\]|\bJsonSerializerOptions\b|\bUnmappedMemberHandling\b|\bNumberHandling\b|\bInvalidModelStateResponseFactory\b|\b(?:FAIL_ON_UNKNOWN_PROPERTIES|ACCEPT_FLOAT_AS_INT|FAIL_ON_NULL_FOR_PRIMITIVES)\b|\.(?:ShouldBind\w*|Bind\w*)\s*\(|\bDisallowUnknownFields\s*\(' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | L 0
rg -n --no-heading --pcre2 'spring\.jackson\.(?:deserialization|mapper)\.[\w.-]+\s*[:=]|^\s*(?:deserialization|mapper)\s*:' -g '**/application*.{yml,yaml,properties}' -g '!**/node_modules/**' -g '!**/{test,tests}/**' . | L 0
# 1, 2, 5, 7, 9 the param types and decorator blocks: dto-types.py resolves every @Body/@Query/@Param type through imports, barrels and tsconfig paths, and reads decorator BLOCKS (never -A<n> | rg -v)
command -v python3 >/dev/null 2>&1 || echo "python3 absent: dto-types.py (VB1, VB2, VB5, VB7, VB9, VB8-custom) did not run" >&2
python3 -I "$VB/dto-types.py" --params --decorator-blocks --enums --flagged "${ROOTS[@]}" > "$SCAN/vb.tsv" 2> "$SCAN/vb.ledger"; echo "dto-types exit $?"; cat "$SCAN/vb.ledger"
T="$SCAN/vb.tsv"   # the § work lists: 1 bodies/queries the pipe cannot see · 2 nested, both directions · 5 optional-admits-null on Update/Patch DTOs first · 7 named primitives with no pipe · 9 arrays
awk -F'\t' '$1=="PARAM" && $3!="Param" && $4=="-" && $7 !~ /^custom-pipe/ {print "VB1", $2, $3, $6, $7, $8}' "$T"
awk -F'\t' '$1=="PARAM" && $7=="custom-pipe(none)" {print "VB8-custom", $2, $3, $6}' "$T"   # a createParamDecorator over req.body/query with no pipe; custom-pipe(<Pipe>) rows are one wiring read each (the ledger's `custom param decorator` lines)
awk -F'\t' '$1=="PROP" && $5 ~ /validate-nested-no-type|type-no-validate-nested/ {print "VB2", $2, $3, $5}' "$T"
awk -F'\t' '$1=="PROP" && $5 ~ /optional-admits-null/ {n++; if ($3 ~ /^[A-Za-z]*(Update|Patch|Edit|Change|Rename|Set)[A-Za-z]*\./) {u++; print "VB5", $2, $3, $4}} END {print "VB5 optional-admits-null:", n+0, "props;", u+0, "on Update/Patch DTOs (listed)"}' "$T"
awk -F'\t' '$1=="PARAM" && $4!="-" && $7 ~ /primitive|union/ && $10=="-" {if ($3=="Param" && $6=="string") p++; else print "VB7", $2, $3, $4, $6} END {print "VB7 named path params typed string with no pipe:", p+0, "(a path segment is always a string: read only for a format the column needs)"}' "$T"
awk -F'\t' '$1=="PROP" && $5 ~ /no-each|array-no-max/ {print "VB9", $2, $3, $5}' "$T"
awk -F'\t' '$1=="ENUM" && $4=="numeric" {print "VB4-enum", $2, $3}' "$T"
# 2 (Spring) a nested DTO field or List element with no @Valid on the line above; the @RequestBody with no @Valid
rg -n --no-heading -U --pcre2 '^(?![ \t]*@Valid\b)[^\n]*\n[ \t]*(?:private|protected|public)?\s*(?:final\s+)?(?:List|Set|Collection)<(?!@Valid\b)[A-Z]\w*(?:Dto|Request|Command|Input|Item|Line)>\s+\w+\s*[;=]|@RequestBody\s+(?!@Valid\b|@Validated\b)(?:final\s+)?[A-Z]\w*\s+\w+' -g '*.{java,kt}' "${X[@]}" "${ROOTS[@]}" | rg --pcre2 '\bList<|\bSet<|\bCollection<|@RequestBody' | L 2
# 3 conversion before validation; the copy the handler receives
rg -n --no-heading --pcre2 '\benableImplicitConversion\s*:\s*true\b|@Type\s*\(\s*\(\)\s*=>\s*(?:Boolean|Date)\s*\)|\btransform\s*:\s*false\b' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | L 3
echo "3 @Type(() => Number) fields: $(rg -c --no-heading --pcre2 '@Type\s*\(\s*\(\)\s*=>\s*Number\s*\)' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | awk -F: '{s+=$NF} END {print s+0}')   (read only beside an empty-string-sensitive bound: Number(\"\") is 0)"
# 4 coercion per validator and in env loaders (4a schema coercion, 4b hand parses of request values, 4c binder tags, 4d env parses)
rg -n --no-heading --pcre2 '\bz\.coerce\.(?:boolean|number|bigint|date|string)\s*\(|\bcoerceTypes\s*:|\bconvert\s*:\s*true\b|\bJoi\.boolean\(\)\.truthy\(|\bstringbool\s*\(' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | L 4a
rg -n --no-heading --pcre2 '\b(?:parseInt|parseFloat|Number|Boolean)\s*\(\s*(?:req|request|ctx\.request|c\.req)\.(?:query|params|body|headers)\b|!!\s*(?:req|request)\.(?:query|body)\.' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | L 4b
rg -n --no-heading --pcre2 '^\s+\w+\s+(?:u?int(?:8|16|32|64)?|float(?:32|64)|bool)\s+`[^`\n]*binding:"[^"\n]*\brequired\b' -g '*.go' "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | L 4c
rg -n --no-heading --pcre2 '\bbool\s*\(\s*os\.(?:getenv|environ)|!!\s*process\.env\.|\bprocess\.env\.\w+\s*===?\s*["\x27](?:true|false|1|0)["\x27]|\b(?:parseInt|Number)\s*\(\s*process\.env\.|\bif\s*\(\s*process\.env\.\w+\s*\)' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | L 4d
# 5 the join dto-types does NOT do: column nullability (5a) and the use-case guard that lets null through (5b); pydantic Optional with no default, Spring required=false (5c)
echo "5a entity files (join each VB5 field to its column): $(rg -l --pcre2 '@Entity\s*\(|^model\s+\w+\s*\{|\bclass\s+\w+\s*\(\s*(?:models\.Model|Base|DeclarativeBase|SQLModel)\b' -g '*.{ts,prisma,py}' "${X[@]}" "${ROOTS[@]}" | wc -l | tr -d " ")"
echo "5b guards that let null through: $(rg -n --no-heading --pcre2 '\b(?:dto|data|input|body|cmd|command|patch|payload)\.\w+\s*!==?\s*undefined\b' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | wc -l | tr -d " ")"
rg -n --no-heading --pcre2 '^\s+\w+\s*:\s*(?:Optional\[[^\]\n]+\]|[\w.\[\]]+\s*\|\s*None)\s*$|@RequestBody\s*\(\s*required\s*=\s*false\s*\)' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | L 5c
# 6 unknown-key policy outside the Nest pipe (6a schema-level, 6b Fastify route schemas, 6c Go request-body decoders with no DisallowUnknownFields — a provider-response decoder is a tolerant reader, 6d echo Bind, 6e Laravel all() beside a FormRequest)
rg -n --no-heading --pcre2 '\.(?:passthrough|strict|strip|nonstrict)\s*\(\s*\)|\b(?:looseObject|strictObject)\s*\(|\ballowUnknown\s*:|\.unknown\s*\(\s*(?:true)?\s*\)|\bnoUnknown\s*\(|@JsonIgnoreProperties\s*\(\s*ignoreUnknown\s*=\s*true' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | L 6a
rg -l0 --pcre2 '\b(?:body|querystring|params)\s*:\s*\{\s*(?:\$ref|type)\b|\bschema\s*:\s*\{\s*(?:body|querystring)\b' -g '*.{ts,js,mjs,cjs}' "${X[@]}" "${ROOTS[@]}" | xargs -0 -r rg -H -c --pcre2 '\badditionalProperties\s*:\s*false' | L 6b
rg -l0 --pcre2 '\bjson\.NewDecoder\s*\(\s*(?:(?:http\.MaxBytesReader|io\.LimitReader)\s*\(\s*(?:\w+\s*,\s*)?)?(?:r|req|request|c\.Request|c\.Request\(\)|ctx\.Request\(\))\.Body\b' -g '*.go' "${X[@]}" "${ROOTS[@]}" | xargs -0 -r rg --files-without-match --pcre2 '\bDisallowUnknownFields\s*\(' | L 6c
rg -n --no-heading --pcre2 '\bc\.Bind\s*\(' -g '*.go' "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | L 6d
rg -l0 --pcre2 '\bextends\s+FormRequest\b|\b\w+Request\s+\$request\b' -g '*.php' "${X[@]}" "${ROOTS[@]}" | xargs -0 -r rg -H -n --no-heading --pcre2 '\$request->(?:all|input)\s*\(\s*\)' | "${NC[@]}" | L 6e
# 8 contexts the global pipe never reaches: custom param decorators (8a; dto-types already followed every one used on a param: VB8-custom above), Nest 12 schema bodies (8b), raw adapter routes (8c), gateway and consumer files that take messages with no pipe (8d)
rg -n --no-heading --pcre2 '\bcreateParamDecorator\s*\(|\bvalidateCustomDecorators\b|@(?:Body|Query|Param)\s*\(\s*\{\s*schema\b|\bgetHttpAdapter\s*\(\s*\)\s*\.\s*(?:get|post|put|patch|delete|all)\s*\(|\b(?:getInstance|getHttpAdapter\(\)\.getInstance)\s*\(\s*\)\s*\.\s*(?:get|post|put|patch|delete|route)\s*\(' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | L 8
rg -l0 --pcre2 '@SubscribeMessage\s*\(|@(?:MessagePattern|EventPattern)\s*\(' -g '*.ts' "${X[@]}" "${ROOTS[@]}" | xargs -0 -r rg --files-without-match --pcre2 '@UsePipes\s*\(|\bValidationPipe\b' | L 8d
# 9 validation groups that skip un-grouped validators (arrays: the VB9 list above)
rg -n --no-heading --pcre2 '@\w+\s*\([^\n]*\bgroups\s*:\s*\[|\bvalidat(?:e|eSync|eOrReject|orOptions)\b[^\n]*\bgroups\s*:|\b(?:always|strictGroups)\s*:\s*true\b' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | L 9
}
L() { sed "s/^/$1 /"; }
scan 2> "$SCAN/validation-boundary-scan.err" | sed -E 's/^([0-9][0-9a-z]*|[FR]|F[0-9]) /VB\1 /' > "$SCAN/validation-boundary-scan.txt"
awk -v cap="${CAP:-40}" -v full="$SCAN/validation-boundary-scan.txt" '
  { n[$1]++; if (n[$1] <= cap) print; else more[$1]++ }
  END { for (k in more) print k " ... " more[k] " more: grep \"^" k " \" " full }' "$SCAN/validation-boundary-scan.txt"
none=''; for l in VB0 VB1 VB2 VB3 VB4a VB4b VB4c VB4d VB5 VB5c VB6a VB6b VB6c VB6d VB6e VB7 VB8-custom VB8 VB8d VB9; do grep -q "^$l" "$SCAN/validation-boundary-scan.txt" || none="$none $l"; done
echo "searched, no hit:${none:- none}"
if [ -s "$SCAN/validation-boundary-scan.err" ]; then echo 'NOT-RUN: a search failed; treat its label as not looked at:'; head -5 "$SCAN/validation-boundary-scan.err"; exit 1; fi
exit 0
