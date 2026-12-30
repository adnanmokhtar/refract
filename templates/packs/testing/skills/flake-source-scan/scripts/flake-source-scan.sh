#!/usr/bin/env bash
# flake-source-scan: prints candidate lines, group by group. A hit is a line to read, never a finding.
# Usage: bash flake-source-scan.sh [root]    (default: the current directory)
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
command -v python3 >/dev/null 2>&1 || { echo "NOT-RUN: the groups that need python3 (1b, 1d, 5a)" >> "$_nr"; _np=" 1b 1d 5a "; python3() { cat >/dev/null 2>&1 </dev/null; return 127; }; }
h() { _g="$1"; printf '\n== %s  %s\n' "$1" "$2"; }
rg() { command rg "$@"; local r=$?; [ "$r" -ne 2 ] || echo "NOT-RUN: group $_g (rg failed; its error is above, and any hits are partial)" >> "$_nr"; return "$r"; }

{
X=(-g '!**/node_modules/**' -g '!**/vendor/**' -g '!**/dist/**' -g '!**/build/**' -g '!**/.next/**' -g '!**/target/**' -g '!**/.venv/**'
   -g '!**/*.min.*' -g '!**/__snapshots__/**' -g '!**/docs/**' -g '!ai/**' -g '!**/{load,loadtest,k6,benchmarks}/**')
# Test files. rg's positive -g globs override -t, so the stacks split by glob: JS/TS (TJ) and every other stack (TO).
TJ=(-g '*.{test,spec,e2e-spec,cy}.{js,jsx,ts,tsx,mjs,cjs,mts,cts}' -g '**/{__tests__,test,tests,e2e,cypress,playwright}/**/*.{js,jsx,ts,tsx,mjs,cjs,mts,cts}')
TO=(-g 'test_*.py' -g '*_test.py' -g 'conftest.py' -g '**/tests/**/*.py' -g '*_test.go' -g '**/src/test/**/*.{java,kt}' -g '*{Test,Tests,IT}.{java,kt,cs}'
    -g '*_spec.rb' -g '**/spec/**/*.rb' -g '*_test.rb' -g '*Test.php' -g '**/tests/**/*.{php,rs}' -g '**/*.Tests/**/*.cs')
NC=(rg -v --pcre2 '^[^:]+:\d+:\s*(//|/\*|\*(\s|/|$)|#(?!\{)|<!--)')   # drops comment-only lines
H='(?!(?:localhost|127\.\d+\.\d+\.\d+|0\.0\.0\.0|\[::1\])(?:[:/"\x27\x60]|$)|[^/"\x27\x60\s]*\.(?:test|example|invalid|localhost)(?:[:/"\x27\x60]|$)|(?:[\w-]+\.)*example\.(?:com|org|net)(?:[:/"\x27\x60]|$))'
FZ='\b(?:jest|vi)\.(?:useFakeTimers|setSystemTime)\b|\bMockDate\b|\btimekeeper\b|FakeTimers\.install|freeze_?time|time_machine|Clock\.fixed|FakeTimeProvider|setTestNow|\btravel_to\b|\bTimecop\b|testing/synctest'
FN="$FZ"'|\b(?:const|let|var)\s+(?:[A-Z_]*NOW[A-Z_]*|now|fixedNow)\b\s*[:=]|\bnow\s*:\s*(?:new Date\(|[\x27"]\d{4})'
K='(?i:expir\w*|valid_?(?:until|to|thru|through)|\buntil\b|\w*Until\b|deadline|due_?(?:at|date|on)\b|\bttl\b|\w+Ttl\b|\bexp\b|\bends?_?at\b|\w+EndsAt\b|renew\w*|cutoff)'
D='["\x27\x60]20(?:2[6-9]|[34]\d)-[01]\d-[0-3]\d'

# 0. Context, not a detector. 0a: shuffle, mock-reset, fake-timer, worker, retry and exit settings in runner configs, scripts
#    and CI. 0b: files holding a network guard. 0c: test files that read the real clock and freeze nothing (an inventory).
h 0a 'shuffle, reset, timer, worker, retry and exit settings'
rg -n --hidden --pcre2 '\b(?:randomize|shuffle|restoreMocks|clearMocks|resetMocks|unstubEnvs|unstubGlobals|fakeTimers|isolate|maxWorkers|workers|fullyParallel|retries|retry|forbidOnly)\b\s*[:=]|--(?:randomize|seed|sequence\.shuffle|forceExit|detectOpenHandles|runInBand|maxWorkers|workers|retries|repeat-each|reruns|randomly-seed)\b|-p\s+no:randomly|\bpytest-(?:randomly|socket|xdist|timeout|rerunfailures)\b|-shuffle=|\bgoleak\b' -g '*{jest,vitest,playwright,cypress,mocha}*.config.*' -g '.mocharc*' -g 'package.json' -g '{pytest.ini,pyproject.toml,setup.cfg,tox.ini,Makefile}' -g '.github/workflows/*.{yml,yaml}' -g '.gitlab-ci.yml' "${X[@]}" .
h 0b 'files with a network guard'
rg -l --pcre2 'disableNetConnect|onUnhandledRequest\s*:\s*["\x27]error|--disable-socket|\bdisable_socket\b|\bsetupServer\(|\bMockAgent\b' "${TJ[@]}" "${TO[@]}" "${X[@]}" .
h 0c 'test files that read the real clock (inventory)'
rg -l0 --pcre2 '\bnew\s+Date\s*\(\s*\)|\bDate\.now\s*\(\s*\)' "${TJ[@]}" "${X[@]}" . | xargs -0 -r rg -l --files-without-match --pcre2 "$FZ" | wc -l

# 1. Clock. 1a calendar or zone read off a real or parsed date (flips under TZ); 1b fixed near-future dates by an
#    expiry word, in files that freeze no clock (time bombs): a JS/TS unit test is kept only when a module it imports
#    (or one those import) reads the real clock, tagged with that line; e2e and other stacks keep every hit; 1c other stacks' real-clock reads in files that freeze none;
#    1d the zone read in a module under test.
h 1a 'calendar or zone read in a test'
rg -n --pcre2 'expect\([^;\n]*(?:new\s+Date\(\s*\)|Date\.now\(\s*\))|\.(?:getDate|getDay|getMonth|getFullYear|getHours|toDateString|toLocaleDateString|toLocaleTimeString|toLocaleString)\(\s*\)|\.toISOString\(\)\s*\.\s*(?:slice|substring|substr|split)\(|\bdatetime\.(?:now|today)\(\s*\)\.(?:date|day|month|year|hour|strftime)|\bdate\.today\(\)' "${TJ[@]}" "${TO[@]}" "${X[@]}" . | "${NC[@]}"
h 1b 'fixed dates beside an expiry word'
rg -l0 --pcre2 "$K[^\n]{0,80}$D|$D[^\n]{0,80}$K" "${TJ[@]}" "${TO[@]}" "${X[@]}" . | xargs -0 -r rg -l0 --files-without-match --pcre2 "$FN" | xargs -0 -r rg -Hn --pcre2 "$K[^\n]{0,80}$D|$D[^\n]{0,80}$K" | "${NC[@]}" | python3 -c '
import os, re, sys
CLK = re.compile(r"\bnew\s+Date\s*\(\s*\)|\bDate\.now\s*\(|\b(?:datetime|date)\.(?:now|today|utcnow)\s*\(|\btime\.time\s*\(|\btime\.Now\s*\(")
def res(base, spec):                           # a relative or `@/` import → a source file, else None
    if spec.startswith("@/"):
        d = base
        while d and os.path.basename(d) != "src": d = os.path.dirname(d)
        if not d: return None
        p = os.path.join(d, spec[2:])
    elif spec.startswith("."): p = os.path.normpath(os.path.join(base, spec))
    else: return None
    for c in (p, *(p + e for e in (".ts", ".tsx", ".js", ".jsx", ".mjs")), *(os.path.join(p, "index" + e) for e in (".ts", ".tsx", ".js"))):
        if os.path.isfile(c): return c
    return None
def reads(f, depth, seen):                     # the first real-clock read in f or what it imports (2 levels), or None
    if f in seen: return None
    seen.add(f); s = open(f, errors="replace").read()
    for i, l in enumerate(s.split("\n"), 1):
        if CLK.search(l) and not l.lstrip().startswith(("//", "*")): return "%s:%d" % (f, i)
    if depth:
        for spec in re.findall(r"from\s+[\x27\"]([^\x27\"]+)[\x27\"]", s):
            r = res(os.path.dirname(f), spec)
            if r and not re.search(r"\.(?:test|spec)\.", r):
                hit = reads(r, depth - 1, seen)
                if hit: return hit
    return None
cache = {}
for l in sys.stdin:
    f = l.split(":", 1)[0]
    if f not in cache:
        if re.search(r"e2e|\.flow\.|/flows?/|\.py$|\.go$|\.rb$|\.java$|\.kt$|\.cs$|\.php$", f): cache[f] = "  [e2e or non-JS: the app reads the clock — read]"
        else:
            s = open(f, errors="replace").read(); specs = re.findall(r"from\s+[\x27\"]([^\x27\"]+)[\x27\"]", s)
            local = [x for x in specs if x.startswith((".", "@/"))]; rs = [res(os.path.dirname(f), x) for x in local]
            hit = next((h for h in (reads(r, 1, set()) for r in rs if r) if h), None)
            cache[f] = "  [SUT reads the clock: %s]" % hit if hit else "  [imports unresolved — read]" if None in rs else None
    if cache[f]: print(l.rstrip("\n") + cache[f])'
h 1c 'clock reads: other stacks'
C='\b(?:datetime|date|dt|timezone)\.(?:now|today|utcnow)\s*\(|\btime\.time(?:_ns)?\s*\(\s*\)|\btime\.Now\s*\(\s*\)|\b(?:LocalDate|LocalDateTime|ZonedDateTime|OffsetDateTime|Instant)\.now\s*\(\s*\)|\bSystem\.currentTimeMillis\s*\(|\b(?:Time|Date|DateTime)\.(?:now|today|current)\b|\bCarbon(?:Immutable)?::(?:now|today)\s*\(|\bDateTime(?:Offset)?\.(?:Now|UtcNow|Today)\b|\b(?:Utc|Local)::now\s*\(|\bSystemTime::now\s*\(|(?<![\w>$:])(?:time|microtime|now|today)\s*\(\s*\)|\bnew\s+\\?DateTime(?:Immutable)?\s*\(\s*\)'
rg -l0 --pcre2 "$C" "${TO[@]}" "${X[@]}" . | xargs -0 -r rg -l0 --files-without-match --pcre2 "$FZ" | xargs -0 -r rg -Hn --pcre2 "$C" | "${NC[@]}"
# 1d. The zone read in the code under test (1a sees only the test): a zone-dependent format or calendar read in shipped
#     JS/TS/Python with no timeZone / tz on the line, in a module that a test asserting a date literal imports by name.
#     Prints `source:line <- test:line` (the test's first date-literal assertion): the flake shows in the test, the fix
#     goes on the source line.
h 1d 'zone read in the code under test'
ZD='\.toLocale(?:Date|Time)?String\((?![^\n]*timeZone)|\bnew\s+Intl\.DateTimeFormat\((?![^\n]*timeZone)|\.get(?:Date|Day|Month|FullYear|Hours)\(\s*\)|\bdatetime\.fromtimestamp\((?![^\n]*\btz\b)|\.astimezone\(\s*\)'
DL='(?:expect|assert|toBe|toEqual|toHaveTextContent|toContain)[^\n]*["\x27\x60][^"\x27\x60\n]*(?:\b(?:Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Oct|Nov|Dec)[a-z]*\.?\s\d{1,2}\b|\b\d{1,2}/\d{1,2}/\d{2,4}\b|\b\d{4}-\d{2}-\d{2}["\x27\x60])'
Z=$(mktemp -d "${TMPDIR:-/tmp}/flake-scan.XXXXXX"); rg -n --pcre2 "$ZD" -g '*.{js,jsx,ts,tsx,mjs,cjs,mts,cts,py,vue,svelte}' -g '!*.{test,spec,e2e-spec,cy,stories}.*' -g '!**/{__tests__,test,tests,e2e,cypress,playwright,spec,__mocks__}/**' -g '!{test_*,*_test,conftest}.py' "${X[@]}" . | "${NC[@]}" > "$Z/src"
rg -n --pcre2 "$DL" "${TJ[@]}" "${TO[@]}" "${X[@]}" . > "$Z/dl"; cut -d: -f1 "$Z/dl" | sort -u | tr '\n' '\0' | xargs -0 -r rg -H -o -N --pcre2 "(?:from\s+|require\(\s*|import\s+)['\"][^'\"]+['\"]|^\s*from\s+[\w.]+\s+import\s+[\w, ]+" > "$Z/imp"
# A here-document is written from inside the temp folder: bash needs a folder it can write to, and the root may be read-only.
( cd "$Z" && cat > lane.py <<'PY'
import os, re, sys, collections
src, dl, out = collections.defaultdict(set), {}, collections.defaultdict(set)
for l in open(sys.argv[1], errors='replace'):
    f, n, _ = l.split(':', 2); src[re.sub(r'\.[^./]+$', '', os.path.basename(f))].add(f'{f}:{n}')
for l in open(sys.argv[3], errors='replace'):
    t, n, _ = l.split(':', 2); dl.setdefault(t, n)
for l in open(sys.argv[2], errors='replace'):
    t, spec = l.rstrip('\n').split(':', 1); q = re.search(r"['\"]([^'\"]+)['\"]", spec)
    for b in [re.sub(r'\.(?:[cm]?[jt]sx?|py|vue|svelte)$', '', q[1].rsplit('/', 1)[-1])] if q else re.findall(r'\w+', spec):
        for s in src.get(b, ()): out[s].add(f'{t}:{dl[t]}')
for s in sorted(out): print(f'{s}  <- {", ".join(sorted(out[s]))}')
PY
)
python3 "$Z/lane.py" "$Z/src" "$Z/imp" "$Z/dl"

# 2. Unseeded randomness: 2a JS/TS in files that seed nothing; 2b every other stack.
h 2a 'unseeded randomness: JS/TS'
R='\bMath\.random\s*\(|\bcrypto\.randomUUID\s*\(|\b(?:uuid)?v4\s*\(\s*\)|\bnanoid\s*\(|\bfaker\.(?!seed\b)\w+\.\w+\s*\(|\bchance\.\w+\s*\('
rg -l0 --pcre2 "$R" "${TJ[@]}" "${X[@]}" . | xargs -0 -r rg -l0 --files-without-match --pcre2 '\bfaker\.seed\(|\bseedrandom\b|\.seed\(\s*\d' | xargs -0 -r rg -Hn --pcre2 "$R" | "${NC[@]}"
h 2b 'unseeded randomness: other stacks'
rg -n --pcre2 '\brandom\.(?:random|randint|randrange|choice|choices|shuffle|sample|uniform|getrandbits)\s*\(|\bnp\.random\.(?:rand|randn|randint|choice|random|shuffle|permutation)\s*\(|\bFaker\s*\(\s*\)|(?<![\w.])rand\.(?:Int|Intn|IntN|Int31n?|Int63n?|Int64N?|Float64|Perm|Shuffle|N)\s*\(|\bnew\s+(?:java\.util\.|System\.)?Random\s*\(\s*\)|\bMath\.random\s*\(|\bThreadLocalRandom\.current\s*\(|\bRandom\.Shared\b|\bFaker::\w+|\$this->faker->|(?<![\w>$:.])(?:mt_rand|random_int|array_rand|str_shuffle)\s*\(|\brand::(?:random|thread_rng|rng)\s*\(|\bfastrand::\w+\s*\(|\buuid\.(?:uuid[14]|New|NewString|NewRandom|NewV7)\s*\(|\bUUID\.randomUUID\s*\(|\bGuid\.NewGuid\s*\(|\bUuid::new_v[47]\s*\(|\bStr::(?:random|uuid|orderedUuid|ulid)\s*\(|\bSecureRandom\.\w+|(?<![\w.:$>])rand\s*\(|\bRandom\.next\w*\s*\(' "${TO[@]}" "${X[@]}" . | "${NC[@]}"

# 3. Fixed sleeps: 3a JS/TS; 3b every other stack; 3c elapsed-time upper bounds asserted in a unit test.
h 3a 'fixed sleeps: JS/TS'
rg -n --pcre2 'new\s+Promise\s*\(\s*\(?\s*(\w+)\s*\)?\s*=>\s*setTimeout\s*\(\s*\1\s*,\s*[1-9]\d*|\bawait\s+(?:setTimeout|sleep|delay|wait|pause)\s*\(\s*[1-9][\d_]*\s*\)|(?<![\w.])(?:sleep|delay|wait)\s*\(\s*[1-9][\d_]*\s*\)' "${TJ[@]}" "${X[@]}" . | "${NC[@]}"
h 3b 'fixed sleeps: other stacks'
rg -n --pcre2 '(?<![\w.])(?:(?:time|asyncio|trio|anyio|gevent)\.)?sleep\s*\(\s*(?!0(?:\.0*)?\s*\))(?:\d+(?:\.\d*)?|\.\d+)\s*\)|\btime\.Sleep\s*\(|\b(?:Thread\.sleep|TimeUnit\.\w+\.sleep|SystemClock\.sleep)\s*\(|(?<![\w.:])sleep\s+(?!0+(?:\.0+)?(?![\d.]))\d|(?<![\w:>$\\])usleep\s*\(\s*(?!0\s*\))\d|\bThread\.Sleep\s*\(|\bTask\.Delay\s*\(\s*(?!0\s*\)|TimeSpan\.Zero)|\b(?:std::)?thread::sleep\s*\(|\b(?:tokio::time|async_std::task)::sleep\s*\(' "${TO[@]}" "${X[@]}" . | "${NC[@]}"
h 3c 'upper bound on elapsed time'
rg -n --pcre2 'expect\(\s*\w*(?:[Dd]uration|[Ee]lapsed|[Tt]ook|[Ll]atency|[Mm]s)\w*\s*\)\.toBeLessThan(?:OrEqual)?\(|\bassert\s+\w*(?:duration|elapsed|took|latency)\w*\s*<|\bassert(?:True|That)\s*\(\s*\w*(?:[Dd]uration|[Ee]lapsed|[Ll]atency)\w*\s*<' "${TJ[@]}" "${TO[@]}" "${X[@]}" . | "${NC[@]}"

# 4. A literal external URL called from a test: 4a JS/TS; 4b every other stack. Read 0b first: a hit in a file that
#    holds an interceptor is a read, not a candidate.
h 4a 'external URL called: JS/TS'
rg -n --pcre2 "\b(?:fetch|axios(?:\.(?:get|post|put|patch|delete|head|request))?|got(?:\.\w+)?|superagent\.\w+|request(?:\.\w+)?|https?\.(?:get|request)|ky(?:\.\w+)?)\s*\(\s*[\"'\x60]https?://$H" "${TJ[@]}" "${X[@]}" . | "${NC[@]}"
h 4b 'external URL called: other stacks'
rg -n --pcre2 "\b(?:requests|httpx|session|client)\.(?:get|post|put|patch|delete|head|request)\s*\(\s*f?[\"']https?://$H|\burlopen\s*\(\s*[\"']https?://$H|\bhttp\.(?:Get|Head|Post|PostForm|NewRequest(?:WithContext)?)\s*\((?:\s*ctx\s*,)?\s*(?:\"[A-Z]+\"\s*,\s*)?\"https?://$H|\b(?:Net::HTTP\.\w+|HTTParty\.\w+|Faraday\.\w+|RestClient\.\w+|URI\.open)\s*\(\s*(?:URI\s*\(\s*)?[\"']https?://$H|(?:file_get_contents|curl_init|Http::(?:get|post|put|patch|delete))\s*\(\s*[\"']https?://$H|\.(?:GetAsync|PostAsync|PutAsync|DeleteAsync|SendAsync|GetStringAsync|GetFromJsonAsync)\s*\(\s*(?:new\s+Uri\s*\(\s*)?\"https?://$H|\breqwest::(?:blocking::)?get\s*\(\s*\"https?://$H|(?:URI\.create|new\s+URL|\.uri|getForObject|getForEntity|postForObject|postForEntity|exchange)\s*\(\s*\"https?://$H" "${TO[@]}" "${X[@]}" . | "${NC[@]}"

# 5. Shared state. 5a JS/TS env writes in files that restore nothing: a key set then `delete`d, a restore loop, and
#    a module-scope write under Jest (each test file gets its own process.env copy) are dropped; 5b files that spy and never restore (moot when 0a shows
#    restoreMocks); 5c empty module-level containers in files that never reset them; 5d other stacks' process-global writes
#    and module / static state; 5e beforeAll / session / class fixtures that create data, and @DirtiesContext.
h 5a 'process.env writes not restored'
E='\bprocess\.env(?:\.\w+|\[\s*[\x27"\x60]?\w+[\x27"\x60]?\s*\])\s*=(?!=)|\bdelete\s+process\.env\b|\bObject\.assign\s*\(\s*process\.env\b'
rg -l0 --pcre2 "$E" "${TJ[@]}" "${X[@]}" . | xargs -0 -r rg -l0 --files-without-match --pcre2 '\bprocess\.env\s*=\s*(?:\{\s*\.\.\.|\w*(?:OLD|ORIG|SAVED|old|orig|saved|original|prev|backup)\w*)|\bObject\.assign\s*\(\s*process\.env\s*,\s*\w*(?:OLD|ORIG|SAVED|old|orig|saved|original|prev|backup)\w*\s*\)|\b(?:vi\.unstubAllEnvs|jest\.replaceProperty|vi\.stubEnv)\b|=\s*process\.env\.\w+\s*;?\s*$' | xargs -0 -r rg -Hn --pcre2 "$E" | "${NC[@]}" | python3 -c '
import os, re, sys, collections
K = r"process\.env(?:\.(\w+)|\[\s*[\x27\"\x60]?(\w+)[\x27\"\x60]?\s*\])"
hits = collections.defaultdict(list)
for l in sys.stdin: f, n, t = l.rstrip("\n").split(":", 2); hits[f].append((n, t))
def jest(f):                                   # Jest gives each test file its own copy of process.env
    d = os.path.dirname(f)
    while True:
        if any(re.match(r"jest(?:\.[\w-]+)?\.config\.[cm]?[jt]s$|jest\.json$", x) for x in os.listdir(d or ".")): return True
        if any(re.match(r"vitest\.config\.", x) for x in os.listdir(d or ".")) or d in ("", "."): return False
        d = os.path.dirname(d)
for f, rows in hits.items():
    src = open(f, errors="replace").read()
    dele = {a or b for a, b in re.findall(r"\bdelete\s+" + K, src)}
    for n, t in rows:
        if re.search(r"\bif\s*\(\s*\w+\s*===?\s*undefined\s*\)\s*delete\s+process\.env|^\s*else\s+process\.env\[", t): continue   # a restore loop
        w = [a or b for a, b in re.findall(K + r"\s*=(?!=)", t)]
        if w and all(k in dele for k in w): continue                       # set, then deleted in this file: restored (read: was it set before?)
        if re.match(r"\s*delete\s", t): continue                            # the restore half
        if jest(f) and not t[:1].isspace(): continue                        # module scope under Jest: the whole file, no order
        print("%s:%s:%s%s" % (f, n, t, "  [jest: per-file env]" if jest(f) else ""))'
h 5b 'files that spy and never restore'
rg -l0 --pcre2 '\b(?:jest|vi)\.spyOn\(' "${TJ[@]}" "${X[@]}" . | xargs -0 -r rg -l --files-without-match --pcre2 '\bmockRestore\(|\b(?:jest|vi)\.restoreAllMocks\('
h 5c 'module-level containers never reset'
M='^(?:export\s+)?(?:const|let|var)\s+\w+(?:\s*:\s*[^=\n]+)?\s*=\s*(?:\[\s*\]|\{\s*\}|new\s+(?:Map|Set|WeakMap|Array)\s*(?:<[^>\n]*>)?\s*\(\s*\))\s*;?\s*$'
rg -l0 --pcre2 "$M" "${TJ[@]}" "${X[@]}" . | xargs -0 -r rg -l0 --files-without-match --pcre2 '\.length\s*=\s*0|\.clear\(\s*\)|\.splice\(\s*0\b|^\s*\w+\s*=\s*(?:\[\s*\]|\{\s*\}|new\s+(?:Map|Set)\b)' | xargs -0 -r rg -Hn --pcre2 "$M" | "${NC[@]}"
h 5d 'process-global and static state: other stacks'
rg -n --pcre2 '\bos\.environ\s*\[[^\]]+\]\s*=(?!=)|\bos\.environ\.(?:update|setdefault|pop|clear)\s*\(|\bos\.(?:putenv|unsetenv)\s*\(|\bpatch(?:\.object|\.dict|\.multiple)?\s*\([^)]*\)\s*\.start\s*\(|\bos\.(?:Setenv|Unsetenv|Clearenv|Chdir)\s*\(|\bSystem\.(?:setProperty|clearProperty|setOut|setErr)\s*\(|\b(?:TimeZone|Locale)\.setDefault\s*\(|\bENV\s*\[[^\]]+\]\s*=(?!=)|(?<![\w>$:])putenv\s*\(|\bdate_default_timezone_set\s*\(|\bEnvironment\.SetEnvironmentVariable\s*\(|\bCultureInfo\.(?:Default)?(?:Current|DefaultThread)(?:UI)?Culture\s*=(?!=)|\b(?:std::)?env::(?:set_var|remove_var|set_current_dir)\s*\(|\bdel\s+os\.environ\b|\b\w*patcher\w*\.start\s*\(|\$_(?:ENV|SERVER)\s*\[[^\]]+\]\s*=(?!=)|\bENV\.(?:store|update|merge!|delete|replace|clear)\b|^(?!__)[A-Za-z_]\w*\s*(?::\s*[^=\n]+)?=\s*(?:\[\s*\]|\{\s*\}|set\(\s*\)|dict\(\s*\)|list\(\s*\)|(?:collections\.)?(?:defaultdict|OrderedDict|Counter|deque)\()|^var\s+(?!_\b)\w+\s*(?:[\w.\[\]*]+\s*)?=\s*(?:map\[|\[\][\w.*]+\{|make\s*\()|^\s*(?:(?:private|protected|public|internal)\s+)?static\s+(?!final\b|readonly\b|class\b|void\b|async\b|function\b|\{)(?![^=;\n]*\b\w*(?:Container|Extension|Server)\b)[\w<>,.?\[\]$\\| ]+?\s+\$?\w+\s*(?:=|;)|\bcompanion\s+object\b[^}\n]*\bvar\s+\w+|^(?:\$\w+|@@\w+)\s*(?:\|\|)?=(?!=)|^\s*(?:(?:private|protected|public)\s+)?static\s+(?:\??[\w\\|]+\s+)?\$\w+\s*(?:=|;)|^\s*(?:pub\s+)?static\s+(?:mut\s+\w+|\w+\s*:\s*(?:Mutex|RwLock|Atomic\w+|RefCell|Cell)\b)' "${TO[@]}" "${X[@]}" . | "${NC[@]}"
h 5e 'shared fixtures that create data'
rg -n --pcre2 '\b(?:beforeAll|before)\s*\(\s*(?:async\s*)?(?:\(\s*\)|function\s*\(\s*\))\s*(?:=>)?\s*\{?\s*\w+\s*=\s*(?:await\s+)?(?!\w*(?:[Ss]tart|[Ll]isten|[Cc]onnect|[Ll]aunch|[Ss]erver|[Cc]lient|[Bb]rowser|[Pp]ool)\b)[\w.]*(?:create|insert|save|seed|build|factory|make)\w*\s*\(|@pytest\.fixture\s*\([^)]*\bscope\s*=\s*[\x27"](?:session|module|package|class)[\x27"]|\bbefore\s*\(\s*:(?:all|context)\s*\)|\bbefore_all\b|\bfunction\s+setUpBeforeClass\s*\(|^\s*@DirtiesContext\b' "${TJ[@]}" "${TO[@]}" "${X[@]}" . | "${NC[@]}"

# 6. Async leaks: 6a forced exit or disabled shuffle in scripts / CI / config; 6b fake timers never restored in the file;
#    6c an async testing-library or user-event call at statement start with no await; 6d intervals never cleared.
h 6a 'forced exit, shuffle switched off'
rg -n --hidden --pcre2 -e '--forceExit\b|\bforceExit\s*:\s*true|-p\s+no:randomly\b' -g 'package.json' -g '*.{yml,yaml}' -g 'Makefile' -g '*{jest,vitest}*.config.*' -g '{pytest.ini,pyproject.toml,setup.cfg,tox.ini}' "${X[@]}" .
h 6b 'fake timers never restored'
rg -l0 --pcre2 '\b(?:jest|vi)\.useFakeTimers\s*\(' "${TJ[@]}" "${X[@]}" . | xargs -0 -r rg -l --files-without-match --pcre2 '\b(?:jest|vi)\.useRealTimers\s*\('
h 6c 'user or query call with no await'
rg -n -U --pcre2 '[;{][ \t]*\n[ \t]*\K(?:waitFor|screen\.findBy\w+|user(?:Event)?\.(?:click|dblClick|tripleClick|type|clear|selectOptions|deselectOptions|upload|hover|unhover|tab|keyboard|paste|pointer))\s*\(' "${TJ[@]}" "${X[@]}" . | "${NC[@]}"
h 6d 'intervals never cleared'
rg -l0 --pcre2 '\bsetInterval\s*\(' "${TJ[@]}" "${X[@]}" . | xargs -0 -r rg -l --files-without-match --pcre2 '\bclearInterval\s*\(|useFakeTimers'

# 7. Environment: 7a fixed ports and temp paths; 7b concurrent tests in one process; 7c Python set order asserted.
h 7a 'fixed ports and temp paths'
rg -n --pcre2 '\.listen\s*\(\s*(?!0\b)\d{2,5}\b|\b(?:port|PORT)\s*[:=]\s*(?!0\b)\d{4,5}\b|[\x27"]/(?:var/)?tmp/[\w.-]+[\x27"]|\bnet\.Listen(?:TCP|UDP|Packet)?\s*\(\s*"(?:tcp|udp)[46]?"\s*,\s*"[^"]*:(?!0")\d+"' "${TJ[@]}" "${TO[@]}" "${X[@]}" . | "${NC[@]}"
h 7b 'concurrent tests in one process'
rg -n --pcre2 '\b(?:describe|test|it)\.concurrent\b|\bsequence\s*:\s*\{[^}\n]*concurrent\s*:\s*true|parallel\.mode\.default\s*=\s*concurrent' "${TJ[@]}" "${TO[@]}" "${X[@]}" . | "${NC[@]}"
h 7c 'set order asserted: Python'
rg -n --pcre2 '\blist\(\s*(?:set|frozenset)\([^\n]*\)\s*==|==\s*list\(\s*(?:set|frozenset)\(|\[\s*0\s*\][^\n]*=\s*(?:list\()?\w*set\(' "${TO[@]}" "${X[@]}" . | "${NC[@]}"

# 8. E2E brittleness, in files that drive a browser: fixed waits, networkidle, force, read-once assertions, CSS / XPath / nth.
h 8 'browser suites: fixed waits, networkidle, force, read-once checks, selectors'
rg -l0 --pcre2 '@playwright/test|\bcy\.(?:visit|get)\b|\bpage\.goto\(' "${TJ[@]}" "${X[@]}" . | xargs -0 -r rg -Hn --pcre2 "\bwaitForTimeout\s*\(|\bcy\.wait\(\s*\d|\bwaitForLoadState\(\s*['\"]networkidle|\bwaitUntil\s*:\s*['\"]networkidle|\{\s*force:\s*true|expect\(\s*await\s+[^;]*\.(?:isVisible|isHidden|isEnabled|isDisabled|isChecked|textContent|innerText|getAttribute|inputValue)\(\)\s*\)|(?:locator|cy\.get)\(\s*['\"\x60](?:[^'\"\x60]*(?::nth-(?:child|of-type)|\s>\s|\.(?:css|sc|jsx|emotion)-[\w-]+)|//|xpath=)|\.nth\(\s*\d+\s*\)" | "${NC[@]}"
} | awk -v np="$_np" 'function e(){if(t!=""&&!index(np," " id " "))z=z" "id} /^== /{e(); t=$0; id=$2; next} $0==""{next} {if(t!=""){print "\n" t; t=""} print} END{e(); print "\nRan, no hits:" (z==""?" none":z)}'
sort -u "$_nr"; rm -f "$_nr"
