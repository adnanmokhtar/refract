#!/usr/bin/env bash
# test-double-scan: prints candidate lines, group by group. A hit is a line to read, never a finding.
# Usage: bash test-double-scan.sh [root]    (default: the current directory)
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
command -v python3 >/dev/null 2>&1 || { echo "NOT-RUN: the groups that need python3 (none)" >> "$_nr"; _np=" none "; python3() { cat >/dev/null 2>&1 </dev/null; return 127; }; }
h() { _g="$1"; printf '\n== %s  %s\n' "$1" "$2"; }
rg() { command rg "$@"; local r=$?; [ "$r" -ne 2 ] || echo "NOT-RUN: group $_g (rg failed; its error is above, and any hits are partial)" >> "$_nr"; return "$r"; }

{
X=(-g '!**/node_modules/**' -g '!**/vendor/**' -g '!**/dist/**' -g '!**/build/**' -g '!**/.next/**' -g '!**/target/**' -g '!**/.venv/**'
   -g '!**/*.min.*' -g '!**/__snapshots__/**' -g '!**/docs/**' -g '!ai/**' -g '!**/{load,loadtest,k6,benchmarks}/**')
TJ=(-g '*.{test,spec,e2e-spec,cy}.{js,jsx,ts,tsx,mjs,cjs,mts,cts}' -g '**/{__tests__,test,tests,e2e,cypress,playwright}/**/*.{js,jsx,ts,tsx,mjs,cjs,mts,cts}')
TO=(-g 'test_*.py' -g '*_test.py' -g 'conftest.py' -g '**/tests/**/*.py' -g '*_test.go' -g '**/src/test/**/*.{java,kt}' -g '*{Test,Tests,IT}.{java,kt,cs}'
    -g '*_spec.rb' -g '**/spec/**/*.rb' -g '*_test.rb' -g '*Test.php' -g '**/tests/**/*.{php,rs}' -g '**/*.Tests/**/*.cs')
# Shipped code only (5, 6): tests, fixtures, mocks, stories, seeds, migrations and generated code dropped.
XP=(-g '!**/{test,tests,__tests__,spec,e2e,__mocks__,mocks,fixtures,__fixtures__,testdata,seeds,seeders,migrations,stories,storybook,generated,__generated__}/**'
    -g '!**/*.{test,spec,e2e-spec,cy,stories,mock,mocks,fixture,fixtures,test-data,test-utils,test-helpers}.*' -g '!**/{test_*,*_test,conftest}.*' -g '!**/*{Test,Tests,IT}.{java,kt,cs}'
    -g '!**/*.{md,mdx,json,lock,snap,yml,yaml,svg,map,sql,txt,csv}')
NC=(rg -v --pcre2 '^[^:]+:\d+:\s*(//|/\*|\*(\s|/|$)|#(?!\{)|<!--)')   # drops comment-only lines

# 0. Context, not a detector. 0a: double-reset and strictness settings in runner config; 0b: the test-side engines and
#    harnesses in the manifests (the production engine comes from refute-before-report.md § 2, grep G1).
h 0a 'mock reset and strictness settings'
rg -n --pcre2 '\b(?:restoreMocks|resetMocks|clearMocks|automock|mockReset|unstubGlobals)\b\s*:|\bstrictness\b|STRICT_STUBS|MockBehavior\.Strict' -g '*{jest,vitest}*.config.*' -g 'package.json' -g '{pytest.ini,pyproject.toml,setup.cfg}' -g '**/src/test/resources/**' "${X[@]}" .
h 0b 'real engines on the test side'
rg -n --pcre2 '\b(?:testcontainers|@testcontainers/\w+|PostgreSqlContainer|MySqlContainer|MongoDBContainer|@electric-sql/pglite|pg-mem|better-sqlite3|sqlite3|mongodb-memory-server|com\.h2database|hsqldb|Microsoft\.EntityFrameworkCore\.(?:InMemory|Sqlite)|pytest-postgresql|testing\.postgresql|dockertest)\b' -g 'package.json' -g '{pyproject.toml,requirements*.txt,setup.cfg,Pipfile}' -g '{pom.xml,build.gradle*,go.mod,Gemfile,composer.json}' -g '*.csproj' "${X[@]}" .

# 1. The double replaces the SUT. 1a JS/TS: a mocked path whose basename is the test file's own subject; 1b JS/TS: a module
#    auto-mocked AND imported by the same test; 1c Python: the patched name is called in the test body; 1d JVM: a spied SUT.
h 1a 'the mocked path is the file under test'
rg -l0 --pcre2 '\b(?:jest|vi)\.(?:mock|doMock)\(' "${TJ[@]}" "${X[@]}" . | while IFS= read -r -d '' f; do b=$(basename "$f" | sed -E 's/\.(test|spec|e2e-spec)\.[cm]?[jt]sx?$//'); rg -Hn --pcre2 "\b(?:jest|vi)\.(?:mock|doMock)\(\s*['\"\x60][^'\"\x60]*/\Q$b\E(?:\.[cm]?[jt]sx?)?['\"\x60]" "$f"; done
h 1b 'auto-mocked and imported by the same test'
rg -l0 --pcre2 '\b(?:jest|vi)\.mock\(\s*([\x27"])[^\x27"]+\1\s*\)' "${TJ[@]}" "${X[@]}" . | while IFS= read -r -d '' f; do rg -o --no-filename --pcre2 '\b(?:jest|vi)\.mock\(\s*([\x27"])\K[^\x27"]+(?=\1\s*\))' "$f" | while IFS= read -r m; do rg -Hn --pcre2 "^import\s+(?!type\b)[^;]*\bfrom\s+['\"]\Q$m\E['\"]" "$f"; done; done
h 1c 'Python: the patched name is then called'
rg -n -U --pcre2 '@patch(?:\.object)?\(\s*["\x27]([\w.]+)\.(\w+)["\x27][^\n]*\)\s*\n(?:\s*@[^\n]*\n)*\s*(?:async\s+)?def\s+test\w*\([^)]*\)[^\n]*:(?:\n(?!\s*(?:async\s+)?def\s)[^\n]*)*?\b\2\(|with\s+patch\(\s*["\x27][\w.]+\.(\w+)["\x27][^\n]*:\s*\n(?:\s+[^\n]*\n){0,15}?\s+[^\n]*\b\3\(' "${TO[@]}" "${X[@]}" .
h 1d 'JVM: a spy that is also the subject'
rg -n -U --pcre2 '@Spy\b[^\n]*\n\s*@InjectMocks\b|@InjectMocks\b[^\n]*\n\s*@Spy\b|@(?:Spy|SpyK)\b[^\n]*\n\s*@(?:InjectMocks|InjectMockKs)\b' "${TO[@]}" "${X[@]}" .

# 2. Doubles the type system cannot check: 2a TS literals or `as any` cast to a collaborator; 2b other stacks' loose doubles.
h 2a 'TS literals cast to a collaborator'
rg -n -U --pcre2 '(?:new\s+[A-Z]\w*\([^;]{0,300}?|useValue\s*:\s*(?:\{[^{}]{0,400}\}|\w+)\s*|\}\s*\)?\s*)\bas\s+(?:any\b|unknown\s+as\s+\w*(?:Repository|Repo|Port|Service|Producer|Consumer|Gateway|Client|Adapter|Provider|Store|Queue|Bus|Publisher|Mailer|Sender|Directory|Gate|Guard|Dao|Api)\b)' "${TJ[@]}" "${X[@]}" . | rg --pcre2 '\bas\s+(?:any|unknown)\b'
h 2b 'loose doubles: other stacks'
rg -n --pcre2 '\b(?:Magic|Async)?Mock\(\s*\)(?!\.)|\bmock\.(?:Magic|Async)?Mock\(\s*\)|mockk<[^>]+>\(\s*relaxed\s*=\s*true|MockBehavior\.Loose|RETURNS_DEEP_STUBS|\blenient\(\)|\bmock\.Anything\b|\.Maybe\(\)|\.AnyTimes\(\)|Mock\(\s*unsafe\s*=\s*True' "${TO[@]}" "${X[@]}" . | "${NC[@]}"

# 3. Doubles of what the project does not own: 3a module mocks of drivers, SDKs and the framework; 3b casts to third-party
#    persistence and I/O types; 3c other stacks' patches of client libraries; 3d hand-written HTTP mock bodies.
h 3a 'driver, SDK and framework modules mocked'
rg -n --pcre2 '\b(?:jest|vi)\.mock\(\s*[\x27"](?:axios|node-fetch|undici|got|ky|fs|fs/promises|node:fs(?:/promises)?|pg|mysql2(?:/promise)?|mongoose|mongodb|@prisma/client|typeorm|sequelize|knex|drizzle-orm|@mikro-orm/[\w-]+|ioredis|redis|bullmq|@aws-sdk/[\w-]+|@google-cloud/[\w-]+|stripe|nodemailer|twilio|firebase-admin|@nestjs/[\w-]+)[\x27"]' "${TJ[@]}" "${X[@]}" .
h 3b 'casts to third-party types'
rg -n --pcre2 '\bas\s+(?:unknown\s+as\s+)?(?:EntityManager|SqlEntityManager|EntityRepository<|Repository<|PrismaClient|PrismaService|DataSource|Knex|Redis|Queue|S3Client|Stripe|Transporter|Pool|PoolClient|Db|MongoClient)\b' "${TJ[@]}" "${X[@]}" .
h 3c 'client libraries patched: other stacks'
rg -n --pcre2 '\bpatch(?:\.object)?\(\s*[\x27"](?:requests|httpx|urllib3?|boto3|botocore|sqlalchemy|redis|stripe|smtplib|psycopg2?|socket)\b|\bmock\(\s*(?:EntityManager|JdbcTemplate|RestTemplate|WebClient|HttpClient|Session|DataSource|Connection)(?:::|\.)class\s*\)|\bmockk<(?:EntityManager|JdbcTemplate|RestTemplate|WebClient|HttpClient)>' "${TO[@]}" "${X[@]}" .
h 3d 'hand-written HTTP bodies'
rg -l0 --pcre2 '\bHttpResponse\.json\(\s*[\[{]|\bres\(\s*ctx\.json\(|\broute\.fulfill\(\s*\{|\bcy\.intercept\([^)\n]*,\s*\{|\bnock\([^)\n]*\)[^\n]*\.reply\(' "${TJ[@]}" "${X[@]}" . | xargs -0 -r rg -l --files-without-match --pcre2 '\bcreateOpenApiHttp\b|openapi-msw|\borval\b|\bsatisfies\s+\w+|paths\[[\x27"]/'

# 4. Engine substitution: 4a an emulated database in test config or tests; 4b the repository or ORM mocked in an
#    integration-named test; 4c commit-time behaviour a rolled-back test never reaches.
h 4a 'emulated database'
rg -n --hidden --pcre2 '\bsqlite3?\b|:memory:|jdbc:(?:h2|hsqldb):|\bnewDb\(|\bMongoMemoryServer\b|\bUseInMemoryDatabase\(|\bUseSqlite\(|\bbetter-sqlite3\b|\bpg-mem\b' "${TJ[@]}" "${TO[@]}" -g '*{test,testing}*.{properties,yml,yaml,json,cfg,ini,py,toml,env}' -g '.env.test*' -g '*{jest,vitest}*.config.*' "${X[@]}" . | "${NC[@]}"
h 4b 'repository or ORM mocked in an integration test'
rg -n --pcre2 'overrideProvider\(\s*\w*(?:Repository|Repo|EntityManager|PrismaService|DataSource|Dao)\b|provide\s*:\s*(?:getRepositoryToken\([^)]*\)|\w*(?:Repository|Repo|EntityManager|PrismaService|DataSource|Dao)\b)[^\n]*useValue|\b(?:jest|vi)\.mock\([^)\n]*(?:repositor|\brepo\b|dao)\w*|@MockBean\s+(?:private\s+)?\w*(?:Repository|Dao)\b|@MockitoBean\s+(?:private\s+)?\w*(?:Repository|Dao)\b|patch(?:\.object)?\([^)\n]*(?:repository|repo|session|objects)\b' -g '*.{e2e-spec,e2e,int,integration,it}.{js,ts}' -g '**/{e2e,integration,it}/**/*.{js,ts,py}' -g '**/*IT.{java,kt}' -g '**/tests/integration/**/*.py' "${X[@]}" .
h 4c 'transactional test with no flush: JVM'
rg -l0 --pcre2 '@DataJpaTest\b|@Transactional\b' -g '**/src/test/**/*.{java,kt}' "${X[@]}" . | xargs -0 -r rg -l --files-without-match --pcre2 '\bflush\(|saveAndFlush\(|TestTransaction\.end\('
h 4c-py 'on_commit never reached: Django'
[ -n "$(rg -l --pcre2 '\bon_commit\(' -g '*.py' "${XP[@]}" "${X[@]}" . | head -1)" ] && rg -l --pcre2 '\b(?:django\.test\.)?TestCase\b' -g 'test_*.py' -g '*_test.py' -g '**/tests/**/*.py' "${X[@]}" . | xargs -r rg -l --files-without-match --pcre2 'captureOnCommitCallbacks|django_capture_on_commit_callbacks|TransactionTestCase'

# 5. Test seams in shipped code: 5a test-mode branches, stack sniffing, a NODE_ENV set membership and a guard-off switch
#    (`THROTTLE_DISABLED`, `SKIP_AUTH`); 5b test helpers and `*.test-data` / `*.fixture` files imported by shipped code
#    (those files themselves are test code, never shipped: XP drops them).
h 5a 'test-mode branches in shipped code'
rg -n --pcre2 '\bNODE_ENV\b\s*[!=]==?\s*[\x27"\x60]test[\x27"\x60]|[\x27"\x60]test[\x27"\x60]\s*[!=]==?\s*process\.env\.NODE_ENV|\bprocess\.env\.(?:JEST_WORKER_ID|VITEST(?:_\w+)?|NODE_TEST\w*)\b|\bimport\.meta\.env\.(?:VITEST|MODE\s*[!=]==?\s*[\x27"]test)|\bsettings\.TESTING\b|[\x27"]pytest[\x27"]\s+in\s+sys\.modules|\bRails\.env\.test\?|\brunningUnitTests\(|\btesting\.Testing\(\)|\bnew\s+Error\(\)\.stack\b|\bprocess\.argv\b[^\n]*\b(?:jest|vitest|mocha|test)\b|\bif\s*\(\s*!?\s*(?:isTest(?:ing|Env|Mode)?|IS_TEST\w*)\s*(?:\(\s*\))?\s*\)|\.(?:has|includes)\(\s*(?:process\.env\.|\w+\.)?NODE_ENV\b|\b(?:[A-Z]+_)*(?:THROTTL\w*|RATE_?LIMIT\w*|CAPTCHA|CSRF|GUARDS?|SIGNATURE_CHECK|WEBHOOK_VERIFY\w*|AUTH_CHECK)_(?:DISABLED?|OFF|SKIP|BYPASS)\b|\b(?:SKIP|BYPASS)_(?:THROTTL\w*|RATE_?LIMIT\w*|AUTH\w*|CAPTCHA|CSRF|GUARDS?|SIGNATURE\w*|MFA|OTP)\b|\bDISABLE_(?:THROTTL\w*|RATE_?LIMIT\w*|CAPTCHA|CSRF|GUARDS?|SIGNATURE_CHECK)\b' "${XP[@]}" "${X[@]}" . | "${NC[@]}"
h 5b 'test helpers imported by shipped code'
rg -n --pcre2 "from\s+['\"][^'\"]*(?:/tests?/|/__mocks__/|/fixtures/|\.(?:test|spec|test-data|test-utils|test-helpers|fixtures?|mocks?)['\"])|require\(\s*['\"][^'\"]*(?:/tests?/|/__mocks__/|\.(?:test|spec|test-data|fixtures?|mocks?)['\"])|^\s*(?:from|import)\s+tests?\.\w+" "${XP[@]}" "${X[@]}" . | "${NC[@]}"

# 6. Special-cased test inputs in shipped code: 6a equality / conversion overrides that answer a constant; 6b comparisons in
#    shipped code against a literal the tests use that appears nowhere else in shipped code (lists written to $TMPDIR).
h 6a 'equality or conversion that answers a constant'
rg -n -U --pcre2 'def\s+__eq__\s*\([^)]*\)\s*(?:->\s*bool\s*)?:\s*\n\s*return\s+True\b|\bequals\s*\([^)]*\)\s*\{\s*\n?\s*return\s+true\s*;|\[Symbol\.toPrimitive\]\s*\(|\bvalueOf\s*\(\s*\)\s*\{\s*return\s+[\d\x27"]|\bfunc\s*\(\s*\w+\s+\*?\w+\s*\)\s*Equal\([^)]*\)\s*bool\s*\{\s*return\s+true\b' "${XP[@]}" "${X[@]}" .
TD="${TMPDIR:-/tmp}/tds"; Q='(?<![\w.$#-])\d{3,}(?:\.\d+)?(?![\w.])|(?<=["\x27])[^"\x27\n\s]{3,40}(?=["\x27])'
rg -o --no-filename --pcre2 "$Q" "${TJ[@]}" "${TO[@]}" "${X[@]}" . | sort -u > "$TD-test"
rg -o --no-filename --pcre2 "$Q" "${XP[@]}" "${X[@]}" . | sort | uniq -c | awk '$1==1{print $2}' > "$TD-once"
h 6b 'a literal the tests use, compared in shipped code'
rg -n -o --pcre2 '(?:[!=]==?|\bcase\s+)\s*\K(?:"[^"\n]{3,40}"|\x27[^\x27\n]{3,40}\x27|\d{3,}(?:\.\d+)?)(?![\w.])' "${XP[@]}" "${X[@]}" . | sed -E "s/:[\"']/:/; s/[\"']$//" | awk -F: 'FILENAME==ARGV[1]{t[$0]=1;next} FILENAME==ARGV[2]{o[$0]=1;next} {l=$0; sub(/^[^:]*:[^:]*:/,"",l)} (l in t)&&(l in o)' "$TD-test" "$TD-once" -
} | awk -v np="$_np" 'function e(){if(t!=""&&!index(np," " id " "))z=z" "id} /^== /{e(); t=$0; id=$2; next} $0==""{next} {if(t!=""){print "\n" t; t=""} print} END{e(); print "\nRan, no hits:" (z==""?" none":z)}'
sort -u "$_nr"; rm -f "$_nr"
