#!/usr/bin/env bash
# sast-scan: prints candidate lines per group. A hit is a candidate to read, never a finding.
# Usage: bash sast-scan.sh [root]    (default: the current directory)
# The last line lists the groups that ran and found nothing. NOT-RUN = that lane was not searched.
cd "${1:-.}" || exit 2
command -v rg >/dev/null 2>&1 || { echo "NOT-RUN: every group. ripgrep (rg) is not installed; search by hand from the skill page."; exit 3; }
echo x | command rg -q --pcre2 x 2>/dev/null || { echo "NOT-RUN: every group. This rg has no PCRE2 support; search by hand from the skill page."; exit 3; }
_g=setup
h() { _g="$1"; printf '\n== %s  %s\n' "$1" "$2"; }
rg() { command rg "$@"; local r=$?; [ "$r" -le 1 ] || echo "NOT-RUN: $_g (rg exit $r; its error is above, hits shown are partial)" >&3; return "$r"; }

{ exec 3>&1
# 1. Lane detection — source files per language; generated, vendored and prior-audit trees excluded.
h 1 'source files per language: decides the lanes'
rg --files . -g '!**/node_modules/**' -g '!**/vendor/**' -g '!**/dist/**' -g '!**/build/**' -g '!**/.next/**' -g '!**/target/**' \
  -g '!/ai/{audits,design}/**' | sed -nE 's/.*\.(js|jsx|mjs|cjs|ts|tsx|vue|svelte|py|go|java|kt|rb|php|cs)$/\1/p' | sort | uniq -c

# 2. Framework signals — which optional rulesets and analyzers apply.
h 2 'frameworks'
rg -n -i -g 'package.json' -g 'pyproject.toml' -g 'requirements*.txt' -g 'Pipfile' -g 'Gemfile' -g 'composer.json' \
  -g 'pom.xml' -g 'build.gradle*' -g '*.csproj' -g '!**/node_modules/**' \
  -e '"(express|@nestjs/core|next|react|vue|nuxt|@angular/core|svelte|@sveltejs/kit)"\s*:' \
  -e '^\s*(django|fastapi|flask)\b' -e '\b(django|fastapi|flask)\s*[=<>~]' -e 'gem [\x22\x27]rails' \
  -e 'laravel/framework' -e 'spring-boot' -e 'Microsoft\.AspNetCore' .

# 3. What the project already runs — its own config and CI wiring is the lane to prefer.
h 3 'analyzer configs the project has'
rg --files --hidden . -g '.semgrep.y*ml' -g '.semgrep/**' -g '.semgrepignore' -g '.bandit' \
  -g 'bandit.y*ml' -g 'eslint.config.*' -g '.eslintrc*' -g 'psalm.xml*' -g 'phpstan.neon*' -g 'brakeman.ignore' \
  -g '*spotbugs*.xml' -g '.golangci.y*ml' -g '.editorconfig' -g '!**/node_modules/**' -g '!**/vendor/**' -g '!**/dist/**' \
  -g '!**/build/**' -g '!**/.next/**' -g '!**/target/**' -g '!.git/**'
h 3b 'analyzers the project already runs'
rg -n -i --hidden -g '*.y*ml' -g 'package.json' -g 'pom.xml' -g '*.gradle*' -g '*.csproj' -g 'composer.json' -g 'Gemfile' \
  -g 'pyproject.toml' -g '!**/node_modules/**' -g '!**/vendor/**' -g '!**/dist/**' -g '!**/build/**' -g '!**/.next/**' \
  -g '!**/target/**' -g '!.git/**' 'semgrep|bandit|gosec|golangci|brakeman|psalm|spotbugs|findsecbugs|eslint-plugin-(security|no-unsanitized)|codeql|SecurityCodeScan|NetAnalyzers' .

# 4. Suppression pragmas on security rules — every hit is surfaced (§ 10). 4b inventories every rule an
#    eslint-disable names in code: a project's own guard (a no-restricted-* selector, a local plugin rule) shows up here.
#    Only a directive (`//` or `/*` right before it): prose and strings that mention one are not suppressions (22 → 14 rows
#    on a real monorepo, 2026-10-15; the 8 dropped were config comments and test strings).
h 4 'suppressions of security rules'
rg -n --hidden --pcre2 -g '!**/{.claude,.opencode,.cursor}/**' -g '!**/node_modules/**' -g '!**/vendor/**' -g '!**/dist/**' -g '!**/build/**' \
  '(nosemgrep|#\s*nosec\b|nolint:[\w,]*gosec|eslint-disable[^\n]*\b(security|no-unsanitized)/|eslint-disable[^\n]*\bno-restricted-(syntax|imports|properties|globals)\b|noqa:[\s\w,]*\bS\d{3}|@SuppressFBWarnings|@psalm-suppress\s+Tainted|@psalm-taint-escape|#pragma warning disable[\s\w,]*\b(CA(2100|3\d{3}|5\d{3})|SCS\d{4})|SuppressMessage\(\s*"Security")' .
h 4b 'every rule an eslint-disable names'
rg -o --no-filename --pcre2 -g '*.{js,jsx,mjs,cjs,ts,tsx,mts,cts,vue,svelte}' -g '!**/node_modules/**' -g '!**/dist/**' \
  '(?://|/\*)\s*eslint-disable(?:-next-line|-line)?\s+\K[^*\n]+?(?=\s*(--|\*/|$))' . | tr ',' '\n' | sed 's/^ *//; s/ *$//' | sort | uniq -c | sort -rn

# 5. Suppression by exclusion — paths, rules and fingerprints the scanners were told to skip.
h 5 'ignore files'
rg -n --hidden --pcre2 -g '.semgrepignore' -g '.eslintignore' '^(?!\s*(#|$)).+' .
h 5b 'exclusions in analyzer configs'
rg -n --hidden --pcre2 -g '.bandit' -g 'bandit.y*ml' -g 'pyproject.toml' -g 'brakeman.ignore' -g '.editorconfig' \
  -g 'eslint.config.*' -g '.golangci.y*ml' -g '!**/node_modules/**' \
  '\b(exclude_dirs|skips)\b|"fingerprint"|dotnet_diagnostic\.(CA(2100|3\d{3}|5\d{3})|SCS\d{4})\.severity\s*=\s*(none|silent|suggestion)|^\s*ignores\s*:|exclude-rules|excludes:\s*\[?\s*G\d{3}' .

# 6. Hidden Unicode in AI context files — the files an agent loads as instructions (the learning pack's KN-35
#    handover; its context-load-scan §5 prints the list). Overrides, isolates, zero-widths and tag characters only:
#    LRM / RLM (U+200E/F) inside Arabic or Hebrew prose are legitimate and never matched (precedents/learning.md P-26).
#    --no-ignore: a gitignored CLAUDE.local.md is still loaded every session.
h 6 'hidden characters in files an agent loads'
rg -n --hidden --no-ignore --pcre2 -g '**/{CLAUDE,CLAUDE.local,AGENTS,GEMINI}.md' -g '**/.cursor/rules/**' -g '**/.cursorrules' -g '**/.github/copilot-instructions.md' \
  -g '**/.github/instructions/**' -g '**/ai/**/*.md' -g '**/.claude/**/*.md' -g '!**/node_modules/**' \
  '[\x{202A}-\x{202E}\x{2066}-\x{2069}\x{200B}-\x{200D}\x{2060}\x{FEFF}\x{E0000}-\x{E007F}]' .
} | awk '/^rg [A-Za-z0-9]+ exit [01]$/{next} /^== /{if(t!="")z=z" "id; t=$0; id=$2; next} $0==""&&t!=""{next} {if(t!=""){print "\n" t; t=""} print} END{if(t!="")z=z" "id; print "\nRan, no hits:" (z==""?" none":z)}'
