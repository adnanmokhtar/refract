#!/usr/bin/env bash
# assertion-strength-scan: prints candidate lines, group by group. A hit is a line to read, never a finding.
# Usage: bash assertion-strength-scan.sh [root]    (default: the current directory)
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
command -v python3 >/dev/null 2>&1 || { echo "NOT-RUN: the groups that need python3 (1a, 1b, 2a, 3a, 3b, 6a)" >> "$_nr"; _np=" 1a 1b 2a 3a 3b 6a "; python3() { cat >/dev/null 2>&1 </dev/null; return 127; }; }
h() { _g="$1"; printf '\n== %s  %s\n' "$1" "$2"; }
rg() { command rg "$@"; local r=$?; [ "$r" -ne 2 ] || echo "NOT-RUN: group $_g (rg failed; its error is above, and any hits are partial)" >> "$_nr"; return "$r"; }

{
V=(-g '!**/node_modules/**' -g '!**/vendor/**' -g '!**/dist/**' -g '!**/build/**' -g '!**/target/**' -g '!**/.venv/**'
   -g '!**/coverage/**' -g '!**/*.min.*' -g '!**/__snapshots__/**')
T=(-g '**/*.{test,spec,e2e-spec,int-spec,flow,cy}.{js,jsx,ts,tsx,mjs,cjs,mts,cts}' -g '**/__tests__/**/*.{js,jsx,ts,tsx}' -g '**/{test_*,*_test}.py'
   -g '**/*_test.go' -g '**/*{Test,Tests,IT,TestCase}.{java,kt}' -g '**/*_spec.rb' -g '**/*{Test,Tests}.{php,cs}')
NC=(rg -v --pcre2 '^[^:]+:\d+:\s*(//|/\*|\*(\s|/|$)|#(?!\{)|<!--)')        # drops comment-only lines
OC=.claude/scripts/oracle-check.py; [ -f "$OC" ] || OC="$HOME/.claude/templates/repo-baseline/.claude/scripts/oracle-check.py"
TMP="$(mktemp -d "${TMPDIR:-/tmp}/assert-scan.XXXXXX")"; rg --files "${T[@]}" "${V[@]}" . | sed 's#^\./##' > "$TMP/files"
# 0. Context: test files per lane (0a), runner versions (0b), guards already on: gate 4 (0c).
h 0a 'test files per lane'
for g in '*.{test,spec,e2e-spec}.{js,jsx,ts,tsx,mjs,cjs}' '{test_*,*_test}.py' '*_test.go' '*{Test,Tests,IT}.{java,kt}' '*_spec.rb' '*Test.php' '*{Test,Tests}.cs'; do printf '%-48s %s\n' "$g" "$(rg --files -g "$g" "${V[@]}" . | wc -l)"; done
h 0b 'runner versions'
rg -n --no-heading --pcre2 '"(?:jest|vitest|@playwright/test|mocha)"\s*:\s*"[^"]+"|^\s*(?:pytest|pytest-asyncio)\s*[=<>~]=|<artifactId>(?:junit-jupiter\w*|junit-vintage-engine|mockito-\w+)</artifactId>|"phpunit/phpunit"\s*:' -g '**/package.json' -g '**/{pyproject.toml,requirements*.txt,pom.xml,composer.json}' "${V[@]}" .
h 0c 'assertion guards already on'
rg -n --no-heading --pcre2 'expect\.(?:hasAssertions|assertions)\(|assertFunctionNames|(?:jest|vitest|playwright)/(?:expect-expect|valid-expect|no-conditional-expect|missing-playwright-await)|no-floating-promises|failOnRisky|--fail-on-risky|PytestUnraisableExceptionWarning|select\s*=.*\bPT\b' -g '!**/*.{md,snap}' "${V[@]}" .

# 1. §1: tool lane first: oracle-check.py over every test file (1a: JSON in $TMP/oracle.json); the per-case census, the
#    inline lane for JS/TS and Python (1b: $TMP/census.tsv, columns kind · file:line · case); no-op and tautological
#    assertion APIs on every stack (1c).
h 1a 'oracle-check.py over every test file'
[ -f "$OC" ] && { python3 "$OC" --repo=. --files="$(paste -sd, - < "$TMP/files")" --json > "$TMP/oracle.json"; echo "oracle-check exit $? (0 none · 1 rows to triage · 2 failed)"; } || echo "lane: inline (repo-baseline scripts absent)"
# A here-document is written from inside the temp folder: bash needs a folder it can write to, and the root may be read-only.
( cd "$TMP" && cat > census.py <<'PY'
import re, sys
MJ = re.compile(r'\.((?:not\.)?(?:resolves\.|rejects\.)?to[A-Z]\w*)\(')
WEAK = re.compile(r'^(?:not\.)?(?:resolves\.)?(?:toBeDefined|toBeTruthy|toBeFalsy)$|^not\.(?:toBeNull|toBeUndefined|toThrow\w*)$')
CALL = re.compile(r'^(?:not\.)?toHaveBeen(?:Called|NthCalled|LastCalled)\w*$|^toBeCalled\w*$')
OTHER = re.compile(r'(?<![\w$])\.expect\(\s*\d{3}|\b(?:expect|assert)[A-Z]\w*\(|\bassert\w*\s*\(')   # status oracle, helpers
EXIST = re.compile(r'expect\((?:screen\.|within\([^)]*\)\.)?(?:get|find)(?:All)?By')              # a query that throws when absent
WEB = r'\.(?:not\.)?to(?:Be(?:Visible|Hidden|Enabled|Disabled|Checked|Focused|Editable|Empty|Attached|InViewport)|Have(?:Text|URL|Title|Count|Values?|Attribute|Class|CSS|Id|Screenshot|AccessibleName|Role)|ContainText)\('
for f in sys.argv[1:]:
    src = open(f, errors='replace').read(); L = src.split('\n'); py = f.endswith('.py'); i = 0; pw = '@playwright/test' in src
    FLOAT = re.compile(r'(?:^|[;{]\s*)(?!\s*(?:await|return)\b)\s*(?:(?:const|let|var)\s+(\w+)\s*=\s*)?(expect(?:\.soft)?\([^;]*?\)\s*\.(?:resolves|rejects)\.[^;]*|expect\.poll\([^;]*|test\.step\([^;]*' + (r'|expect(?:\.soft)?\([^;]*?\)' + WEB + '[^;]*' if pw else '') + ')', re.M)
    while i < len(L):
        m = re.match(r'^(\s*)(?:(?:it|test)(?:\.(?:each|concurrent|failing)\b[^(]*)?\s*\(|(?:async\s+)?def\s+test\w*\s*\()', L[i])
        if not m: i += 1; continue
        ind = m.group(1); j = i + 1
        end = (lambda s: s.strip() and len(s) - len(s.lstrip()) <= len(ind)) if py else (lambda s: re.match('^' + re.escape(ind) + r'\}', s))
        if not py:                                   # a signature split over lines: the body opens at the first `=> {` / `) {`
            while j - 1 < len(L) and not re.search(r'(?:=>|\))\s*\{\s*$', L[j - 1]): j += 1
        while j < len(L) and not end(L[j]): j += 1
        body = '\n'.join(L[i:j + 1]); ms = [x.group(1) for x in MJ.finditer(body)]; k = []
        if py:
            a = re.findall(r'^\s*assert\b|\.assert_\w+\(|pytest\.raises|self\.assert\w+\(', body, re.M)
            k += ['no-assertion'] if not a else ['interaction-only'] if all(x.startswith('.assert_') for x in a) else []
        elif not ms and not OTHER.search(body) and not re.search(r'\bexpect\(|\bassert', body): k.append('no-assertion')
        elif ms and not OTHER.search(body):
            if all(CALL.match(x) for x in ms): k.append('interaction-only' + ('' if re.search(r'CalledWith\(|not\.toHaveBeenCalled', body) else ':count-only'))
            elif all(x.endswith('Snapshot') for x in ms): k.append('snapshot-only')
            elif all(WEAK.match(x) for x in ms) and not EXIST.search(body): k.append('weak-sole')
        if not py:
            k += ['floating-async' for s in FLOAT.finditer(body) if not (s.group(1) and re.search(r'\b(?:await|return)\s+' + s.group(1) + r'\b', body))]
        for x in k: print('%s\t%s:%d\t%s' % (x, f, i + 1, L[i].strip()[:100]))
        i = j + 1
PY
)
rg '\.(?:[cm]?[jt]sx?|py)$' "$TMP/files" | tr '\n' '\0' | xargs -0 -r python3 "$TMP/census.py" > "$TMP/census.tsv"; cut -f1 "$TMP/census.tsv" | sort | uniq -c
h 1b 'cases with no assertion, or only a weak one'
rg '^(?:no-assertion|weak-sole)\t' "$TMP/census.tsv"
h 1c 'no-op and always-true assertions'
rg -n --pcre2 '^\s*(?:Assertions\.)?assertThat\((?:[^()]|\((?:[^()]|\([^()]*\))*\))*\)\s*;|\bverify\(\s*\w+\s*\)\s*;|\bverify\(\s*\w+\.\w+\(|\.assert_(?:called|called_once|not_called|awaited)\w*\s*$|^\s*(?:expect\s*\((?:[^()]|\([^()]*\))*\)|is_expected)\s*(?:#.*)?$|#\[should_panic\s*\]|\braises\(\s*(?:Exception|BaseException)\s*\)|^\s*assert\s*\(.+,\s*[rbuf]?["\x27][^"\x27]*["\x27]\s*\)\s*$|\.assert(?:True|False)\(\s*[^,()]+(?:\([^()]*\))?\s*,(?!\s*(?:[\x27"]|[rfbu][\x27"]|msg\s*=))|\bexpect\(\s*(true|false|null|\d+)\s*\)\.(?:toBe|toEqual)\(\s*\1\s*\)|\b(?:assert|require)\.(?:Equal|EqualValues|Exactly)\(\s*\w+\s*,\s*([\w.]+)\s*,\s*\2\s*[,)]|\$this->assert(?:True|False)\(\s*(?:true|false)\s*\)|\bassert!\(\s*true\s*\)' "${T[@]}" -g '**/*.rs' "${V[@]}" . | "${NC[@]}"

# 2. §2 interaction-only: census rows `interaction-only` (args pinned or a negative call check) and `…:count-only` (2a);
#    JVM / Ruby / Go files whose only checks are verify / receive / mock expectations (2b).
h 2a 'interaction-only cases'
rg '^interaction-only' "$TMP/census.tsv"
h 2b 'files whose only checks are calls: JVM, Ruby, Go'
rg -l --pcre2 '\bverify\(|\bto\s+(?:have_)?receive\b|\.AssertExpectations\(|\.EXPECT\(\)' "${T[@]}" "${V[@]}" . | tr '\n' '\0' | xargs -0 -r rg --files-without-match --pcre2 '\bassert(?:That|Equals|True|False|Eq)\w*\s*\(|\bassert\.\w+\(|\brequire\.\w+\(|\.to\s+(?:eq|eql|equal|match|include|be_\w+)\b|\bisEqualTo\('

# 3. §3 unreached or un-awaited: census `floating-async` (3a); an `expect` inside a catch whose own case holds no guard
#    (`fail(`, a `throw new` before or after the catch, `.toThrow`, `.rejects`, `expect.assertions`, or a catch that returns a
#    value its caller asserts): the window is the enclosing case or helper, so a sibling case's guard never hides it (3b);
#    an `expect` in a callback that may never run (3c); assertions in a loop or branch (3d); Python assert in except, a raises block with trailing statements, assert on an un-awaited call in an async test (3e); JUnit 4
#    `expected=`, un-awaited .NET async asserts, async void tests, Go t.Fatal / require in a goroutine (3f).
h 3a 'floating async assertions'
rg '^floating-async' "$TMP/census.tsv"
h 3b 'expect inside a catch with no guard'
rg -n -U --pcre2 'catch\s*(?:\([^)]*\))?\s*\{[^{}]*\bexpect\(' "${T[@]}" "${V[@]}" . | rg --pcre2 '^[^:]+:\d+:\s*(?:\}\s*)?catch\b' | python3 -c '
import re, sys
G = re.compile(r"\bfail\(|(?:^|[;{])\s*throw\s+new\b|\.toThrow|\.rejects\b|expect\.assertions\(", re.M)
ind = lambda s: len(s) - len(s.lstrip())
for l in sys.stdin:                                  # the window is the enclosing case or helper, before AND after the catch
    f, n, _ = l.split(":", 2); L = open(f, errors="replace").read().split("\n"); c = int(n) - 1; j = c
    while j > 0 and not (L[j].strip() and ind(L[j]) < ind(L[c]) and re.search(r"\{\s*$", L[j])): j -= 1
    k = j + 1
    while k < len(L) and not (L[k].strip() and ind(L[k]) <= ind(L[j]) and L[k].lstrip().startswith("}")): k += 1
    e = c + 1
    while e < k and not (L[e].strip() and ind(L[e]) <= ind(L[c])): e += 1
    if G.search("\n".join(L[j:c] + L[e:k + 1])) or re.search(r"^\s*return\s+[^;\s]", "\n".join(L[c:e]), re.M): continue
    print(l.rstrip() + ("  [file sets expect.hasAssertions]" if "expect.hasAssertions(" in "\n".join(L) else ""))'
h 3c 'expect inside a callback'
rg -n --pcre2 '\.(?:on|once|addEventListener|addListener|subscribe|then)\(.*=>\s*\{?\s*expect\(|\bset(?:Timeout|Immediate)\(\s*(?:\(\)\s*=>|function)\s*\{?\s*expect\(' "${T[@]}" "${V[@]}" . | "${NC[@]}"
h 3d 'expect inside a loop or a branch'
rg -n --pcre2 '^\s*(?:for\s*\(\s*(?:const|let)\s+\w+\s+of\b|[\w.]+\.forEach\(|if\s*\().*\bexpect\(' "${T[@]}" "${V[@]}" . | "${NC[@]}"
h 3e 'Python assert in a branch, a loop or an except'
rg -n -U --pcre2 '^\s+(?:if\s+[^\n]+|for\s+\w+(?:,\s*\w+)*\s+in\s+[^\n]+):\s*\n\s+assert\b|^\s*except\b[^\n]*:\s*\n\s+assert\b|with\s+pytest\.raises\([^\n]*\):\s*\n(\s+)[^\n]+\n\1(?!assert\b)\S' -g '**/{test_*,*_test}.py' "${V[@]}" . | "${NC[@]}"
h 3e-async 'Python: an un-awaited coroutine asserted'
rg -l --pcre2 '^\s*async\s+def\s+test' -g '**/{test_*,*_test}.py' "${V[@]}" . | tr '\n' '\0' | xargs -0 -r rg -n --pcre2 '^\s*assert\s+(?!await\b)(?:not\s+)?[\w.]+\('
h 3f 'JVM expected=, .NET un-awaited asserts'
rg -n --pcre2 '@Test\s*\(\s*expected\s*=|^(?![^\n]*\b(?:await|return)\s+Assert)[^\n]*\bAssert\.(?:ThrowsAsync|ThrowsAnyAsync)\b|\[(?:Fact|Theory|Test|TestMethod)\b[^\]]*\]\s*public\s+async\s+void\b' "${T[@]}" "${V[@]}" . | "${NC[@]}"
h 3f-go 'Go: fatal or require in a goroutine'
rg -n -U --pcre2 'go\s+func\s*\([^)]*\)\s*\{(?:(?!\n\s*\}\s*\(\)).){0,300}?\b(?:t\.(?:Fatal|Fatalf|FailNow|SkipNow)\(|require\.)' -g '**/*_test.go' "${V[@]}" .

# 4. §4 swallowed: try { … expect … } catch {} (4a); promise .catch that swallows, suppress(AssertionError), recover() in
#    a Go test, catch of AssertionError / Throwable, Mock(unsafe=True) (4b); Python assert in try with a passing except (4c).
h 4a 'try with an expect, catch empty'
rg -n -U --pcre2 'try\s*\{[^{}]*\bexpect\([^{}]*\}\s*catch\s*(?:\([^)]*\))?\s*\{\s*(?://[^\n]*\s*)*\}' "${T[@]}" "${V[@]}" . | rg --pcre2 '^[^:]+:\d+:\s*try\b'
h 4b 'promise .catch and other swallows'
rg -n --pcre2 '\.catch\(\s*(?:\(\s*\w*\s*\)|\w+)\s*=>\s*(?:\{\s*\}|undefined|null|void\s+0)\s*\)|\bsuppress\(\s*(?:AssertionError|Exception|BaseException)\b|\brecover\(\)|catch\s*\(\s*(?:final\s+)?(?:AssertionError|AssertionFailedError|Throwable|Error)\s+\w+\s*\)|\b(?:Mock|MagicMock|AsyncMock|create_autospec|patch(?:\.object)?)\([^)]*\bunsafe\s*=\s*True' "${T[@]}" "${V[@]}" . | "${NC[@]}"
h 4c 'Python assert in a try with a passing except'
rg -n -U --pcre2 'try:\n(?:[ \t]+.*\n)*?[ \t]+assert\b.*\n(?:[ \t]+.*\n)*?[ \t]*except(?:\s+\(?(?:Exception|BaseException|AssertionError)\b[^:]*)?:\s*\n[ \t]+(?:pass|\.\.\.|return|continue)\b' -g '**/{test_*,*_test}.py' "${V[@]}" .

# 5. §5 expected value from the code under test: the same call on both sides (5a); a mocked return echoed back (5b).
h 5a 'the same call on both sides'
rg -n -U --pcre2 'const\s+(\w+)\s*=\s*([\w.]+)\(([^()\n]*)\);\s*\n\s*expect\(\2\(\3\)\)\.\w+\(\1\)|\bexpect\(\s*([\w.]+)\(([^()\n]*)\)\s*\)\.(?:toBe|toEqual|toStrictEqual)\(\s*\4\(\5\)\s*\)' "${T[@]}" "${V[@]}" .
h 5b 'a mocked return echoed back'
rg -n -U --pcre2 'mock(?:Resolved|Return)Value(?:Once)?\(([^()\n]+)\)(?:[^\n]*\n){0,8}?[^\n]*expect\([^;\n]*\)\.(?:resolves\.)?(?:toBe|toEqual|toStrictEqual)\(\1\)|(\w+)\.return_value\s*=\s*([^\n]+)\n(?:[^\n]*\n){0,8}?\s*assert\s+[^\n]*==\s*\3\s*$' "${T[@]}" "${V[@]}" . | rg --pcre2 '^[^:]+:\d+:'

# 6. §6 snapshots: census `snapshot-only` cases (6a); snapshot entries over 50 lines (6b); snapshot writing wired into
#    scripts or CI (6c).
h 6a 'snapshot-only cases'
rg '^snapshot-only' "$TMP/census.tsv"
h 6b 'snapshot entries over 50 lines'
rg --files -g '**/__snapshots__/*.snap' -g '!**/node_modules/**' . | tr '\n' '\0' | xargs -0 -r awk 'FNR==1{n=0} /^exports\[`/{if(n>50)print p" "n" lines"; p=FILENAME":"FNR; n=0} {n++} END{if(n>50)print p" "n" lines"}'
h 6c 'snapshot writing in scripts or CI'
rg -n --pcre2 '(?:jest|vitest|playwright\s+test|(?:npm|pnpm|yarn)\s+(?:run\s+)?test[\w:-]*)\b[^\n]*\s(?:-u\b|--updateSnapshot\b|--update-snapshots?\b)|--snapshot-update\b|\binsta\s+accept\b|INSTA_UPDATE\s*[=:]\s*["\x27]?(?:always|new)|UPDATE_SNAPSHOTS?\s*[=:]\s*["\x27]?(?:1|true)' --hidden -g '**/package.json' -g '**/*.{yml,yaml,toml,sh,mk}' -g '**/Makefile' -g '**/Jenkinsfile' "${V[@]}" .
} | awk -v np="$_np" 'function e(){if(t!=""&&!index(np," " id " "))z=z" "id} /^== /{e(); t=$0; id=$2; next} $0==""{next} {if(t!=""){print "\n" t; t=""} print} END{e(); print "\nRan, no hits:" (z==""?" none":z)}'
sort -u "$_nr"; rm -f "$_nr"
