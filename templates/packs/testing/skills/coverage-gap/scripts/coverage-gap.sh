#!/usr/bin/env bash
# coverage-gap: prints candidate lines, group by group. A hit is a line to read, never a finding.
# Usage: bash coverage-gap.sh [root]    (default: the current directory)
#        MODE=diff (default) or whole-repo. REPORT=<merged coverage report>. BASE_REF=<ref> (default origin/main).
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
command -v python3 >/dev/null 2>&1 || { echo "NOT-RUN: the groups that need python3 (1c, 2, 5, sweeps, 3, 4)" >> "$_nr"; _np=" 1c 2 5 sweeps 3 4 "; python3() { cat >/dev/null 2>&1 </dev/null; return 127; }; }
h() { _g="$1"; printf '\n== %s  %s\n' "$1" "$2"; }
rg() { command rg "$@"; local r=$?; [ "$r" -ne 2 ] || echo "NOT-RUN: group $_g (rg failed; its error is above, and any hits are partial)" >> "$_nr"; return "$r"; }

{
MODE=${MODE:-diff}; REPORT=${REPORT:-}                      # MODE=diff|whole-repo; REPORT=the merged coverage report, when one exists
BASE=$(git merge-base HEAD "${BASE_REF:-origin/main}" 2>/dev/null); W=$(mktemp -d "${TMPDIR:-/tmp}/coverage-gap.XXXXXX")
X=(-g '!**/node_modules/**' -g '!**/vendor/**' -g '!**/dist/**' -g '!**/build/**' -g '!**/target/**' -g '!**/.venv/**' -g '!**/coverage/**'
   -g '!**/{test,tests,__tests__,spec,e2e,testdata,fixtures,__fixtures__,mocks,__mocks__,migrations,generated,__generated__,scripts}/**'
   -g '!**/*.{spec,test,e2e-spec,stories,d}.*' -g '!**/{test_*,*_test,conftest}.*' -g '!**/*{Test,Tests,IT}.{java,kt,cs,php}' -g '!**/*_spec.rb'
   -g '!**/*.{md,mdx,json,yml,yaml,toml,lock,snap,sql,map,svg,css,html}' -g '!ai/**' -g '!docs/**' -g '!**/{locales,i18n}/**')
T=(-g '**/{test,tests,__tests__,spec,e2e}/**' -g '*.{test,spec,e2e-spec}.*' -g 'test_*.py' -g '*_test.{go,py}' -g '*_spec.rb'
   -g '*{Test,Tests,IT}.{java,kt,cs,php}' -g '!**/node_modules/**' -g '!**/vendor/**' -g '!**/*.{md,json,snap}')
printf 'source files %s · test files %s · base %s\n' "$(rg --files "${X[@]}" . | wc -l)" "$(rg --files "${T[@]}" . | wc -l)" "${BASE:-none}"
# 0. Context: runner and coverage configs (0a); the coverage scope each sets: no include / collectCoverageFrom / source /
#    -coverpkg means "imported files only", the MC-4 blind spot (0b); reports already on disk (0c).
echo '== 0'; rg --files -g '**/{jest,vitest,playwright,cypress,karma}*.config.*' -g '**/{pytest.ini,pyproject.toml,setup.cfg,tox.ini,.coveragerc,codecov.yml,.codecov.yml,sonar-project.properties,.simplecov,phpunit.xml*,build.gradle*,pom.xml}' -g '!**/node_modules/**' .
rg -n --pcre2 '\bcollectCoverageFrom\b|\bcoverage\s*:\s*\{|\binclude\s*:\s*\[|^\s*source\s*=|--cov(?:=\S+)?\b|-coverpkg|\bcoveragePathIgnorePatterns\b|^\s*omit\s*=|\bcoverageThreshold\b|\bfail_under\b|jacoco|kover|coverlet|SimpleCov' -g '**/{jest,vitest}*.config.*' -g '**/{pyproject.toml,setup.cfg,.coveragerc,tox.ini,pytest.ini,package.json,Makefile,build.gradle*,pom.xml,.simplecov}' -g '!**/node_modules/**' .
rg --files -g '**/{lcov.info,*.lcov,coverage.xml,cobertura*.xml,jacoco*.xml,clover.xml,cover.out,coverage.out}' -g '!**/node_modules/**' .
if [ "$MODE" = diff ]; then
# 1a. Changed lines, parsed safely: a deletion-only hunk emits nothing, a deleted file is skipped, a name with a space
#     keeps it, and forced a/ b/ prefixes beat a user's diff.noprefix / mnemonicPrefix. 1b. Changed source lines only.
git -c core.quotePath=false diff -U0 --no-color --no-ext-diff --src-prefix=a/ --dst-prefix=b/ "$BASE"...HEAD | awk '
/^\+\+\+ / { f = ($0 == "+++ /dev/null") ? "" : substr($0, 7); sub(/\t$/, "", f); next }
/^@@ / { if (f == "") next; match($0, /\+[0-9]+(,[0-9]+)?/); s = substr($0, RSTART + 1, RLENGTH - 1)
         n = split(s, a, ","); st = a[1] + 0; c = (n == 2) ? a[2] + 0 : 1; for (i = 0; i < c; i++) print f ":" (st + i) }' > "$W/all"
rg --files "${X[@]}" . | sed 's|^\./||' | sort > "$W/src"; awk -F: 'NR == FNR { s[$0]; next } ($1 in s)' "$W/src" "$W/all" > "$W/cl"
echo '== 1'; cut -d: -f1 "$W/cl" | sort -u; wc -l < "$W/cl"
# 1c. Changed lines × the report: NOT-INSTRUMENTED (file absent: diff-cover skips it), UNEXECUTED (0 hits),
#     ONE-SIDED / NO-BRANCH-TAKEN (branch data). Reads LCOV, Cobertura and JaCoCo XML.
# A here-document is written from inside the temp folder: bash needs a folder it can write to, and the root may be read-only.
( cd "$W" && cat > lane.py <<'PY'
import sys, os, re, collections, xml.etree.ElementTree as ET
rep, cl = sys.argv[1], sys.argv[2]; DA, BR = collections.defaultdict(dict), collections.defaultdict(dict)
if not rep.endswith('.xml'):
    f = None
    for l in open(rep, errors='ignore'):
        l = l.strip()
        if l.startswith('SF:'): f = os.path.normpath(l[3:]); DA[f]
        elif l.startswith('DA:'): n, h = l[3:].split(',')[:2]; DA[f][int(n)] = int(float(h))
        elif l.startswith('BRDA:'): n, *_, h = l[5:].split(','); BR[f].setdefault(int(n), []).append(0 if h == '-' else int(h))
else:
    x = ET.parse(rep).getroot()
    if x.tag == 'report':                                    # JaCoCo
        for p in x.iter('package'):
            for s in p.iter('sourcefile'):
                f = os.path.normpath(p.get('name') + '/' + s.get('name')); DA[f]
                for ln in s.iter('line'):
                    n, mb, cb = int(ln.get('nr')), int(ln.get('mb')), int(ln.get('cb')); DA[f][n] = int(ln.get('ci'))
                    if mb + cb: BR[f][n] = [1] * cb + [0] * mb
    else:                                                    # Cobertura
        roots = [s.text or '' for s in x.iter('source')] or ['']
        for c in x.iter('class'):
            fn = c.get('filename'); f = os.path.normpath(next((os.path.join(r, fn) for r in roots if os.path.exists(os.path.join(r, fn))), fn)); DA[f]
            for ln in c.iter('line'):
                n = int(ln.get('number')); DA[f][n] = int(ln.get('hits'))
                m = re.search(r'\((\d+)/(\d+)\)', ln.get('condition-coverage') or '')
                if m: BR[f][n] = [1] * int(m[1]) + [0] * (int(m[2]) - int(m[1]))
def match(p):
    for f in DA:
        r = os.path.relpath(f).replace(os.sep, "/") if os.path.isabs(f) else f
        if r == p or p.endswith('/' + r) or r.endswith('/' + p): return f
seen = set()
for item in open(cl).read().split('\n'):
    if not item: continue
    p, n = item.rsplit(':', 1); n = int(n); f = match(p)
    if f is None:
        if p not in seen: print(f'NOT-INSTRUMENTED {p}'); seen.add(p)
    elif DA[f].get(n) == 0: print(f'UNEXECUTED {p}:{n}')
    elif 0 in BR[f].get(n, []): b = BR[f][n]; print(f'{"ONE-SIDED" if any(b) else "NO-BRANCH-TAKEN"} {p}:{n} taken={sum(map(bool, b))}/{len(b)}')
PY
)
[ -n "$REPORT" ] && python3 "$W/lane.py" "$REPORT" "$W/cl"
fi
# 2 + 5. Route literals × test files. 2: guarded routes no denial CASE (one asserting 401 / 403 / 404) names: a route a
#        deny file names only in a same-tenant 200 case is a gap; a file's preamble (route tables) always counts, a skipped
#        case never does. 5: routes no route-level test names at all. Prints the counts, then one `file:line /route` per gap.
DN='\.expect\(\s*(?:401|403|404)\s*,?\s*\)|\bHttpStatus\.(?:UNAUTHORIZED|FORBIDDEN|NOT_FOUND)\b|\bstatus(?:Code|_code)?\)?\s*(?:\.toBe|\.toEqual|==)\s*\(?\s*(?:401|403|404)\b|HTTP_40[134]_|\bstatus\.(?:Forbidden|Unauthorized|NotFound)\b|have_http_status\(:(?:forbidden|unauthorized|not_found)\)|\bis(?:Forbidden|Unauthorized|NotFound)\(\)|assert(?:Forbidden|Unauthorized|NotFound)\('
rg -l0 -U --pcre2 "$DN" "${T[@]}" . > "$W/deny"
rg -l0 --pcre2 '\brequest\(\s*(?:app|server|this\.app|\w+\.getHttpServer\(\))|\bsupertest\b|\.inject\(\s*\{|\b(?:Async)?Client\(|\bself\.client\.\w+\(|\bMockMvc\b|@SpringBootTest\b|\bhttptest\.New(?:Server|Recorder)\(|^\s*(?:get|post|put|patch|delete)\s+["\x27]/|\bpage\.goto\(|\bcy\.(?:visit|request)\(' "${T[@]}" . > "$W/route"
( cd "$W" && cat > routes.py <<'PY'
import os, re, subprocess, sys
DN, CASE = re.compile(os.environ.get('DN') or r'(?!)'), re.compile(r'^[ \t]*(?:x?(?:it|test)(?:\.\w+)*\s*\(|(?:async\s+)?def\s+test|@(?:Test|ParameterizedTest)\b|func\s+Test|it\s+["\x27]|(?:public\s+)?function\s+test)', re.M)
def denial(s):                                   # the preamble, then only the cases that assert a refusal
    cut = [m.start() for m in CASE.finditer(s)]; parts = [s[a:b] for a, b in zip([0] + cut, cut + [len(s)])]
    return '\n'.join([parts[0]] + [p for p in parts[1:] if DN.search(p) and not re.match(r'\s*(?:(?:it|test)\.(?:skip|todo)|x(?:it|test))\b', p)])
R = re.compile(r"""@(?:Get|Post|Put|Patch|Delete|All)\(\s*['"]([^'"]*)['"]|@(?:Get|Post|Put|Patch|Delete|Request)Mapping\(\s*(?:(?:value|path)\s*=\s*)?\{?\s*"([^"]*)"|(?:\b\w*(?:[Rr]outer|[Aa]pp|[Ss]erver|[Ff]astify|[Ii]nstance|[Rr]outes?|[Bb]lueprint)|\bapi|\bbp|\br)(?:\(\))?\.(?:get|post|put|patch|delete|api_route)\(\s*['"](/[^'"]*)['"]""")
P = re.compile(r"""@Controller\(\s*(?:\{[^}]*?path:\s*)?['"]([^'"]*)['"]|@RequestMapping\(\s*(?:(?:value|path)\s*=\s*)?"([^"]*)"|APIRouter\([^)]*prefix\s*=\s*['"]([^'"]*)['"]""")
PUB = re.compile(r"@Public\(|@AllowAnonymous|@PermitAll|AllowAny\b|skip_before_action\s+:authenticate|@SkipAuth")
mode, tests, roots = sys.argv[1], [t for t in open(sys.argv[2]).read().split('\0') if t], sys.argv[3:]
body = '\n'.join((denial if mode == 'deny' else str)(open(t, errors='ignore').read()) for t in tests); n = pub = 0; gaps = []
for f in subprocess.run(['rg', '-l', '--pcre2', R.pattern, *roots], capture_output=True, text=True).stdout.split():
    src, pre = open(f, errors='ignore').read().split('\n'), ''
    for i, line in enumerate(src):
        m = P.search(line); pre = next(g for g in m.groups() if g is not None) if m else pre
        r = R.search(line)
        if not r: continue
        n += 1; public = any(PUB.search(l) for l in src[max(0, i - 4):i + 1]); pub += public
        if public and mode == 'deny': continue
        segs = [s for s in (pre.strip('/') + '/' + next(g for g in r.groups() if g is not None).strip('/')).split('/') if s]
        if all(re.match(r'^[:{<\[*]', s) for s in segs): continue
        rx = '/'.join(r'[^/\'"`\s?]+' if re.match(r'^[:{<\[*]', s) else re.escape(s) for s in segs)
        if not re.search(rx, body): gaps.append(f'{f}:{i + 1}  /{"/".join(segs)}')
print(f'§{2 if mode == "deny" else 5}: routes={n} public={pub} test-files={len(tests)} gaps={len(gaps)}'); print('\n'.join(gaps))
PY
)
DN="$DN" python3 "$W/routes.py" deny "$W/deny" "${X[@]}" .
python3 "$W/routes.py" any "$W/route" "${X[@]}" .
# 2s / 5s. Route sweeps: a test helper that lists the REGISTERED routes from framework metadata reaches every route without
#     naming one. A sweep test that asserts a refusal is the runtime arm; one that pins the metadata against a committed
#     table or snapshot is the decorator arm. A gap above that a sweep reaches is Unconfirmed until the sweep is read.
SW='\b(?:PATH_METADATA|ModulesContainer|DiscoveryService|MetadataScanner|RequestMappingHandlerMapping|get_resolver)\b|\bapp\._router\.stack\b|\.printRoutes\(|\bRails\.application\.routes\b|\burl_map\.iter_rules\(|\bapp\.routes\b'
rg -l --pcre2 "$SW" "${T[@]}" . | DN="$DN" python3 -c '
import os, re, subprocess, sys
DN = re.compile(os.environ["DN"] + r"|\b(?:401|403)\b\s*\]|want:\s*\[\s*40[13]"); SNAP = re.compile(r"toMatch(?:Inline|File)?Snapshot\(|[\x27\"][^\x27\"\n]*\.json[\x27\"]"); GATE = re.compile(r"\bGUARDS_METADATA\b|\b\w*(?:PERMISSION|ROLE|PUBLIC|GUARD)\w*_KEY\b|getMetadata\(\s*[\x27\"](?:roles|permissions)")
helpers = [l.strip() for l in sys.stdin if l.strip()]; run, deco, other = set(), set(), set()
IS_T = re.compile(r"\.(?:test|spec|e2e-spec)\.|(?:^|/)test_[^/]*\.py$|_test\.(?:go|py)$")
imp = lambda f: subprocess.run(["rg", "-l", "--pcre2", r"[\x27\"/]" + re.escape(re.sub(r"\.[^./]+$", "", os.path.basename(f))) + r"[\x27\"]", "-g", "!**/node_modules/**", "-g", "!**/*.{md,json}", "."], capture_output=True, text=True).stdout.split()
for h in helpers:                                # the sweep tests: h itself, what imports h, and what imports a helper that does
    near = set(imp(h)); near |= {u for n in list(near) if not IS_T.search(n) for u in imp(n)}
    for t in {x for x in near | {h} if IS_T.search(x)}:
        s = open(t, errors="replace").read()
        if DN.search(s): run.add(t)
        if SNAP.search(s) and GATE.search(s) and t == h: deco.add(t)
        elif not DN.search(s): other.add(t)
print("route sweeps: helpers=%d · runtime arm (a refusal asserted over every registered route) %d: %s · decorator arm (guard metadata pinned to a committed table) %d: %s · other sweeps (tenant rows, idempotency — read) %d" % (len(helpers), len(run), " ".join(sorted(run)) or "-", len(deco), " ".join(sorted(deco)) or "-", len(other)))
if run: print("  → §2 / §5 gaps above are reached by the runtime sweep: Unconfirmed until its per-route rows and exclusions are read, never a gap by literal")'
# 3. Typed errors thrown in source whose name no test line mentions: unless every code literal it throws is asserted
#    (3a); thrown code literals (`throw new X('PIECE_NOT_FOUND')`) no test line names, whatever the type (3b). Generic and
#    framework HTTP exceptions are judged by branch (1c's UNEXECUTED on the throw line), not by name. `raise` is a word.
echo '== 3'; rg -o -N --no-filename --pcre2 '^(?!\s*(?://|#|\*)).*' "${T[@]}" . | rg -o --pcre2 '\b[A-Z]\w*\b' | sort -u > "$W/tw"
G='^(Error|Exception|ValueError|TypeError|RuntimeError|KeyError|HttpException|Illegal[A-Za-z]+Exception|[A-Za-z]*(BadRequest|NotFound|Forbidden|Unauthorized|Conflict|UnprocessableEntity|InternalServerError|ServiceUnavailable|TooManyRequests|NotImplemented)(Exception|Error))$'
rg -n -o --pcre2 '(?:throw\s+new\s+|\braise\s+|\bpanic\(\s*)\K[A-Z]\w*(?:\(\s*[\x27"\x60][A-Z][A-Z0-9_]{3,}[\x27"\x60])?|\breturn\s+[^,\n]*,\s*\KErr[A-Z]\w*|\bErr\(\s*\K\w+(?=::)' "${X[@]}" . | G="$G" python3 -c '
import collections, os, re, sys
tw = set(open(sys.argv[1]).read().split()); n, codes = collections.Counter(), collections.defaultdict(list)
for l in sys.stdin:
    f, ln, hit = l.rstrip("\n").split(":", 2); m = re.match(r"(\w+)(?:\(\s*.([A-Z][A-Z0-9_]+))?", hit); n[m[1]] += 1
    if m[2]: codes[m[1]].append((m[2], "%s:%s" % (f, ln)))
for t, k in n.most_common():                    # a type no test names, unless every code it throws is asserted by literal
    cs = {c for c, _ in codes[t]}; hit = {c for c in cs if c in tw}
    if not re.match(os.environ["G"], t) and t not in tw and not (cs and hit == cs):
        print("untested-type %s (thrown x%d%s)" % (t, k, "; codes asserted %d/%d" % (len(hit), len(cs)) if cs else ""))
seen = set()
for t in codes:                                  # 3b: a thrown code literal no test line names, whatever the type
    for c, at in codes[t]:
        if c not in tw and c not in seen: seen.add(c); print("untested-code %s  %s (%s)" % (c, at, t))' "$W/tw"
# 4. Critical modules (money / auth / tenant / webhook / idempotency, by name) with executable code no test imports by
#    basename or is named after: quoted specifiers (JS, Go), dotted imports (Python, JVM), test-file stems. Only a file
#    extension is stripped: `./refund.service` stays `refund.service`, the stem of refund.service.ts.
echo '== 4'; { rg -o -N --no-filename --pcre2 "(?:from\s+|require\(\s*|import\s+)['\"][^'\"]+['\"]" "${T[@]}" . | rg -o --pcre2 "[^/'\"]+(?=['\"]$)"
  rg -o -N --no-filename --pcre2 '^\s*(?:from|import)\s+(?:static\s+)?[\w.]+(?:\s+import\s+\(?[\w, ]+)?' "${T[@]}" . | rg -o --pcre2 '\w+'
  rg --files "${T[@]}" . | sed -E 's|.*/||; s/\.[^.]+$//; s/^test_//; s/(_test|[.](spec|test|e2e-spec)|Tests?|IT)$//'
} | sed -E 's/\.(c|m)?[jt]sx?$|\.(py|go|java|kt|rb|php|cs|rs|vue|svelte)$//' | sort -u > "$W/ti"
rg --files "${X[@]}" . | rg -i --pcre2 '(?:^|/)[^/]*(?:pay|refund|charge|invoice|billing|wallet|ledger|settle|payout|pric|tax|money|balance|auth|login|session|token|permission|guard|polic|tenant|webhook|idempoten|signature|crypto)[^/]*\.(?:ts|tsx|js|py|go|java|kt|rb|php|cs|rs)$' |
  while read -r f; do b=$(basename "$f"); grep -qxF "${b%.*}" "$W/ti" || echo "$f"; done > "$W/crit"
#    4b. When a test boots the whole app (Nest `AppModule`, `@SpringBootTest`), a row whose classes are all registered in a
#    module (or carry a Spring stereotype) is reached by every e2e request through it: tagged Unconfirmed, the merged
#    coverage run decides: never a gap by name.
BOOT=$(rg -l --pcre2 'NestFactory\.create\(\s*AppModule|imports:\s*\[\s*AppModule\b|@SpringBootTest\b' "${T[@]}" . | head -1)
tr '\n' '\0' < "$W/crit" | xargs -0 -r rg -l --pcre2 '^\s*(?:export\s+)?(?:default\s+)?(?:async\s+)?(?:function\b|(?:abstract\s+)?class\b|const\s+\w+\s*=\s*(?:async\s*)?\(|def\s|func\s|(?:public|private|protected)\s+[\w<>\[\]]+\s+\w+\s*\()' |
  BOOT="$BOOT" python3 -c '
import os, re, subprocess, sys
rows = [l.strip() for l in sys.stdin if l.strip()]; boot = os.environ["BOOT"]
mods = "\n".join(open(f, errors="replace").read() for f in subprocess.run(["rg", "--files", "-g", "*.module.ts", "-g", "!**/node_modules/**", "."], capture_output=True, text=True).stdout.split()) if boot else ""
for f in rows:
    s = open(f, errors="replace").read(); cs = re.findall(r"^\s*(?:export\s+)?(?:default\s+)?(?:abstract\s+)?class\s+(\w+)", s, re.M)
    reg = boot and cs and (all(re.search(r"\b%s\b" % c, mods) for c in cs) or re.search(r"@(?:Service|Component|Controller|RestController|Repository)\b", s))
    print(f + ("  [booted by the e2e app (%s) — Unconfirmed: the merged coverage run decides]" % boot if reg else ""))'
# 6. Outbound API clients (6a) and contract tooling in tests (6b). 6a with 6b empty: every consumed API is a candidate.
echo '== 6a'; rg -l --pcre2 '\baxios\.create\(|\bthis\.(?:http|httpClient|httpService|client|apiClient)\w*\.(?:get|post|put|patch|delete|request|call|send|fetch)\(|\bfetch\(\s*(?:`\$\{|this\.\w*(?:[Bb]ase|[Uu]rl)|\w*(?:BASE|[Bb]ase)_?(?:URL|Url))|\brequests\.(?:Session|get|post|put|patch|delete)\(|\bhttpx\.(?:Async)?Client\(|\bRestTemplate\b|\bWebClient\.(?:create|builder)\(|@FeignClient\b|\bhttp\.NewRequest(?:WithContext)?\(|\bFaraday\.new\(|\bGuzzleHttp\\Client\b' "${X[@]}" .
echo '== 6b'; rg -l --pcre2 '@pact-foundation/pact|\bPactV[34]\b|\bpact_python\b|au\.com\.dius\.pact|pact-go|\bspecmatic\b|spring-cloud-contract|\bschemathesis\b|@stoplight/prism|\bopenapi-msw\b|\bjest-openapi\b|\btoSatisfyApiSpec\b' "${T[@]}" .
# 7. Fix commits of the last year (under this root) that changed source and no test file.
echo '== 7'; git log --since='1 year ago' --no-merges -i -E --grep='^(fix|hotfix|bug)' --name-only --format='@@%h %s' -- . | awk -v T='(/(tests?|__tests__|spec|e2e)/|[._-](test|spec|e2e-spec)[.]|/test_[^/]*[.]py$|_test[.](go|py)$|_spec[.]rb$|Tests?[.](java|kt|cs|php)$)' -v SRC='[.](ts|tsx|js|jsx|py|go|java|kt|rb|php|cs|rs)$' '
/^@@/ { if (c && s && !t) print c; c = substr($0, 3); s = t = 0; next }
NF { if ($0 ~ T) t = 1; else if ($0 ~ SRC && $0 !~ /(^|\/)(docs|ai|scripts|migrations)\//) s = 1 }
END { if (c && s && !t) print c }'
} | awk -v np="$_np" 'function e(){if(t!=""&&!index(np," " id " "))z=z" "id} /^== /{e(); t=$0; id=$2; next} $0==""{next} {if(t!=""){print "\n" t; t=""} print} END{e(); print "\nRan, no hits:" (z==""?" none":z)}'
sort -u "$_nr"; rm -f "$_nr"
