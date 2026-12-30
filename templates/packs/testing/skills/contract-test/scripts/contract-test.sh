#!/usr/bin/env bash
# contract-test: prints candidate lines, group by group. A hit is a line to read, never a finding.
# Usage: bash contract-test.sh [root]    (default: the current directory)
# Last lines: the groups that ran and found nothing, then any NOT-RUN lane. NOT-RUN was not searched.
# Windows (Git Bash): Python ends its lines with CRLF, and `python3` is often the shop's empty stub beside a real `python`.
[[ ! ${OSTYPE:-} =~ ^(msys|cygwin) ]] || python3() {
  local p; p=$(type -P python3) || p=""
  case "$p" in "" | */WindowsApps/*) p=python ;; esac
  PYTHONUTF8=1 "$p" "$@" | tr -d '\r'; return "${PIPESTATUS[0]}"
}
cd "${1:-.}" || exit 2
command -v rg >/dev/null 2>&1 || { echo "NOT-RUN: every group. ripgrep (rg) is not installed; search by hand from the skill page."; exit 3; }
echo x | command rg -q --pcre2 x 2>/dev/null || { echo "NOT-RUN: every group. This rg has no PCRE2 support; search by hand from the skill page."; exit 3; }
_nr="$(mktemp "${TMPDIR:-/tmp}/not-run.XXXXXX")"; _g=setup; _np=""
command -v python3 >/dev/null 2>&1 || { echo "NOT-RUN: the groups that need python3 (2)" >> "$_nr"; _np=" 2 "; python3() { cat >/dev/null 2>&1 </dev/null; return 127; }; }
h() { _g="$1"; printf '\n== %s  %s\n' "$1" "$2"; }
rg() { command rg "$@"; local r=$?; [ "$r" -ne 2 ] || echo "NOT-RUN: group $_g (rg failed; its error is above, and any hits are partial)" >> "$_nr"; return "$r"; }

{
V=(-g '!**/node_modules/**' -g '!**/vendor/**' -g '!**/dist/**' -g '!**/build/**' -g '!**/target/**' -g '!**/.venv/**')
T=(-g '**/*.{test,spec,e2e-spec,int-spec}.{js,jsx,ts,tsx,mjs,cjs}' -g '**/{test,tests,__tests__,e2e,__mocks__,mocks}/**/*.{js,jsx,ts,tsx,mjs,cjs,py,json}' -g '**/*.{test-data,fixture,fixtures,handlers}.{ts,tsx,js}'
   -g '**/{test_*,*_test,conftest}.py' -g '**/*_test.go' -g '**/src/test/**/*.{java,kt,json}' -g '**/{cassettes,__recordings__,recordings}/**')
# 0. Contract tooling in manifests (0a), committed pact files (0b), a broker / can-i-deploy step in CI (0c). All empty: no
#    consumer contract exists, and lane 2 is the only wire check.
h 0a 'contract tools in the manifests'
rg -n --pcre2 '"@pact-foundation/pact[\w-]*"|\bpact-python\b|au\.com\.dius\.pact|pact-foundation/pact-go|spring-cloud-(?:starter-)?contract|\bspecmatic\b|\bschemathesis\b|"dredd"|"@stoplight/prism-cli"|"jest-openapi"|"openapi-response-validator"' -g '**/{package.json,pyproject.toml,requirements*.txt,pom.xml,build.gradle*,go.mod,Gemfile,composer.json}' "${V[@]}" .
h 0b 'committed pact files'
rg --files -g '**/pacts/*.json' -g '**/*.pact.json' "${V[@]}" .
h 0c 'broker or can-i-deploy in CI'
rg -n --hidden --pcre2 '\bcan-i-deploy\b|\bpact-broker\b|\bpactflow\b|PACT_BROKER_\w+' -g '.github/workflows/*.{yml,yaml}' -g '**/.gitlab-ci.yml' -g '**/Jenkinsfile' -g '**/package.json' "${V[@]}" .
# 1. Consumer call sites: shipped files that call an HTTP API (the interactions a contract would hold: cite each).
h 1 'shipped files that call an HTTP API (count)'
rg -l --pcre2 '\baxios\.create\(|\b(?:ky|got)\.(?:create|extend)\(|\bthis\.(?:http|httpClient|httpService|client|apiClient)\w*\.(?:get|post|put|patch|delete|request)\(|\bfetch\(\s*(?:`\$\{|\w*(?:BASE|[Bb]ase)_?(?:URL|Url))|\brequests\.(?:Session|get|post|put|patch|delete)\(|\bhttpx\.(?:Async)?Client\(|\bRestTemplate\b|\bWebClient\.(?:create|builder)\(|@FeignClient\b|\bhttp\.NewRequest(?:WithContext)?\(' -g '!**/{test,tests,__tests__,e2e,__mocks__,mocks,fixtures}/**' -g '!**/*.{test,spec,e2e-spec,stories,test-data,fixture}.*' -g '!**/*.d.ts' "${V[@]}" . | wc -l
# 2. Recorded-response lane: test files that stand in for a provider: MSW handlers, nock, responses / respx, WireMock,
#    httptest servers, recorded cassettes: each marked SCHEMA-CHECKED when the file (or a helper it imports by name)
#    parses the canned body through a schema, else UNCHECKED: a canned body that drifts from the provider stays green.
h 2 'recorded responses: SCHEMA-CHECKED or UNCHECKED'
rg --files "${T[@]}" "${V[@]}" . | python3 -c '
import collections, os, re, sys
STAND = re.compile(r"\bhttp\.(?:get|post|put|patch|delete|all)\(\s*[\x27\"`]|\brest\.(?:get|post|put|patch|delete)\(|\bsetupServer\(|\bnock\(|\bresponses\.(?:add|get|post)\(|\brespx\.(?:get|post|route)\(|\bWireMock\b|\bstubFor\(|\bhttptest\.NewServer\(|\bPolly\b|\bvcr\.use_cassette\b|@pytest\.mark\.vcr\b")
SC = re.compile(r"\b\w+(?:Schema|Codec|Validator)\.(?:parse|safeParse|decode|validate|assert)\(|toMatchSchema\(|toSatisfyApiSpec\(|toSatisfySchemaInApiSpec\(|\bajv\b|jsonschema\.validate\(|\bmodel_validate(?:_json)?\(|\bparse_obj_as\(|\bTypeAdapter\(")
IS_T = re.compile(r"\.(?:test|spec|e2e-spec|int-spec)\.|(?:^|/)test_[^/]*\.py$|_test\.(?:go|py)$")
files = [l.strip() for l in sys.stdin if l.strip() and not l.strip().endswith(".json")]; src = {f: open(f, errors="replace").read() for f in files}
helpers = [f for f in files if not IS_T.search(f)]
top = lambda f: "/".join(f.split("/")[:3])        # a helper is matched only inside its own app or package
stand_h = {(top(f), re.sub(r"\.[^./]+$", "", os.path.basename(f))) for f in helpers if STAND.search(src[f])}
fns = set()                                       # helper functions that parse a canned body through a schema (`wire(schema, x)`)
for f in helpers:
    for name, body in re.findall(r"export\s+(?:const|function)\s+(\w+)([^\n]*(?:\n(?!export)[^\n]*){0,12})", src[f]):
        if re.search(r"\b(?:ZodType|Schema|schema)\b", body) and re.search(r"\.(?:parse|safeParse)\(|\b(?:sampleOf|completeTo)\(", body): fns.add(name)
CALL = re.compile(r"\b(?:%s)\(" % "|".join(map(re.escape, sorted(fns)))) if fns else None
rows = collections.Counter()
for f in files:
    if not IS_T.search(f): continue
    s = src[f]; via = [h for t, h in stand_h if t == top(f) and re.search(r"[\x27\"/]%s[\x27\"]" % re.escape(h), s)]
    if not (STAND.search(s) or via): continue
    ok = bool(SC.search(s) or (CALL and CALL.search(s))); rows[ok] += 1
    print("%s %s%s" % ("SCHEMA-CHECKED" if ok else "UNCHECKED     ", f, "  (via %s)" % ",".join(sorted(via)) if via else ""))
print("recorded-response test files: %d schema-checked · %d unchecked · schema helpers: %s" % (rows[True], rows[False], ",".join(sorted(fns)) or "-"))'
h 2b 'shipped files that parse a response through a schema'
rg -l --pcre2 '\bschema\s*:\s*\w+(?:Schema|Codec)\b|\b\w+(?:Schema|Codec)\.(?:parse|safeParse)\(\s*(?:await\s+)?\w*(?:res|response|body|json|data)\w*\b' -g '!**/{test,tests,__tests__,e2e,__mocks__,mocks,fixtures}/**' -g '!**/*.{test,spec,e2e-spec,stories,test-data,fixture}.*' "${V[@]}" . | wc -l | sed 's/^ */shipped files that parse a response through a schema (the consumer-side wire check a canned body also meets): /'
} | awk -v np="$_np" 'function e(){if(t!=""&&!index(np," " id " "))z=z" "id} /^== /{e(); t=$0; id=$2; next} $0==""{next} {if(t!=""){print "\n" t; t=""} print} END{e(); print "\nRan, no hits:" (z==""?" none":z)}'
sort -u "$_nr"; rm -f "$_nr"
