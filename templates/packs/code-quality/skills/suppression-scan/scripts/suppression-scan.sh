#!/usr/bin/env bash
# suppression-scan.sh: candidates for what the analyzers were told not to say, by class (1 to 3). Read-only; prints groups of <file:line>, never a finding.
# Usage: suppression-scan.sh [root]     Exit: 0 ran, 2 bad root, 3 ripgrep missing or built without PCRE2.
# Works with bash 3.2. The page (SKILL.md) says how to read each group.
set -u
export LC_ALL=C
cd "${1:-.}" 2>/dev/null || { echo "no such folder: ${1:-.}" >&2; exit 2; }
rg --pcre2-version >/dev/null 2>&1 || { echo "NOT-RUN: every group (ripgrep with PCRE2 is not installed). Search by hand with the page's class list."; exit 3; }
W=$(mktemp -d "${TMPDIR:-/tmp}/suppression-scan.XXXXXX") || exit 2
trap 'rm -r "$W"' EXIT
say() { printf '\n== %s\n' "$1"; }
exec 3>&2 2>"$W/err"
echo "suppression-scan: $PWD"
for t in eslint ruff mypy golangci-lint; do
  [ -x "node_modules/.bin/$t" ] || command -v "$t" >/dev/null 2>&1 || echo "NOT-RUN: $t (not installed): its rules did not look at this tree"
done
echo "files per language (0 = absent, so its groups say nothing):"
# Searched: production and test code alike (a suppression in a test is still inventoried); vendored, built, generated, docs and ai/ are not.
X=(-g '!**/node_modules/**' -g '!**/vendor/**' -g '!**/dist/**' -g '!**/build/**' -g '!**/.next/**' -g '!**/target/**' -g '!**/.venv/**' -g '!**/*.min.*'
   -g '!**/{generated,__generated__}/**' -g '!*.{md,mdx,json,lock,snap,map,svg}' -g '!{eslint.config.*,.eslintrc*}' -g '!docs/**' -g '!ai/**')   # a lint config's prose about directives is not a directive
T='(?:/|^)(?:test|tests|__tests__|spec|specs|e2e|__mocks__|mocks|fixtures|__fixtures__|testdata|stories)/|\.(?:spec|test|e2e-spec|mock|stories|test-data|fixture)\.|(?:_test|_spec)\.\w+$|(?:^|/)(?:test_[^/]*|conftest)\.py$'
SP='(?:/|^)(?:scripts|tools|bin)/'   # one-off and ops scripts: counted apart (a CI lint step often skips them — read 0a)
P='eslint-disable(?:-next-line|-line)?\b|@ts-(?:ignore|expect-error)\b|#\s*noqa\b|#\s*type:\s*ignore\b|#\s*pyright:\s*ignore\b|#\s*pylint:\s*disable\b|//\s*nolint\b|@SuppressWarnings\(|@Suppress\(|#pragma\s+warning\s+disable\b|\[SuppressMessage\(|rubocop:disable\b|@phpstan-ignore|@psalm-suppress\b|\bNOSONAR\b|#!?\[(?:allow|expect)\('
for t in js ts py go java kotlin cs ruby php rust; do printf '%-7s %s\n' "$t" "$(rg --files -t "$t" "${X[@]}" . | wc -l)"; done   # 0 = lane absent

# 0. Context: 0a analyzers in the manifests and the lint commands CI runs (a masked lint step is §3); 0b the inventory,
#    production vs test. Both read every stack present (NestJS, Django, Rails, dotnet alike).
say '0a analyzers in the manifests'
rg -n --pcre2 '"(?:eslint|typescript-eslint|@typescript-eslint/eslint-plugin|eslint-plugin-react-hooks|@eslint-community/eslint-plugin-eslint-comments|eslint-plugin-sonarjs)"\s*:|^\s*(?:ruff|mypy|pyright)\s*[=<>~]|\b(?:eslint|ruff\s+check|mypy|pyright|golangci-lint\s+run|staticcheck|rubocop|phpstan\s+analyse|detekt\w*|spotbugs\w*|dotnet\s+build|cargo\s+clippy)\b[^\n]*' -g '{package.json,pyproject.toml,requirements*.txt,Makefile,justfile,.pre-commit-config.yaml,lefthook.yml,go.mod,Gemfile,composer.json,build.gradle*,pom.xml}' -g '!**/node_modules/**' .
say '0a lint and type steps in CI'
rg -n --hidden --pcre2 '\b(?:eslint|lint|ruff|mypy|pyright|golangci|staticcheck|rubocop|phpstan|detekt|clippy|tsc)\b[^\n]*|continue-on-error\s*:\s*true|allow_failure\s*:\s*true|\|\|\s*true\b' -g '.github/workflows/*.{yml,yaml}' -g '**/.gitlab-ci*.yml' -g '**/{azure-pipelines,bitbucket-pipelines}.yml' -g '**/.circleci/config.yml' .
say '0b directives by kind of file'
printf 'production %s · scripts %s · test %s\n' "$(rg -c --pcre2 "$P" "${X[@]}" . | rg -v --pcre2 "$T|$SP" | awk -F: '{s+=$NF} END{print s+0}')" "$(rg -c --pcre2 "$P" "${X[@]}" . | rg -v --pcre2 "$T" | rg --pcre2 "$SP" | awk -F: '{s+=$NF} END{print s+0}')" "$(rg -c --pcre2 "$P" "${X[@]}" . | rg --pcre2 "$T" | awk -F: '{s+=$NF} END{print s+0}')"

# 1. Blanket, rule-less or file-wide: a disable that names no rule, a bare noqa / type: ignore / nolint, `all`, a crate-wide allow.
say '1 blanket, rule-less or file-wide suppression'
rg -n --pcre2 '/\*\s*eslint-disable\s*\*/|/\*\s*eslint-disable\s+--|//\s*eslint-disable(?:-next-line|-line)?\s*(?:$|--)|@ts-(?:ignore|expect-error)\s*(?:\*/)?\s*$|#\s*noqa(?!\s*:)\s*(?:$|#)|#\s*type:\s*ignore(?!\s*\[)|#\s*pyright:\s*ignore(?!\s*\[)|#\s*pylint:\s*disable\s*=\s*all\b|//\s*nolint(?!:)\b|//\s*nolint:all\b|@SuppressWarnings\(\s*"all"\s*\)|@Suppress\(\s*"(?i:all)"\s*\)|#pragma\s+warning\s+disable\s*$|rubocop:disable\s+all\b|@phpstan-ignore-(?:line|next-line)\b|@psalm-suppress\s+all\b|#!\[allow\(\s*(?:warnings|clippy::all)\s*\)\]|\bNOSONAR\b' "${X[@]}" .

# 2. Coded suppressions: 2a the rule ids silenced in production files, by count (the triage table); 2b every suppression of a
#    correctness-class rule, and every line-level type suppression, in any file; 2c project-local rules: restricted-syntax
#    disables in production (count) and the plugins the lint config defines itself, with their disables; 2d runtime
#    diagnostics silenced in code or tests.
say '2a rules silenced in production, by count'
R='eslint-disable(?:-next-line|-line)?\s+\K[\w@/.-]+(?:\s*,\s*[\w@/.-]+)*|nolint:\K[\w,-]+|noqa:\s*\K[A-Z]+\d+(?:\s*,\s*[A-Z]+\d+)*|type:\s*ignore\[\K[\w,\s-]+|pyright:\s*ignore\[\K[\w,\s-]+|pylint:\s*disable=\K[\w,-]+|rubocop:disable\s+\K[\w/]+(?:\s*,\s*[\w/]+)*|@psalm-suppress\s+\K\w+|@phpstan-ignore\s+\K[\w.]+(?:\s*,\s*[\w.]+)*|@Suppress(?:Warnings)?\(\s*\K[^)\n]+|#pragma\s+warning\s+disable\s+\K\w+(?:\s*,\s*\w+)*|#!?\[(?:allow|expect)\(\K[\w:, ]+'
rg -o --no-line-number --pcre2 "$R" "${X[@]}" . | rg -v --pcre2 "^[^:]*(?:$T)" | sed 's/^[^:]*://' | tr ',' '\n' | sed 's/^[[:space:]"{]*//; s/[[:space:]"}]*$//' | rg --pcre2 '^(?:@?[\w-]+/)?[\w]+(?:-[\w]+)+$|^[A-Z]+\d+$|^[\w-]+::[\w:]+$|^(?:eqeqeq|radix|curly|complexity|unchecked|deprecation|rawtypes|all|errcheck|gosec|govet|staticcheck|unused|ineffassign|exhaustive|forcetypeassert)$' | sort | uniq -c | sort -rn | head -40
say '2b suppressed correctness rule or type error'
C='no-floating-promises|no-misused-promises|await-thenable|require-await|return-await|exhaustive-deps|rules-of-hooks|switch-exhaustiveness-check|no-unsafe-[\w-]+|no-non-null-assertion|no-explicit-any|ban-ts-comment|only-throw-error|eqeqeq|use-isnan|no-fallthrough|no-cond-assign|no-self-compare|no-constant-condition|no-constant-binary-expression|no-unreachable|no-async-promise-executor|no-promise-executor-return|require-atomic-updates|no-empty|preserve-caught-error|no-unsafe-finally|radix|no-loss-of-precision|require-array-sort-compare|no-useless-assignment|no-debugger|expect-expect|no-conditional-expect|valid-expect|no-standalone-expect|errcheck|errorlint|bodyclose|nilerr|forcetypeassert|exhaustive|ineffassign|staticcheck|SA\d{4}|govet|B006|B008|B023|B904|BLE001|E722|S110|S112|RUF006|ASYNC\d{3}|DTZ\d{3}|PLW\d{4}|PT0\d\d|arg-type|union-attr|return-value|attr-defined|call-arg|unused-coroutine|CA(?:1031|2000|2012|2016)|CS4014|VSTHRD\d{3}|unchecked|clippy::(?:unwrap_used|let_underscore_must_use|float_cmp)'
rg -n --pcre2 "(?:eslint-disable(?:-next-line|-line)?\s+(?:[\w@/.-]+\s*,\s*)*(?:@typescript-eslint/|react-hooks/|jest/|vitest/)?|nolint:(?:[\w-]+,)*|noqa:\s*(?:[A-Z]+\d+\s*,\s*)*|type:\s*ignore\[[^\]\n]*?\b|pyright:\s*ignore\[[^\]\n]*?\b|#pragma\s+warning\s+disable\s+(?:\w+\s*,\s*)*|@Suppress(?:Warnings)?\(\s*\{?\s*(?:\"[^\"]*\"\s*,\s*)*\"|#!?\[(?:allow|expect)\((?:[\w:]+\s*,\s*)*)(?:$C)\b|@ts-(?:ignore|expect-error)\b" "${X[@]}" .
say '2c restricted-syntax disables in production, count'
rg -n --pcre2 'eslint-disable[^\n]*\bno-restricted-(?:syntax|imports|globals|properties|exports)\b' "${X[@]}" . | rg -v --pcre2 "^[^:]*(?:$T)" | wc -l
say '2c plugins the lint config defines, and their disables'
for v in $(rg -o -U --no-filename --pcre2 '\bconst\s+\K\w+(?=\s*=\s*\{\s*(?:meta\s*:\s*\{[^{}]*\}\s*,\s*)?rules\s*:)' -g 'eslint.config.*' -g '.eslintrc*' -g '!**/node_modules/**' .); do
  rg -o --no-filename --pcre2 "[\"\x27]?\K[a-z][\w-]*(?=[\"\x27]?\s*:\s*$v\b)" -g 'eslint.config.*' -g '.eslintrc*' -g '!**/node_modules/**' .; done | sort -u > "$W/cq-local-plugins.txt"
printf 'local plugins: %s\n' "$(tr '\n' ' ' < "$W/cq-local-plugins.txt")"
while read -r lp; do rg -o --no-filename --pcre2 "eslint-disable[^\n]*?\b\Q$lp\E/[\w-]+" "${X[@]}" . | rg -o --pcre2 "\Q$lp\E/[\w-]+"; done < "$W/cq-local-plugins.txt" | sort | uniq -c | sort -rn
say '2d runtime diagnostics silenced'
rg -n --pcre2 '\b(?:jest|vi)\.spyOn\(\s*console\s*,\s*["\x27](?:error|warn)["\x27]\s*\)\.mock(?:Implementation|ReturnValue)\(\s*(?:\(\s*\)\s*=>\s*(?:\{\s*\}|undefined|null)|undefined)?\s*\)|\bconsole\.(?:error|warn)\s*=\s*(?:\(\s*\)\s*=>|jest\.fn|vi\.fn|function)|\bwarnings\.(?:filterwarnings|simplefilter)\(\s*["\x27]ignore["\x27]|@pytest\.mark\.filterwarnings\(\s*["\x27]ignore\b|\bprocess\.removeAllListeners\(\s*["\x27]warning["\x27]|--no-warnings\b|NODE_NO_WARNINGS' "${X[@]}" .

# 3. Config that silences a class: 3a a correctness rule at off / warn, unused-directive reporting off, golangci presets that
#    hide errors, correctness codes in a Ruff ignore list, mypy disabled codes, C# NoWarn; 3b warn-level entries and the
#    zero-warning gate (none → warnings never fail CI); 3c baselines and ignore lists; 3d rule blocks whose `files` glob is
#    anchored at a workspace path (read against the directory each CI lint command runs from); 3d′ such a glob that names a
#    layer folder and misses folders of that layer; 3e an `ignores` glob that drops shipped source (an `ignores` in a block
#    that also has `files` or `rules` is local to that block — read it; probe: `npx --no eslint --no-ignore <file>`).
say '3a correctness rule off or at warn'
rg -n --pcre2 '["\x27]?(?:@typescript-eslint/|react-hooks/)?(?:no-floating-promises|no-misused-promises|await-thenable|exhaustive-deps|rules-of-hooks|switch-exhaustiveness-check|no-unsafe-\w+|no-non-null-assertion|no-explicit-any|ban-ts-comment|eqeqeq|use-isnan|no-fallthrough|no-cond-assign|no-constant-condition|no-unreachable|no-empty|preserve-caught-error|no-unsafe-finally|require-array-sort-compare|no-debugger)["\x27]?\s*:\s*\[?\s*(?:["\x27](?:off|warn)["\x27]|[01]\b)|reportUnusedDisableDirectives\s*:\s*(?:["\x27](?:off|warn)["\x27]|false|0)|default-signifies-exhaustive\s*:\s*true|\bstd-error-handling\b|^\s*(?:ignore|extend-ignore)\s*=\s*\[[^\]\n]*\b(?:B\d{3}|BLE001|E722|S110|S112|RUF006|ASYNC\d{3}|DTZ\d{3}|F\d{3})\b|\bdisable_error_code\s*=|<NoWarn>[^<]*(?:CS\d{4}|CA\d{4})|\breportUnmatchedIgnoredErrors\s*:\s*false' -g '{eslint.config.*,.eslintrc*,pyproject.toml,setup.cfg,ruff.toml,.ruff.toml,mypy.ini,.golangci.*,*.csproj,Directory.Build.props,.editorconfig,.rubocop.yml,phpstan.neon*,detekt.yml,clippy.toml}' -g '!**/node_modules/**' .
say '3b warn-level entries per config'
rg -c --pcre2 '["\x27]warn["\x27]|:\s*1\s*[,}\]]' -g '{eslint.config.*,.eslintrc*}' -g '!**/node_modules/**' .
say '3b zero-warning gate (none printed: warnings never fail CI)'
rg -n --pcre2 -e '--max-warnings(?:=|\s+)0\b' -g '{package.json,Makefile,.pre-commit-config.yaml,lefthook.yml}' -g '!**/node_modules/**' --hidden -g '.github/workflows/*' .
say '3c baselines and ignore files'
rg --files -g '{eslint-suppressions.json,phpstan-baseline.neon,psalm-baseline.xml,detekt-baseline.xml,.rubocop_todo.yml,mypy-baseline.txt,.eslintignore}' -g '!**/node_modules/**' .
say '3c ignore lists in configs'
rg -n --pcre2 '^\s*ignores\s*:\s*\[|^\s*(?:exclude|extend-exclude|per-file-ignores)\s*=|^\s*exclude-(?:dirs|files)\s*:|^\s*ignoreErrors\s*:' -g '{eslint.config.*,pyproject.toml,ruff.toml,.ruff.toml,setup.cfg,.golangci.*,phpstan.neon*}' -g '!**/node_modules/**' .
say '3d rule block whose files glob is anchored at a folder'
rg -n --pcre2 '\bfiles\s*:\s*\[[^\]\n]*["\x27](?!\*\*/|\*\.)[\w.@-]+/' -g 'eslint.config.*' -g '!**/node_modules/**' .
say '3d'\'' that glob misses folders of the same layer'
rg -o --no-filename --pcre2 '\bfiles\s*:\s*\[\K[^\]\n]*' -g 'eslint.config.*' -g '!**/node_modules/**' . | rg -o --pcre2 '["\x27]\K(?!\*\*/|\*\.)[\w.@-]+/[^"\x27\n]*(?=["\x27])' | sort -u | while read -r g; do
  L=$(printf '%s' "$g" | rg -o --pcre2 '(?<=/)(?:interface|presentation|controllers|application|domain|infrastructure|adapters|features|entities|widgets|pages)(?=/)' | tail -1); [ -n "$L" ] || continue
  comm -13 <(rg --files -g "$g" . | rg -o --pcre2 "^.*?/$L/" | sort -u) <(rg --files -g '!**/node_modules/**' -g "$(printf '%s' "$g" | cut -d/ -f1-2)/**" . | rg -v --pcre2 "$T" | rg -o --pcre2 "^.*?/$L/" | sort -u) | sed "s#^#3d′ $g misses #"; done
say '3e ignores that drop shipped source'
rg -o -U --no-filename --pcre2 '\bignores\s*:\s*\[\K[^\]]*' -g 'eslint.config.*' -g '!**/node_modules/**' . | rg -o --pcre2 '["\x27]\K[^"\x27!\n][^"\x27\n]*(?=["\x27])' | sort -u | while read -r g; do
  rg --files -g "$g" -g '!**/node_modules/**' -g '!**/{dist,build,coverage,generated,__generated__,migrations}/**' . | rg -v --pcre2 "$T" | rg --pcre2 '(?:^|/)src/.*\.(?:[cm]?[jt]sx?|vue|svelte)$' > "$W/cq-ign.txt"
  n=$(wc -l < "$W/cq-ign.txt" | tr -d ' '); [ "$n" -gt 0 ] && echo "3e ignores '$g' drops $n shipped source file(s): $(head -3 "$W/cq-ign.txt" | tr '\n' ' ')"; done

exec 2>&3
if [ -s "$W/err" ]; then echo; echo "== FAILED searches: these groups are blocked, never clean"; sort -u "$W/err" | head -20; exit 1; fi
exit 0
