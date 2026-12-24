#!/usr/bin/env bash
# error-handling-scan.sh: candidates for failures the code hides, by class (1 to 7). Read-only; prints groups of <file:line>, never a finding.
# Usage: error-handling-scan.sh [root]     Exit: 0 ran, 2 bad root, 3 ripgrep missing or built without PCRE2.
# Works with bash 3.2. The page (SKILL.md) says how to read each group.
set -u
export LC_ALL=C
cd "${1:-.}" 2>/dev/null || { echo "no such folder: ${1:-.}" >&2; exit 2; }
rg --pcre2-version >/dev/null 2>&1 || { echo "NOT-RUN: every group (ripgrep with PCRE2 is not installed). Search by hand with the page's class list."; exit 3; }
W=$(mktemp -d "${TMPDIR:-/tmp}/error-handling-scan.XXXXXX") || exit 2
trap 'rm -r "$W"' EXIT
say() { printf '\n== %s\n' "$1"; }
exec 3>&2 2>"$W/err"
echo "error-handling-scan: $PWD"
for t in eslint ruff golangci-lint pyright; do
  [ -x "node_modules/.bin/$t" ] || command -v "$t" >/dev/null 2>&1 || echo "NOT-RUN: $t (not installed): its rules did not look at this tree"
done
echo "files per language (0 = absent, so its groups say nothing):"
# Not production code: vendored, built, tests, specs, mocks, fixtures, stories, migrations, seeds, generated, catalogs, docs, ai/.
X=(-g '!**/node_modules/**' -g '!**/vendor/**' -g '!**/dist/**' -g '!**/build/**' -g '!**/.next/**' -g '!**/target/**' -g '!**/.venv/**' -g '!**/*.min.*'
   -g '!**/{test,tests,__tests__,spec,specs,e2e,__mocks__,mocks,fixtures,__fixtures__,testdata,stories,migrations,migrate,seeds,generated,__generated__,locales,i18n}/**'
   -g '!**/*.{spec,test,e2e-spec,mock,stories,test-data,fixture,fixtures}.*' -g '!**/{*_test,*_spec,test_*,conftest}.*' -g '!*.{md,mdx,json,lock,snap,map,svg,yml,yaml,sql,html}' -g '!docs/**' -g '!ai/**')
NC=(rg -v --pcre2 '^[^:]+:\d+:\s*(//|/\*|\*(\s|/|$)|#(?!\{)|<!--)')   # drops comment-only lines
Z='(?:\[\]|null|undefined|nil|None|false|False|0|\{\s*\}|""|\x27\x27)'  # a neutral "success" value
for t in js ts py go java kotlin cs ruby php rust; do printf '%-7s %s\n' "$t" "$(rg --files -t "$t" "${X[@]}" . | wc -l)"; done   # 0 = lane absent

# 0. Context: 0a the error primitives every verdict reads (global filter, boundary, process hooks, error tracker);
#    0b the analyzer rules already configured (a configured rule owns its class: its hits are the tool's, not this grep's).
say '0a error primitives: global filter, boundary, process hooks'
rg -n --pcre2 '@Catch\(|implements\s+ExceptionFilter|\bsetErrorHandler\(|process\.on\(\s*["\x27](?:unhandledRejection|uncaughtException)|\bErrorBoundary\b|componentDidCatch|@(?:ControllerAdvice|RestControllerAdvice|ExceptionHandler)\b|\brescue_from\b|set_exception_handler\(|\bexception_handler\(|add_exception_handler\(|\bSentry\.init\(|\bsys\.excepthook\b|app\.use\(\s*\(\s*err\b' "${X[@]}" . | "${NC[@]}"
say '0b analyzer rules already configured'
rg -n --pcre2 'no-floating-promises|no-misused-promises|(?:recommended|strict)TypeChecked|projectService|\bno-empty\b|preserve-caught-error|only-throw-error|\b(?:errcheck|errorlint|bodyclose|nilerr|wrapcheck)\b|\b(?:BLE001|S110|S112|E722|B904|RUF006|SIM115)\b|\bTRY\d{3}\b|EmptyCatch|CatchAndPrintStackTrace|\bCA(?:1031|2000|2200)\b|VSTHRD1\d\d|SuppressedException|unhandled-rejections' -g '{eslint.config.*,.eslintrc*,package.json,pyproject.toml,setup.cfg,ruff.toml,.ruff.toml,.golangci.*,*.csproj,Directory.Build.props,.editorconfig,.rubocop.yml,build.gradle*,pom.xml,phpstan.neon*,Cargo.toml,clippy.toml}' -g '!**/node_modules/**' .

# 1. A handler that drops the error: 1a empty or comment-only (every stack); 1b a body that never reads the caught
#    value (brace stacks, Go `if err != nil`, Python `except … as e`) or a binding-less `catch {` with no throw.
say '1a handler that is empty or comment-only'
rg -n -U --pcre2 '\bcatch\s*(?:\([^()\n]*\))?\s*\{(?=\s*(?:(?://[^\n]*|/\*(?:[^*]|\*(?!/))*\*/)\s*)*\})|^[ \t]*except\b[^\n:]*:(?=[ \t]*(?:(?:#[^\n]*)?\n(?:[ \t]*(?:#[^\n]*)?\n)*[ \t]*)?(?:pass|\.\.\.|continue)\b)|^[ \t]*rescue\b[^\n]*(?=\n[ \t]*end\b)|\brescue\s+nil\b|\bif\s+err\s*!=\s*nil\s*\{(?=\s*\})|\.catch\(\s*(?:(?:\(\s*\w*\s*\)|\w+)\s*=>\s*(?:\{\s*\}|undefined|null|void\s+0)|noop|_\.noop)\s*\)' "${X[@]}" . | "${NC[@]}"
say '1b handler that never reads what it caught'
rg -n -U --pcre2 '\bcatch\s*\(\s*(?:[\w.\\|]+\s+)?\$?(\w+)(?:\s*:\s*[\w.]+)?\s*\)\s*\{(?=(?:(?://[^\n]*|/\*(?:[^*]|\*(?!/))*\*/)|\s)*[^\s}/])(?=(?:(?!\b\1\b)[^{}])*\})|\bcatch\s*\{(?=(?:(?!\bthrow\b)[^{}])+\})|\bif\s+err\s*!=\s*nil\s*\{(?=(?:(?!\berr\b)[^{}])+\})|^([ \t]*)except\b[^\n]*\bas\s+(\w+)\s*:(?=[ \t]*(?:#[^\n]*)?\n(?>(?:\2[ \t]+(?![^\n]*\b\3\b)[^\n]*|[ \t]*)\n)+(?!\2[ \t]+\S))' "${X[@]}" . | "${NC[@]}"

# 2. A failure turned into a success-shaped value: 2a a handler that returns or sets an empty / neutral value or answers 2xx;
#    2b a Go error branch that returns nil.
say '2a failure turned into an empty value or a 2xx'
rg -n -U --pcre2 '\bcatch\s*(?:\([^()\n]*\))?\s*\{(?=(?:[^{}]|\{[^{}]*\})*?(?:\breturn\s+(?:'"$Z"'|Optional\.empty\(\)|Collections\.empty\w*\(\)|List\.of\(\))\s*;?\s*\}|\.status\(\s*2\d\d\s*\)|\b(?:ok|success)\s*:\s*true\b))|\.catch\(\s*(?:\(\s*\w*\s*\)|\w+)\s*=>\s*(?:\(?\s*'"$Z"'\s*\)?|set\w+\(\s*'"$Z"'\s*\)|\{(?=[^{}]{0,200}?\b(?:return\s+'"$Z"'|set\w+\(\s*'"$Z"'\s*\))))|^([ \t]*)except\b[^\n]*:(?=[ \t]*(?:#[^\n]*)?\n(?:\1[ \t]+[^\n]*\n){0,4}?\1[ \t]+return\s+(?:None|False|0|\[\]|\{\}|""|\x27\x27|set\(\))[ \t]*$)' "${X[@]}" . | "${NC[@]}"
say '2b Go error branch that returns nil'
rg -n -U --pcre2 '\bif\s+err\s*!=\s*nil\s*\{(?=\s*(?://[^\n]*\s*)*return\s+(?:nil|false|0|""|(?:nil|false|0|""|\w+\{\}),\s*nil)\s*\})' -t go "${X[@]}" . | "${NC[@]}"

# 3. A failure signal never read: 3a Go errors assigned to `_`; 3b Rust `let _ =` / `.ok();`; 3c an HTTP response body
#    parsed with no status check in between (fetch / requests / httpx / net/http); 3d subprocess without check=; 3e a
#    Node-style callback whose err is never read.
say '3a Go error assigned to _'
rg -n --pcre2 '^\s*_\s*(?:,\s*_\s*)?=\s*[\w.]+\(' -t go "${X[@]}" . | "${NC[@]}"
say '3b Rust result discarded'
rg -n --pcre2 '^\s*let\s+_\s*=\s*[^;]*\(|\.ok\(\)\s*;' -t rust "${X[@]}" . | "${NC[@]}"
say '3c HTTP body read with no status check'
rg -n -U --pcre2 '(?:(?<![\w.$])fetch|\b(?:requests|httpx)\.(?:get|post|put|patch|delete|request)|\bhttp\.(?:Get|Post|PostForm|Head)|\.Do)\((?=(?:(?!\.ok\b|\.status(?:Code|_code)?\b|\bStatusCode\b|raise_for_status|throwHttpErrors|validateStatus|\n\}|\n[ \t]*\n[ \t]*(?:export\s+)?(?:async\s+)?(?:function|def|func)\b)[\s\S])*?(?:\.(?:json|text|blob|arrayBuffer)\(\)|io\.ReadAll\(\s*\w+\.Body|json\.NewDecoder\(\s*\w+\.Body))' "${X[@]}" . | "${NC[@]}"
say '3d subprocess without check'
rg -n -U --pcre2 '\bsubprocess\.(?:run|call)\((?=(?:(?!\bcheck\s*=)[^()]|\([^()]*\))*\))|\bos\.system\(' -t py "${X[@]}" . | "${NC[@]}"
say '3e callback whose err is never read'
rg -n -U --pcre2 '(?:\bfunction\s*\w*\s*)?\(\s*(err|error)\s*(?::\s*[\w.|<> ]+)?\s*,\s*[^()]*\)\s*(?:=>)?\s*\{(?=(?:(?!\b\1\b)[^{}])*\})' -t js -t ts "${X[@]}" . | "${NC[@]}"

# 4. An async failure nobody observes: 4a async callbacks handed to APIs that drop the promise, dangling tasks, async void;
#    4b `.map(async` not collected by Promise.all / await / return; 4c a `.then(` chain started as a statement with no `.catch(`;
#    4d a promise discarded with `void` inside a function (`void` also silences no-floating-promises: its ignoreVoid default).
say '4a async callback or task nobody awaits'
rg -n --pcre2 '\.(?:forEach|forEachRight)\(\s*async\b|\bnew\s+Promise\(\s*async\b|\b(?:setTimeout|setInterval|setImmediate|queueMicrotask)\(\s*async\b|^\s*asyncio\.(?:create_task|ensure_future)\(|^\s*(?:self\.)?\w*loop\.create_task\(|\basync\s+void\s+\w+\s*\((?![^)]*EventArgs)|\bGlobalScope\.(?:launch|async)\b' "${X[@]}" . | "${NC[@]}"
#    4a′ an async listener registered as a STATEMENT. A `.once('key', async () => …)` that an arrow returns (`=> ctx.once(…)`) is a memoiser whose promise the caller awaits — not a listener (§ 88).
say '4a'\'' async event listener'
rg -n -U --pcre2 '(?<!=>\n)^[ \t]*(?:[\w$]+(?:\.[\w$]+)*)?\.(?:on|once|addListener|addEventListener)\(\s*["\x27][\w:.-]+["\x27]\s*,\s*async\b' "${X[@]}" . | "${NC[@]}"
say '4b map(async) not collected'
rg -n -U --pcre2 '(?:(?<=[;{}]\n)|\A)[ \t]*(?!(?:return|await|yield|const|let|var|this\.\w+\s*=)\b)(?![^\n]*\bPromise\.\w+\()[^\n]*?\.(?:map|flatMap)\(\s*async\b' -t js -t ts "${X[@]}" . | "${NC[@]}"
say '4c then-chain with no catch'
rg -n -U --pcre2 '(?:(?<=[;{}]\n)|\A)([ \t]*)(?!(?:return|await|yield|const|let|var|export|void|throw)\b)(?![\w$.]+\(\s*(?:async\s+)?(?:\([^()]*\)|\w+)\s*=>)(?:this\.)?[\w$]+(?:\.[\w$]+)*\((?=(?:(?!\.catch\(|;[ \t]*$|\{[ \t]*$)[\s\S]){0,300}?\.then\((?:(?!\.catch\()[\s\S]){0,300}?;[ \t]*$)' -t js -t ts "${X[@]}" . | "${NC[@]}"
#    Not 4d (§ 89): a framework reply (`void reply.status(…).send(…)` — Fastify's own dispatch handles a rejection), a TanStack
#    cache call (`invalidateQueries`, `refetch`, `prefetchQuery`, …: errors land in the query cache), a confirm dialog helper.
say '4d promise discarded with void'
rg -n --pcre2 '^[ \t]+void\s+(?!(?:this\.)?(?:reply|res|response)\.(?:status|code|send|header|headers|type|redirect|hijack)\b)(?![\w$.]*\.(?:invalidateQueries|refetch\w*|prefetch\w*|cancelQueries|resetQueries|ensureQueryData)\()(?!(?:ask)?[Cc]onfirm\w*\()(?:this\.)?[\w$]+(?:\.[\w$]+)*\((?![^\n]*\.catch\()' -t js -t ts "${X[@]}" . | "${NC[@]}"

# 5. Catch-everything: bare except / BaseException / Exception, suppress(Exception), catch Throwable / Exception /
#    RuntimeException, C# catch (Exception), rescue Exception / bare rescue, PHP catch (\Throwable).
say '5 catch-everything'
rg -n --pcre2 '^\s*except\s*:|^\s*except\s+\(?\s*(?:BaseException|Exception)\b|\bsuppress\(\s*(?:BaseException|Exception)\b|\bcatch\s*\(\s*(?:final\s+)?(?:java\.lang\.)?(?:Throwable|Exception|RuntimeException|Error)\s+\w+\s*\)|\bcatch\s*\(\s*\w+\s*:\s*(?:Throwable|Exception)\s*\)|\bcatch\s*\(\s*(?:System\.)?Exception(?:\s+\w+)?\s*\)|\brescue\s+(?:Exception|StandardError)\b|^\s*rescue\s*(?:=>\s*\w+)?\s*$|\bcatch\s*\(\s*\\?(?:Throwable|Exception)\s+\$\w+\s*\)' "${X[@]}" . | "${NC[@]}"

# 6. The cause or the outcome rewritten: 6a a new error thrown inside a catch without the caught one as cause;
#    6b Python raise inside except without `from`; 6c errors compared by text, Go %v; 6d return/throw in finally,
#    InterruptedException swallowed.
say '6a new error without the cause'
rg -n -U --pcre2 '\bcatch\s*\(\s*(?:[\w.\\|]+\s+)?\$?(\w+)(?:\s*:\s*[\w.]+)?\s*\)\s*\{(?:[^{}]|\{[^{}]*\})*?\K\bthrow\s+new\s+\w++(?=\()(?=(?:(?!\bcause\b|[(,]\s*\$?\1\s*[,)])[^;])*\)\s*;)' "${X[@]}" . | "${NC[@]}"
say '6b Python raise without from'
rg -n -U --pcre2 '^([ \t]*)except\b[^\n]*:[ \t]*\n(?:\1[ \t]+[^\n]*\n|[ \t]*\n)*?\1[ \t]+\Kraise\s+\w+(?:\.\w+)*\((?![^\n]*\bfrom\b)[^\n]*$' -t py "${X[@]}" . | "${NC[@]}"
say '6c error matched by text, or Go %v'
rg -n --pcre2 'Errorf\([^)]*%v[^)]*\berr\b|\berr\.Error\(\)\s*[!=]=|strings\.Contains\(\s*err\.Error\(\)|\b(?:e|err|error|ex|exc)\.message\s*(?:[!=]==?|\.(?:includes|startsWith|endsWith|match)\()|\bstr\((?:e|err|exc|ex)\)\s*(?:==|!=|\bin\b)|\bgetMessage\(\)\.(?:equals|contains|startsWith)\(' "${X[@]}" . | "${NC[@]}"
say '6d return or throw in finally; interrupt swallowed'
rg -n -U --pcre2 '\bfinally\s*\{(?:[^{}]|\{[^{}]*\})*?\K\b(?:return|throw)\b|^([ \t]*)finally\s*:[ \t]*\n(?:\1[ \t]+[^\n]*\n)*?\1[ \t]+\K(?:return|break|continue)\b|\bcatch\s*\(\s*(?:final\s+)?InterruptedException\s+\w+\s*\)\s*\{(?=(?:(?!\binterrupt\(\)|\bthrow\b)[^{}])*\})' "${X[@]}" . | "${NC[@]}"

# 7. Paired state the error path skips: 7a a lock / semaphore taken with no defer or finally visible, a file opened for
#    writing outside with / try-with-resources / using; 7b a busy flag set true in a file with no `finally`.
say '7a lock, or file opened for writing, with no release on the error path'
rg -n -U --pcre2 '^[ \t]*[\w.]+\.R?Lock\(\)(?=[ \t]*\n(?![ \t]*defer\b))|^(?![ \t]*(?:async\s+)?with\b)[^#\n]*(?<![\w.])open\([^)\n]*["\x27][wax]b?\+?["\x27]|^(?![ \t]*(?:try\s*\(|using\b))[^\n]*=\s*new\s+(?:FileOutputStream|FileWriter|BufferedWriter|PrintWriter|OutputStreamWriter|RandomAccessFile|FileStream|StreamWriter)\(|^[ \t]*[\w.]+\.(?:lock|acquire)\(\)\s*;?[ \t]*$|^\s*(?:const|let|var)\s+\w+\s*=\s*await\s+[\w.]+\.(?:acquire|lock)\(' -g '!*.{sh,bash}' "${X[@]}" . | "${NC[@]}"
say '7b busy flag set in a file with no finally'
B='\bset(?:Is)?(?:Loading|Submitting|Saving|Pending|Busy|Processing|Fetching)\(\s*true\s*\)|\b(?:this\.)?(?:is)?(?:loading|submitting|saving|pending|busy|processing|inFlight)\s*=\s*true\b'
rg -l0 --pcre2 "$B" "${X[@]}" . | xargs -0 -r rg -l0 --files-without-match --pcre2 '\bfinally\b' | xargs -0 -r rg -H -n --pcre2 "$B"

exec 2>&3
if [ -s "$W/err" ]; then echo; echo "== FAILED searches: these groups are blocked, never clean"; sort -u "$W/err" | head -20; exit 1; fi
exit 0
