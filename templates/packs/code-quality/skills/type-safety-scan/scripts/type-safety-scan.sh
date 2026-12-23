#!/usr/bin/env bash
# type-safety-scan.sh: candidates for type escapes, by class (1 to 4). Read-only; prints groups of <file:line>, never a finding.
# Usage: type-safety-scan.sh [root]     Exit: 0 ran, 2 bad root, 3 ripgrep missing or built without PCRE2.
# Works with bash 3.2. The page (SKILL.md) says how to read each group.
set -u
export LC_ALL=C
cd "${1:-.}" 2>/dev/null || { echo "no such folder: ${1:-.}" >&2; exit 2; }
rg --pcre2-version >/dev/null 2>&1 || { echo "NOT-RUN: every group (ripgrep with PCRE2 is not installed). Search by hand with the page's class list."; exit 3; }
W=$(mktemp -d "${TMPDIR:-/tmp}/type-safety-scan.XXXXXX") || exit 2
trap 'rm -r "$W"' EXIT
say() { printf '\n== %s\n' "$1"; }
exec 3>&2 2>"$W/err"
echo "type-safety-scan: $PWD"
for t in tsc mypy pyright golangci-lint phpstan; do
  [ -x "node_modules/.bin/$t" ] || command -v "$t" >/dev/null 2>&1 || echo "NOT-RUN: $t (not installed): its rules did not look at this tree"
done
echo "files per language (0 = absent, so its groups say nothing):"
# Not production code: vendored, built, tests, specs, mocks, fixtures, stories, migrations, seeds, generated, catalogs, docs, ai/.
X=(-g '!**/node_modules/**' -g '!**/vendor/**' -g '!**/dist/**' -g '!**/build/**' -g '!**/.next/**' -g '!**/target/**' -g '!**/.venv/**' -g '!**/*.min.*' -g '!**/*.d.ts'
   -g '!**/{test,tests,__tests__,spec,specs,e2e,__mocks__,mocks,fixtures,__fixtures__,testdata,stories,migrations,migrate,seeds,generated,__generated__,locales,i18n}/**'
   -g '!**/*.{spec,test,e2e-spec,mock,stories,test-data,fixture,fixtures}.*' -g '!**/{*_test,*_spec,test_*,conftest}.*' -g '!*.{md,mdx,json,lock,snap,map,svg,yml,yaml,sql,html}' -g '!docs/**' -g '!ai/**')
NC=(rg -v --pcre2 '^[^:]+:\d+:\s*(//|/\*|\*(\s|/|$)|#(?!\{)|<!--)')   # drops comment-only lines
A='(?!unknown\b|const\b|never\b)'                                         # a cast that is not a widening to unknown / as const
for t in ts js py go java kotlin cs swift rust php ruby; do printf '%-7s %s\n' "$t" "$(rg --files -t "$t" "${X[@]}" . | wc -l)"; done   # 0 = lane absent

# 0. Context: 0a the checker settings that decide §3 (and whether a §2 nullable is even tracked); 0b files that import
#    a runtime validator — the upstream control that clears a §1 cast once it is shown to run first.
say '0a checker settings'
rg -n --pcre2 '"(?:strict|strictNullChecks|noImplicitAny|strictPropertyInitialization|noUncheckedIndexedAccess|exactOptionalPropertyTypes|useUnknownInCatchVariables|checkJs)"\s*:\s*(?:true|false)|^\s*(?:strict|ignore_errors|disallow_untyped_defs|disallow_any_\w+|warn_unused_ignores|follow_imports)\s*=|"?typeCheckingMode"?\s*[:=]|^\s*level:\s*\w+|\berrorLevel="\d"|<Nullable>\w+</Nullable>|<WarningsAsErrors>[^<]*nullable' -g '{tsconfig*.json,jsconfig*.json,pyproject.toml,mypy.ini,.mypy.ini,setup.cfg,pyrightconfig.json,phpstan.neon*,psalm.xml*,*.csproj,Directory.Build.props}' -g '!**/node_modules/**' .
say '0b number of files that import a validator'
rg -c --pcre2 '\bfrom\s+["\x27](?:zod|zod/v4|valibot|yup|joi|ajv|@sinclair/typebox|io-ts|superstruct|class-validator|arktype|typia|@effect/schema)["\x27]|^\s*(?:from|import)\s+(?:pydantic|marshmallow|attrs|cattrs)\b|\bserde::Deserialize\b|\b(?:jakarta|javax)\.validation\b|\bFluentValidation\b|\bgo-playground/validator\b' "${X[@]}" . | rg -c ':'

# 1. A value from outside the program cast to a type with no runtime check: 1a TS (JSON.parse / .json() / request,
#    message, env and storage values cast with `as T` or `<T>`); 1b Python cast() / ** of parsed JSON;
#    1c Go type assertion without `, ok`; 1d Kotlin `as`, Swift `as!` / `try!`; 1e Rust unwrap on parsed input;
#    1f Java / C# casts of a deserializer's result.
say '1a TS value from outside cast to a type'
rg -n --pcre2 'JSON\.parse\([^\n]*\)\s*as\s+'"$A"'|<'"$A"'[A-Z][\w.]*(?:<[^>\n]*>)?(?:\[\])?>\s*JSON\.parse\(|\.json\(\)\s*\)?\s*as\s+'"$A"'|\.json\(\)\s*as\s+Promise<|\b(?:req|request|ctx\.request)\.(?:body|query|params|headers|cookies)\s+as\s+'"$A"'|\b(?:event|message|msg|job|payload|response|res)\.(?:data|payload|body|detail)\s+as\s+'"$A"'|\bprocess\.env(?:\.\w+|\[[^\]\n]+\])\s+as\s+'"$A"'|\b(?:localStorage|sessionStorage)\.getItem\([^)\n]*\)\s*(?:!|as\s+'"$A"')' -t ts "${X[@]}" . | "${NC[@]}"
say '1b Python cast of parsed data'
rg -n --pcre2 '\bcast\(\s*[^,\n]+,\s*(?:json\.loads|await\s+[\w.]+\.json\(\)|[\w.]+\.json\(\)|request\.(?:json|get_json\(\)|data|form|args)|os\.environ)|(?<![\w.])[A-Z]\w*\(\s*\*\*\s*(?:json\.loads\(|[\w.]*\.json\(\)|request\.(?:json|get_json\(\)))' -t py "${X[@]}" . | "${NC[@]}"
say '1c Go assertion without ok'
rg -n --pcre2 '^(?![^\n]*,\s*ok\s*:?=)(?![^\n]*\bswitch\b)[^\n]*\b\w+(?:\.\w+|\(\)|\[[^\]\n]*\])*\.\((?!type\))\*?[\w.\[\]{}]+\)' -t go "${X[@]}" . | "${NC[@]}"
say '1d Kotlin as, Swift as! and try!'
rg -n --pcre2 '\bas\s+(?!\?)[A-Z][\w.]*(?:<[^>\n]*>)?(?![\w?])' -t kotlin "${X[@]}" . | "${NC[@]}"; rg -n --pcre2 '\bas!|\btry!' -t swift "${X[@]}" . | "${NC[@]}"
say '1e Rust unwrap on parsed input'
rg -n --pcre2 '(?:serde_json::from_(?:str|slice|value|reader)\([^\n]*\)|\.parse::<[^>\n]+>\(\)|\.parse\(\))\s*\.(?:unwrap|expect)\(' -t rust "${X[@]}" . | "${NC[@]}"
say '1f Java, C# cast of a deserializer result'
rg -n --pcre2 '\(\s*[A-Z][\w.<>?, ]*\)\s*(?:\w*[Mm]apper|gson|om|serializer)\.\w+\(|\breadValue\([^,\n]+,\s*(?:Object|Map|HashMap)\.class\)|\(\s*[A-Z]\w*\s*\)\s*JsonConvert\.DeserializeObject\(|JsonSerializer\.Deserialize<[^>\n]+>\([^)\n]*\)!' -t java -t kotlin -t cs "${X[@]}" . | "${NC[@]}"

# 2. A nullable asserted non-null: TS / C# / Swift postfix `!` before a member, index or call; Kotlin `!!`;
#    Rust unwrap on a lookup; Python `assert x is not None` (removed under -O).
say '2a postfix ! before a member, index or call'
rg -n --pcre2 '[\w$\)\]]!(?=[.\[(])(?!=)' -t ts -t cs -t swift "${X[@]}" . | "${NC[@]}"
say '2b Kotlin !!'
rg -n --pcre2 '!!(?=[.\[(\s;,)])' -t kotlin "${X[@]}" . | "${NC[@]}"
say '2c Rust unwrap on a lookup'
rg -n --pcre2 '\.(?:get|first|last|find|next|pop|max|min|get_mut)\b[^;\n]*?\.(?:unwrap|expect)\(' -t rust "${X[@]}" . | "${NC[@]}"
say '2d Python assert is not None'
rg -n --pcre2 '^\s*assert\s+[\w.\[\]"\x27]+\s+is\s+not\s+None\b' -t py "${X[@]}" . | "${NC[@]}"

# 3. The checker switched off: a strict flag set false, a per-file opt-out, a module-wide ignore, a low analysis level.
say '3a strict flag set false'
rg -n --pcre2 '"(?:strict|strictNullChecks|noImplicitAny|strictPropertyInitialization)"\s*:\s*false' -g '{tsconfig*.json,jsconfig*.json}' -g '!**/node_modules/**' .
say '3b file-wide opt-out'
rg -n --pcre2 '^\s*(?://|/\*+|\*)?\s*@ts-nocheck\b|^\s*#\s*(?:mypy:\s*ignore-errors|pyright:\s*(?:basic|off)\b|type:\s*ignore\s*$)|^\s*#nullable\s+disable\b|^\s*#\s*typed:\s*(?:false|ignore)\b' "${X[@]}" .
say '3c module-wide opt-out or low level'
rg -n --pcre2 '^\s*ignore_errors\s*=\s*[Tt]rue|"typeCheckingMode"\s*:\s*"(?:off|basic)"|^\s*typeCheckingMode\s*=\s*"(?:off|basic)"|^\s*level:\s*[0-4]\s*$|\berrorLevel="[5-8]"|<Nullable>(?:disable|annotations)</Nullable>' -g '{pyproject.toml,mypy.ini,.mypy.ini,setup.cfg,pyrightconfig.json,phpstan.neon*,psalm.xml*,*.csproj,Directory.Build.props}' -g '!**/node_modules/**' .

# 4. Escapes that switch the checker off for one value or one API: 4a TS double casts (`as unknown as`); 4b an exported /
#    public signature typed with the escape type (TS any, Python Any, Go interface{} / any, C# dynamic, PHP mixed, Java raw types).
say '4a double cast'
rg -n --pcre2 '\bas\s+unknown\s+as\b|<unknown>\s*<[A-Z]' -t ts "${X[@]}" . | "${NC[@]}"
say '4b TS any on an exported signature'
rg -n --pcre2 '^\s*export\s+(?:default\s+)?(?:declare\s+)?(?:async\s+)?(?:function\b|const\s+\w+\s*(?::[^=\n]*)?=\s*(?:async\s*)?(?:<[^>\n]*>)?\(|class\b|interface\b|type\b)[^\n]*(?::\s*any\b|<any>|\bany\[\]|Promise<any>|Record<string,\s*any>)|^\s*(?:public\s+|protected\s+)?(?:static\s+)?(?:async\s+)?(?!if\b|for\b|while\b|switch\b|catch\b|function\b)[a-z]\w*\s*\([^)\n]*:\s*any\b[^)\n]*\)\s*(?::[^{\n]*)?\{' -t ts "${X[@]}" . | "${NC[@]}"
say '4c Python Any on a public signature'
rg -n --pcre2 '^\s*(?:async\s+)?def\s+(?!_)\w+\([^)\n]*:\s*Any\b|^\s*(?:async\s+)?def\s+(?!_)\w+\([^\n]*\)\s*->\s*Any\b' -t py "${X[@]}" . | "${NC[@]}"
say '4d Go any on an exported function'
rg -n --pcre2 '^func\s+(?:\([^)]*\)\s*)?[A-Z]\w*(?:\[[^\]]*\])?\([^\n]*\b(?:interface\{\}|any)\b' -t go "${X[@]}" . | "${NC[@]}"
say '4e C# dynamic, PHP mixed, Java raw type'
rg -n --pcre2 '\bpublic\b[^\n;=]*\bdynamic\b|\bpublic\s+(?:static\s+)?function\s+\w+\([^)\n]*\bmixed\b|\bpublic\s+(?:static\s+)?function\s+\w+\([^\n]*\)\s*:\s*\??mixed\b|\bpublic\b[^\n;=(]*\b(?:List|Map|Set|Collection|Iterable|Class)\s+\w+\s*[(;=]' -t cs -t php -t java "${X[@]}" . | "${NC[@]}"

exec 2>&3
if [ -s "$W/err" ]; then echo; echo "== FAILED searches: these groups are blocked, never clean"; sort -u "$W/err" | head -20; exit 1; fi
exit 0
