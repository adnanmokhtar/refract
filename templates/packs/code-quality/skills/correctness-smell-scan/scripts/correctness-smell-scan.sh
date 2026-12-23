#!/usr/bin/env bash
# correctness-smell-scan.sh: candidates for logic that is wrong for one input, by class (1 to 7). Read-only; prints groups of <file:line>, never a finding.
# Usage: correctness-smell-scan.sh [root]     Exit: 0 ran, 2 bad root, 3 ripgrep missing or built without PCRE2.
# Works with bash 3.2. The page (SKILL.md) says how to read each group.
set -u
export LC_ALL=C
cd "${1:-.}" 2>/dev/null || { echo "no such folder: ${1:-.}" >&2; exit 2; }
rg --pcre2-version >/dev/null 2>&1 || { echo "NOT-RUN: every group (ripgrep with PCRE2 is not installed). Search by hand with the page's class list."; exit 3; }
W=$(mktemp -d "${TMPDIR:-/tmp}/correctness-smell-scan.XXXXXX") || exit 2
trap 'rm -r "$W"' EXIT
say() { printf '\n== %s\n' "$1"; }
exec 3>&2 2>"$W/err"
echo "correctness-smell-scan: $PWD"
for t in eslint ruff golangci-lint phpstan rubocop; do
  [ -x "node_modules/.bin/$t" ] || command -v "$t" >/dev/null 2>&1 || echo "NOT-RUN: $t (not installed): its rules did not look at this tree"
done
echo "files per language (0 = absent, so its groups say nothing):"
# Not production code: vendored, built, tests, specs, mocks, fixtures, stories, migrations, seeds, generated, catalogs, docs, ai/.
X=(-g '!**/node_modules/**' -g '!**/vendor/**' -g '!**/dist/**' -g '!**/build/**' -g '!**/.next/**' -g '!**/target/**' -g '!**/.venv/**' -g '!**/*.min.*' -g '!**/*.d.ts'
   -g '!**/{test,tests,__tests__,spec,specs,e2e,__mocks__,mocks,fixtures,__fixtures__,testdata,stories,migrations,migrate,seeds,generated,__generated__,locales,i18n}/**'
   -g '!**/*.{spec,test,e2e-spec,mock,stories,test-data,fixture,fixtures}.*' -g '!**/{*_test,*_spec,test_*,conftest}.*' -g '!*.{md,mdx,json,lock,snap,map,svg,yml,yaml,sql,html}' -g '!docs/**' -g '!ai/**')
NC=(rg -v --pcre2 '^[^:]+:\d+:\s*(//|/\*|\*(\s|/|$)|#(?!\{)|<!--)')   # drops comment-only lines
M='(?i:price|amount|total|subtotal|cost|balance|fee|tax|vat|discount|refund|payout|charge|credit|debit|wallet|cents?|money|currency)'
for t in js ts py go java kotlin cs ruby php rust; do printf '%-7s %s\n' "$t" "$(rg --files -t "$t" "${X[@]}" . | wc -l)"; done   # 0 = lane absent

# 0. Context: 0a language versions and pinned zones (gate 3: Go loop variables, Node, Python; TZ=UTC in the image);
#    0b correctness rules already configured (a rule at error in CI owns its class); 0c date and decimal libraries in use.
say '0a language versions and pinned zones'
rg -n --pcre2 '^go\s+1\.\d+|"node"\s*:\s*"[^"]+"|requires-python|python_requires|^\s*(?:ENV\s+)?TZ\s*[=:]\s*["\x27]?\w|\buser\.timezone\b|InvariantGlobalization|"(?:typescript|eslint|typescript-eslint|@typescript-eslint/eslint-plugin|eslint-plugin-sonarjs|eslint-plugin-unicorn)"\s*:' -g '{go.mod,package.json,.nvmrc,pyproject.toml,setup.cfg,setup.py,Dockerfile*,docker-compose*.yml,compose*.yml,*.csproj,.env.example}' -g '!**/node_modules/**' .
say '0b correctness rules already configured'
rg -n --pcre2 '\b(?:eqeqeq|use-isnan|no-self-compare|no-constant-binary-expression|no-fallthrough|no-debugger|radix|no-loss-of-precision|switch-exhaustiveness-check|require-array-sort-compare|no-unsafe-enum-comparison|no-shadow|no-loop-func|exhaustive-deps|projectService|(?:recommended|strict)TypeChecked)\b|\b(?:B006|B008|B023|B031|B034|B905|DTZ\d{3}|DTZ|PLR1714|PLR0124|F632|E711|T100|RUF032)\b|\b(?:exhaustive|copyloopvar|durationcheck|gosec)\b|\b(?:MissingCasesInEnumSwitch|ReturnValueIgnored|BigDecimalEquals|JavaTimeDefaultTimeZone)\b|\bCA(?:1304|1305|1309|1311|1806)\b|Lint/Debugger' -g '{eslint.config.*,.eslintrc*,pyproject.toml,setup.cfg,ruff.toml,.ruff.toml,.golangci.*,*.csproj,Directory.Build.props,.editorconfig,.rubocop.yml,build.gradle*,pom.xml,phpstan.neon*,Cargo.toml,clippy.toml}' -g '!**/node_modules/**' .
say '0c date and decimal libraries in use'
rg -o --no-filename --pcre2 '\bfrom\s+["\x27]\K(?:luxon|date-fns(?:-tz)?|dayjs|moment(?:-timezone)?|@js-temporal/polyfill|temporal-polyfill|decimal\.js|big\.js|bignumber\.js|dinero\.js|currency\.js)(?=["\x27])|^\s*(?:from|import)\s+\K(?:zoneinfo|pytz|pendulum|arrow|decimal|babel)\b|"github\.com/shopspring/decimal"|\bjava\.math\.BigDecimal\b|\bNodaTime\b' "${X[@]}" . | sort | uniq -c

# 1. A result computed and thrown away: a pure or immutable call used as a statement. 1a JS/TS (statement start only);
#    1b Python; 1c Go; 1d Java / Kotlin; 1e C#; 1f Ruby non-bang methods.
say '1a JS/TS result computed and dropped'
rg -n -U --pcre2 '(?:(?<=[;{}]\n)|\A)[ \t]*(?!(?:return|await|yield|const|let|var|throw|export|if|else|case)\b)(?:this\.)?[\w$]+(?:\.[\w$]+|\[[^\]\n]+\])*\.(?:trim|trimStart|trimEnd|replace|replaceAll|concat|slice|toUpperCase|toLowerCase|padStart|padEnd|normalize|toSorted|toReversed|toSpliced|with|filter|plus|minus|startOf|endOf|setZone|toUTC)\([^;\n]*\)\s*;?\s*$' -t js -t ts "${X[@]}" . | "${NC[@]}"
say '1b Python result dropped'
rg -n --pcre2 '^\s*(?!(?:return|yield|await|print|assert|raise)\b)[\w.]+\.(?:strip|lstrip|rstrip|replace|lower|upper|casefold|title|capitalize|removeprefix|removesuffix|zfill|ljust|rjust|center|astimezone)\([^\n]*\)\s*$' -t py "${X[@]}" . | "${NC[@]}"
say '1c Go result dropped'
rg -n --pcre2 '^\s*(?:strings|bytes|filepath|path)\.(?:TrimSpace|Trim\w*|ToLower|ToUpper|Title|Replace\w*|Join|Clean|Fields)\(|^\s*append\(|^\s*\w+\.(?:Add|AddDate|Truncate|Round|In|UTC)\([^\n]*\)\s*$' -t go "${X[@]}" . | "${NC[@]}"
say '1d Java, Kotlin result dropped'
rg -n --pcre2 '^\s*[\w.]+\.(?:trim|strip|toUpperCase|toLowerCase|concat|substring|replace(?:All|First)?|plus\w+|minus\w+|with(?:Day\w*|Month|Year|Hour|Minute|Second|Nano)|setScale|stripTrailingZeros|negate)\([^;\n]*\)\s*;' -t java -t kotlin "${X[@]}" . | "${NC[@]}"
say '1e C# result dropped'
rg -n --pcre2 '^\s*[\w.]+\.(?:Trim\w*|Replace|ToUpper\w*|ToLower\w*|Substring|PadLeft|PadRight|Add(?:Days|Hours|Minutes|Seconds|Months|Years|Ticks|Milliseconds))\([^;\n]*\)\s*;' -t cs "${X[@]}" . | "${NC[@]}"
say '1f Ruby result dropped'
rg -n --pcre2 '^\s*@?\w+(?:\.\w+)*\.(?:strip|gsub|sub|downcase|upcase|squeeze|chomp|merge|compact|uniq|sort|sort_by|reverse|flatten|reject|select|map)(?:\([^\n]*\))?\s*$' -t ruby "${X[@]}" . | "${NC[@]}"

# 2. Equality, boolean and pattern logic: 2a JS loose ==/!= not against null; 2b NaN, an impossible typeof, x != a || x != b;
#    2c Python `is` on a literal, `== None`, `x == a or 'b'`; 2d JVM string ==, BigDecimal.equals, Go time.Time ==,
#    error text compared, PHP in_array without strict; 2e a literal assigned inside a condition, and a guard on `a.b + v`
#    followed by a write of `a.b = v` (the accumulator overwritten); 2f regex API traps, unparenthesised anchored
#    alternation in a validator, split on a metacharacter, a /g regex reused with .test().
say '2a loose == or !='
rg -n --pcre2 '(?<![=!<>])[=!]=(?!=)\s*(?!null\b)(?=\S)|(?<=\S)\s*(?<![=!<>])(?<!null)\s[=!]=(?!=)' -t js -t ts -g '!*.config.*' "${X[@]}" . | rg --pcre2 '(?<![=!<>])[!=]=(?!=)' | rg -v --pcre2 '[=!]=\s*null\b|\bnull\s*[=!]=(?!=)|=>|<=|>=' | rg -v --pcre2 '\b(?:ARGV|KEYS)\[|redis\.call\(' | "${NC[@]}"
say '2b NaN, impossible typeof, x != a || x != b'
rg -n --pcre2 '[=!]==?\s*NaN\b|\bNaN\s*[=!]==?|\btypeof\s+[\w.$]+\s*[=!]==?\s*["\x27](?!(?:undefined|object|boolean|number|string|function|symbol|bigint)["\x27])|\b(\w+(?:\.\w+)*)\s*!==?\s*[^|&\n]+\|\|\s*\1\s*!==?' -t js -t ts "${X[@]}" . | "${NC[@]}"
say '2c Python is on a literal, == None, or-literal'
rg -n --pcre2 '\bis\s+(?:not\s+)?(?:["\x27\d\[\{]|-\d)|[=!]=\s*None\b|==\s*[^\s=]+\s+or\s+(?:["\x27]|\d)' -t py "${X[@]}" . | "${NC[@]}"
say '2d JVM reference equality'
rg -n --pcre2 '"[^"\n]*"\s*[=!]=(?!=)|(?<![=!<>])[=!]=\s*"[^"\n]*"|\bBigDecimal\b[^\n]*\.equals\(|\.equals\([^)\n]*BigDecimal' -t java -t kotlin "${X[@]}" . | rg -v --pcre2 '===|!==' | "${NC[@]}"
say '2d Go time ==, error text; PHP in_array not strict'
rg -n --pcre2 '\b\w*(?:Time|At|Date)\s*[=!]=\s*\w*(?:Time|At|Date)\b|\berr\.Error\(\)\s*[=!]=' -t go "${X[@]}" . | "${NC[@]}"; rg -n --pcre2 '\bin_array\((?![^)\n]*,\s*true\s*\))' -t php "${X[@]}" . | "${NC[@]}"
say '2d two times or dates compared for equality (all but Go)'
rg -n --pcre2 '\b\w*(?:At|_at|Time|_time|Date|_date)\s*[=!]==?\s*[\w.]*(?:At|_at|Time|_time|Date|_date)\b(?!\s*\()|\bnew Date\([^)]*\)\s*[=!]==?|[=!]==?\s*new Date\(|\bdatetime\.(?:utc)?now\([^)]*\)\s*==' -g '*.{ts,tsx,js,jsx,mjs,py,java,kt,cs,rb,php,rs}' "${X[@]}" . | "${NC[@]}"
say '2e literal assigned inside a condition'
rg -n --pcre2 '\b(?:if|while)\s*\([^\n]*\(\s*[\w.$\]\[]+\s*=(?![=>])\s*(?:-?\d+|["\x27][^"\x27\n]*["\x27]|true|false|null|None)\s*\)' "${X[@]}" . | "${NC[@]}"
say '2e accumulator overwritten after its guard'
rg -n -U --pcre2 '\b([\w$]+(?:\.[\w$]+)+)\s*\+\s*([\w$.]+)\s*[<>]=?[^\n]*\n(?:[^\n]*\n){0,8}?[^\n]*?\K\b\1\s*=\s*\2\s*;' -t js -t ts -t java -t cs -t php "${X[@]}" . | "${NC[@]}"
say '2f regex: unanchored match, unparenthesised alternation, split on a metacharacter'
rg -n --pcre2 '\bre\.match\(|\bre\.sub\([^)\n]*,\s*re\.[A-Z]+\s*\)|/\^[^/|()$\n]*\|[^/^\n]*\$/[a-z]*\.test\(|\.match\(\s*/\^[^/|()$\n]*\|[^/^\n]*\$/|\.split\(\s*"[.|$^*+?]"\s*\)' "${X[@]}" . | "${NC[@]}"
say '2f /g regex reused with test()'
rg -n -U --pcre2 '\b(?:const|let|var)\s+(\w+)\s*=[ \t]*/(?![/*])(?:\\.|\[(?:\\.|[^\]\n])*\]|[^/\\\n\[])+/[a-z]*g[a-z]*(?=[ \t]*[;,)]|[ \t]*$)(?=[\s\S]{0,2000}?\b\1\.test\()' -t js -t ts "${X[@]}" . | "${NC[@]}"

# 3. Shared, aliased or captured state: 3a Python mutable defaults, [[…]] * n, fromkeys with a mutable value; 3b a caller's
#    props / state / params mutated in place; 3c a loop variable captured late (Python lambda, JS `for (var`, Go `go func()`
#    in a range loop — Go < 1.22 only, per 0a); 3d an effect with an empty dependency list (stale closure); 3e a response
#    body read twice, a request body drained by middleware; 3f Go functions with a named `err` result (read for shadowing).
say '3a Python mutable default or shared row'
rg -n --pcre2 '^\s*(?:async\s+)?def\s+\w+\([^)]*=\s*(?:\[\]|\{\}|set\(\)|list\(\)|dict\(\)|defaultdict\(|\[[^\]\n]+\]|\{[^}\n]+\})\s*[,)]|\[\[[^\]\n]*\]\]\s*\*\s*\w+|\bdict\.fromkeys\([^,\n]+,\s*(?:\[\]|\{\}|set\(\))' -t py "${X[@]}" . | "${NC[@]}"
say '3b caller'\''s object mutated in place'
rg -n --pcre2 '\b(?:props|state|params|args|options|opts)\.(?:\w+\.)*(?:sort|reverse|splice|fill|copyWithin)\(|\b(?:props|state)\.\w+(?:\.\w+)*\.(?:push|pop|shift|unshift)\(' -t js -t ts "${X[@]}" . | "${NC[@]}"
say '3c Python lambda captures the loop variable'
rg -n -U --pcre2 '^([ \t]*)for\s+(\w+)\b[^\n]*\bin\b[^\n]*:[ \t]*\n(?>\1[ \t]+[^\n]*\n|[ \t]*\n){0,30}?\1[ \t]++[^\n]*?\K\blambda\b(?![^:\n]*\b\2\s*=\s*\2\b)[^:\n]*:[^\n]*\b\2\b' -t py "${X[@]}" . | "${NC[@]}"
say '3c for (var; Go func in a range loop'
rg -n --pcre2 '\bfor\s*\(\s*var\s+\w+' -t js -t ts "${X[@]}" . | "${NC[@]}"; rg -n -U --pcre2 '^([ \t]*)for\s+(?:\w+\s*,\s*)?(\w+)\s*:=\s*range\b[^\n]*\n(?>\1[ \t]+[^\n]*\n|[ \t]*\n){0,30}?\1[ \t]++\Kgo\s+func\s*\(\s*\)' -t go "${X[@]}" . | "${NC[@]}"
say '3d effect with an empty dependency list'
rg -n -U --pcre2 '\buseEffect\(\s*(?:async\s*)?\(\)\s*=>\s*\{[^\n]*\n(?:(?![^\n]*\buseEffect\()[^\n]*\n){0,25}?[^\n]*?\K\}\s*,\s*\[\s*\]\s*\)' -t js -t ts "${X[@]}" . | "${NC[@]}"
say '3e body read twice'
rg -n -U --pcre2 '\b(?:const|let|var)\s+(\w+)\s*=\s*await\s+fetch\((?=(?:(?!\n\}|\bfunction\b)[\s\S])*?\b\1\.(?:json|text|arrayBuffer|blob|formData)\(\)(?:(?!\breturn\b|\bthrow\b|\n\})[\s\S])*?\b\1\.(?:json|text|arrayBuffer|blob|formData)\(\))|\bio\.ReadAll\(\s*r\.Body\s*\)' "${X[@]}" . | "${NC[@]}"
say '3f Go named err result (read for shadowing)'
rg -n --pcre2 '^func\b[^\n]*\)\s*\([^)\n]*\berr\s+error\s*\)\s*\{' -t go "${X[@]}" . | "${NC[@]}"

# 4. Numbers, bounds and order: 4a a boolean comparator, numeric-named arrays sorted with no comparator; 4b JS/TS money
#    through binary floats (parseFloat, toFixed round-trips, x * 100 rounding); 4c the same in Python / Go / JVM / C#;
#    4d parse traps (parseInt without radix, Number() of request input, `| 0`) and Go narrowing; 4e bounds: `<= length`,
#    range(len - 1), reduce without a seed, Math.max/min of a spread, a 1-based page times the page size; 4f a chunk loop
#    that stops a chunk early (drops the tail); 4g a seconds value handed to a milliseconds API (Retry-After).
say '4a boolean comparator; numeric array sorted as text'
rg -n --pcre2 '\.sort\(\s*\(\s*\w+\s*,\s*\w+\s*\)\s*=>\s*[\w.\[\]]+\s*[<>]=?\s*[\w.\[\]]+\s*\)|\b\w*(?i:ids|counts?|amounts?|totals?|prices?|scores?|numbers|nums|values|sizes|lengths|ages|years|days|weights|ranks|cents|quantit\w*|qtys?|levels|versions|ports|ind(?:ex|ic)es)\b\)?\.(?:sort|toSorted)\(\s*\)|\.map\(\s*(?:Number|parseInt|parseFloat)\s*\)\.(?:sort|toSorted)\(\s*\)' -t js -t ts "${X[@]}" . | "${NC[@]}"
say '4b JS/TS money through floats'
rg -n --pcre2 '\b(?:parseFloat|Number)\([^()\n]*\.toFixed\(|\bparseFloat\([^)\n]*'"$M"'|\b\w*'"$M"'\w*\s*=\s*parseFloat\(|\bMath\.round\(\s*[\w.]*'"$M"'\w*\s*\*\s*100\b' -t js -t ts "${X[@]}" . | "${NC[@]}"
say '4c Python, Go money through floats'
rg -n --pcre2 '\bfloat\([^\n]*'"$M"'|'"$M"'\w*\s*=\s*float\(|\bDecimal\(\s*-?\d+\.\d+\s*\)|\bround\([^\n]*'"$M" -t py "${X[@]}" . | "${NC[@]}"; rg -n --pcre2 '\b\w*'"$M"'\w*\s+float(?:32|64)\b|\bfloat(?:32|64)\(\s*\w*'"$M" -t go "${X[@]}" . | "${NC[@]}"
say '4c Java, Kotlin, C# money through floats'
rg -n --pcre2 '\b(?:double|float|Double|Float)\s+\w*'"$M"'|\bnew\s+BigDecimal\(\s*-?[\d.]+\s*\)|\bMath\.Round\(\s*[^,()\n]*\)' -t java -t kotlin -t cs "${X[@]}" . | "${NC[@]}"
say '4d parse traps and narrowing'
rg -n --pcre2 '\bparseInt\(\s*[^,()\n]+(?:\([^()\n]*\))?\s*\)|\bNumber\(\s*(?:req|request|params|query|body|input|args)\b|\b(?:req|request)\.(?:query|params|body)\.\w+\s*\|\s*0\b' -t js -t ts "${X[@]}" . | "${NC[@]}"; rg -n --pcre2 '\bu?int(?:8|16|32)\(\s*[\w.]+\s*\)' -t go "${X[@]}" . | "${NC[@]}"
say '4e bounds, empty reduce, page offset'
rg -n --pcre2 '\b(?:i|j|k|idx|index)\s*<=\s*[\w.]+(?:\.length|\.size\(\)|\.Count|\.len\(\))|\bi\s*<=\s*len\(|\brange\(\s*len\(\w+\)\s*-\s*1\s*\)|\.reduce\(\s*(?:\([^()\n]*\)|\w+)\s*=>[^,\n]*\)\s*;?\s*$|\bMath\.(?:max|min)\(\s*\.\.\.|\b(?:offset|skip|start|from)\w*\s*=\s*\(?\s*\w*[pP]age(?:Number|No|Index)?\s*\)?\s*\*\s*[\w.]+' "${X[@]}" . | "${NC[@]}"
say '4f chunk loop that drops the tail'
rg -n --pcre2 '\brange\(\s*0\s*,\s*len\([^()\n]+\)\s*-\s*[\w.]+\s*,\s*[\w.]+\s*\)|<\s*[\w.]+\.length\s*-\s*[\w.]+\s*;\s*\w+\s*\+=\s*[\w.]+' "${X[@]}" . | "${NC[@]}"
say '4g seconds given to a milliseconds timer'
rg -n --pcre2 '\b(?:setTimeout|sleep|delay|wait)\w*\([^,\n]*,?\s*[\w.]*(?i:retry_?after|seconds?|secs)\w*\s*\)' -t js -t ts "${X[@]}" . | "${NC[@]}"

# 5. Switches and transitions: 5a a switch on a status / kind / type / state whose `default` does not throw; 5b the same in
#    Python `case _:`, Kotlin `else ->`, Rust `_ =>`; 5c a case body with statements and no break before the next label,
#    Go `fallthrough`; 5d files that write a status literal (many writers and no transition table → read).
say '5a switch on a status whose default answers'
rg -n -U --pcre2 '\bswitch\s*\(\s*[\w.$]*?(?i:status|state|kind|type|stage|phase|step|mode|role|plan|tier|event)\w*\s*\)\s*\{[^\n]*\n(?:(?![^\n]*\bswitch\s*\()[^\n]*\n){0,150}?[^\n]*?\K\bdefault\s*:(?!\s*(?://[^\n]*\s*)*(?:throw\b|return\s+(?:assertNever|exhaustive\w*|unreachable)\w*\(|assertNever\(|exhaustive\w*\(|unreachable\w*\())' -t js -t ts -t java -t cs -t php "${X[@]}" . | "${NC[@]}"
say '5b the same in Python, Kotlin, Rust'
rg -n -U --pcre2 '^([ \t]*)case\s+_\s*:[ \t]*\n\1[ \t]+(?!raise\b|assert_never\b|typing\.assert_never\b)\S|\belse\s*->\s*(?!throw\b|error\(|TODO\()|^\s*_\s*=>\s*(?!unreachable!|panic!|todo!|unimplemented!)' -t py -t kotlin -t rust "${X[@]}" . | "${NC[@]}"
say '5c fallthrough'
rg -n -U --pcre2 '^[ \t]*case\b[^:\n]+:[ \t]*\n(?:[ \t]*+(?!(?:break|return|throw|continue|case|default|goto)\b|//|/\*|\}|\n)[^\n]*\n)+[ \t]*+(?:case|default)\b' -t js -t ts -t java -t php "${X[@]}" . | "${NC[@]}"; rg -n --pcre2 '^\s*fallthrough\s*$' -t go "${X[@]}" . | "${NC[@]}"
say '5d files that write a status literal'
rg -c --pcre2 '\.(?:status|state)\s*=\s*(?:["\x27][A-Za-z_]+["\x27]|[A-Z]\w*\.[A-Z_]\w*)\s*;?\s*$|\bstatus\s*:\s*(?:["\x27][A-Za-z_]+["\x27]|[A-Z]\w*\.[A-Z_]\w*)\s*[,}]' "${X[@]}" . | sort -t: -k2 -rn | head -20

# 6. Time, zone, locale and text: 6a JS/TS date-only parse, literal 0-based month, a calendar day stepped by 24 h, a
#    default-locale format, getYear, a `YYYY` format token (read the library), month rollover; 6b Python naive datetimes; 6c Go local
#    zone, swapped layout; 6d JVM / C# / Ruby / PHP default zone, default locale and week-year; 6e user text cut by code unit;
#    6f a calendar month or year as a fixed day count (read against § 84: an elapsed window is fine, a renewal date is not).
say '6a JS/TS date and zone traps'
rg -n --pcre2 'new\s+Date\(\s*["\x27\x60]\d{4}-\d{2}-\d{2}["\x27\x60]\s*\)|new\s+Date\(\s*\d{4}\s*,\s*\d{1,2}\s*[,)]|new\s+Date\([^\n]*[-+]\s*[^\n]*(?:\b86400\b|\b864e5\b|\b8640000\b|\b24\s*\*\s*60\s*\*\s*60\b|\b(?:DAY_MS|ONE_DAY\w*|MS_PER_DAY|DAY_IN_MS|MILLIS_PER_DAY)\b)|\.toLocale(?:Date|Time)?String\(\s*\)|\.getYear\(\)|\bformat\w*\([^\n]*["\x27\x60][^"\x27\x60\n]*\bYYYY\b|\bset(?:UTC)?Month\(\s*[\w.]+\.get(?:UTC)?Month\(\)\s*\+' -t js -t ts "${X[@]}" . | "${NC[@]}"
say '6b Python naive time; 6c Go local zone'
rg -n --pcre2 '\bdatetime\.(?:utcnow|utcfromtimestamp)\(|\bdatetime\.(?:now|today)\(\s*\)|\bdate\.today\(\)|\bdatetime\.fromtimestamp\(\s*[^,()\n]+\)|\.strptime\([^)\n]*\)(?!\.replace\(tzinfo)' -t py "${X[@]}" . | "${NC[@]}"; rg -n --pcre2 '\btime\.Local\b|\.Local\(\)|"2006-02-01|\btime\.Now\(\)\.Format\(' -t go "${X[@]}" . | "${NC[@]}"
say '6d Java, Kotlin default zone and locale'
rg -n --pcre2 '\bLocalDateTime\.now\(\s*\)|\bLocalDate\.now\(\s*\)|\bnew\s+Date\(\s*\)|\bCalendar\.getInstance\(\s*\)|\bTimeZone\.getDefault\(|\bZoneId\.systemDefault\(|"[^"\n]*\bYYYY\b[^"\n]*"|\.to(?:Lower|Upper)Case\(\s*\)|\bString\.format\(\s*"' -t java -t kotlin "${X[@]}" . | "${NC[@]}"
say '6d C#, Ruby, PHP default zone'
rg -n --pcre2 '\bDateTime\.Now\b|\bDateTime\.Today\b|\bDateTime\.Parse\((?![^)\n]*Culture)|\.To(?:Lower|Upper)\(\s*\)' -t cs "${X[@]}" . | "${NC[@]}"; rg -n --pcre2 '\bTime\.now\b|\bTime\.parse\(|\bDate\.today\b|\bDateTime\.now\b' -t ruby "${X[@]}" . | "${NC[@]}"; rg -n --pcre2 '\bdate\(\s*["\x27]|\bstrtotime\(|\bmktime\(' -t php "${X[@]}" . | "${NC[@]}"
say '6e user text cut by code unit'
rg -n --pcre2 '\b\w*(?i:name|title|text|body|message|desc\w*|comment|bio|label|subject|summary|content|caption|note|query|search|term|input|reason)\w*(?:\.trim\(\))?\.(?:slice|substring|substr)\(\s*0\s*,\s*[\w.]+\s*\)' -t js -t ts "${X[@]}" . | "${NC[@]}"
say '6f month or year as a fixed day count'
rg -n --pcre2 '\btimedelta\(\s*days\s*=\s*(?:28|30|31|365)\s*\)|\b(?:30|31|365)\s*\*\s*(?:24\s*\*\s*60\s*\*\s*60|DAY_MS|ONE_DAY\w*|MS_PER_DAY|86_?400)\b|\bAddDate\(\s*0\s*,\s*0\s*,\s*(?:30|31)\s*\)|\b(?:30|31)\s*\*\s*24\s*\*\s*time\.Hour' "${X[@]}" . | "${NC[@]}"

# 7. A breakpoint or dump-and-die left in shipped code.
say '7 breakpoint or dump-and-die'
rg -n --pcre2 '^\s*debugger\s*;?\s*$|^\s*(?:breakpoint\(\)|import\s+i?pdb\b|from\s+i?pdb\s+import|(?:i?pdb|pudb)\.set_trace\(\))|\bbinding\.(?:pry|irb)\b|^\s*(?:byebug|debugger)\s*$|^\s*(?:dd|dump|var_dump|xdebug_break)\(|\bruntime\.Breakpoint\(\)|\bdbg!\(|\bIEx\.pry\b|\bSystem\.Diagnostics\.Debugger\.(?:Break|Launch)\(' "${X[@]}" . | "${NC[@]}"

# 6g a date parsed from a variable and read back with local getters: a date-only string is UTC midnight, the getters are not.
say '6g new Date(value) in a file that reads local getters'
rg -l0 --pcre2 '\.(?:get|set)(?:Date|Day|Month|FullYear|Hours)\(' -t js -t ts "${X[@]}" . | xargs -0 -r rg -H -n --pcre2 '\bnew\s+Date\(\s*[A-Za-z_$][\w.$]*(?:\[[^\]\n]*\])?\s*\)|\bparseISO\(|\bDate\.parse\(' | "${NC[@]}"

exec 2>&3
if [ -s "$W/err" ]; then echo; echo "== FAILED searches: these groups are blocked, never clean"; sort -u "$W/err" | head -20; exit 1; fi
exit 0
