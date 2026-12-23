#!/usr/bin/env bash
# a11y-scan.sh: the searches of a11y-scan, one group per shape. Group N feeds class N of the page. It reads source only: the page itself is judged in a browser (a11y-probes.ts).
# Usage: a11y-scan.sh [repo-root] [--only=<group prefix>] [--max=<lines per group, default 60>]
# A group prints its hits, `0 hits`, or NOT-RUN with the reason. A hit is a candidate, never a finding.
# Exit: 0 ran · 2 usage · 3 ripgrep missing (nothing ran). Works on bash 3.2.
export LC_ALL=C
ROOT=.; MAX=60; ONLY=''
for a in "$@"; do
  case "$a" in
    --max=*) MAX="${a#*=}" ;;
    --only=*) ONLY="${a#*=}" ;;
    -h|--help) sed -n '2,5p' "$0"; exit 0 ;;
    -*) echo "unknown flag: $a" >&2; exit 2 ;;
    *) ROOT="$a" ;;
  esac
done
cd "$ROOT" || exit 2
command -v rg >/dev/null 2>&1 || { echo 'NOT-RUN: every group (ripgrep is not installed). Search by hand with the words on the page.'; exit 3; }
WORK="$(mktemp -d "${TMPDIR:-/tmp}/a11y-scan.XXXXXX")" || exit 2
trap 'rm -f "$WORK"/*; rmdir "$WORK"' EXIT
O="$WORK/out"; E="$WORK/err"
g() { GID="$1"; GT="$2"; case "$1" in "$ONLY"*) return 0 ;; *) return 1 ;; esac; }
show() {
  n=$(wc -l < "$O" | tr -d ' ')
  if [ -s "$E" ] && [ "$n" = 0 ]; then printf '\n== %s  NOT-RUN (%s)  %s\n' "$GID" "$(head -1 "$E")" "$GT"; return; fi
  printf '\n== %s  %s hits  %s\n' "$GID" "$n" "$GT"
  [ -s "$E" ] && printf 'PARTIAL (%s)\n' "$(head -1 "$E")"
  head -n "$MAX" "$O" | cut -c1-400
  [ "$n" -gt "$MAX" ] && printf '... %s more: --only=%s --max=%s\n' "$((n-MAX))" "$GID" "$n"
  return 0
}
ROOTS=( $(rg -l --pcre2 '"(?:react|react-dom|vue|svelte|@angular/core|solid-js|preact|astro|@builder\.io/qwik|lit)"\s*:' -g '**/package.json' -g '!**/node_modules/**' . | xargs -n1 dirname | sort -u) ); [ ${#ROOTS[@]} -eq 0 ] && ROOTS=(.)
X=(-g '!**/node_modules/**' -g '!**/{dist,build,out,.next,.nuxt,.output,.svelte-kit,.angular,coverage,storybook-static}/**' -g '!**/docs/**' -g '!/ai/**' -g '!**/*.min.*')
S=(-g '*.{jsx,tsx,vue,svelte,astro,html,css,scss,sass,less,pcss,ts,js,mjs}' -g '!**/*.{test,spec,stories,story,e2e,flow,d}.*' -g '!**/{test,tests,__tests__,__mocks__,mocks,e2e,fixtures,playwright,cypress,scripts}/**' -g '!**/{locales,locale,i18n,translations}/**')
T=(--hidden -g '*.{ts,tsx,js,jsx,mjs,cjs,vue,svelte,json,yml,yaml}' -g '!.git/**' -g '!**/package.json' -g '!*.lock' -g '!**/{locales,locale,i18n,translations}/**')
NC=(rg -v --pcre2 '^[^:]+:\d+:\s*(?://|/\*|\*(?:\s|/|$)|\{/\*|<!--|#(?!\{))')   # drops comment-only lines

if g 0a 'tool versions'; then {
rg -n --no-heading --pcre2 '"(?:axe-core|@axe-core/(?:playwright|cli|react|puppeteer|webdriverjs)|@playwright/test|playwright|@storybook/addon-a11y|@storybook/addon-vitest|@storybook/test-runner|cypress-axe|jest-axe|vitest-axe|axe-playwright|pa11y(?:-ci)?|lighthouse|@lhci/cli|@guidepup/[\w-]+)"\s*:' -g '**/package.json' -g '!**/node_modules/**' "${ROOTS[@]}"
} > "$O" 2> "$E"; show; fi

if g 0b 'the Playwright set-up: testDir and testMatch name the file to write'; then {
rg -n --pcre2 '\b(?:testDir|testMatch|storageState|webServer|baseURL)\b' -g '**/playwright.config.*' "${X[@]}" "${ROOTS[@]}"
} > "$O" 2> "$E"; show; fi

if g 0c 'every place axe already runs'; then {
rg -n --pcre2 'new AxeBuilder\b|\baxe\.run\(|\bcheckA11y\(|\binjectAxe\(|toHaveNoViolations|configureAxe\(|axe-core/[\d.]+/axe|addon-a11y|\ba11y\s*:\s*\{|categories:accessibility' "${T[@]}" "${X[@]}" "${ROOTS[@]}"
} > "$O" 2> "$E"; show; fi

if g 0d 'how dark and right-to-left are set, and how to read them back'; then {
rg -n --pcre2 'prefers-color-scheme|\bdata-theme\b|classList\.(?:add|toggle|remove)\(\s*["\x27]dark\b|darkMode\s*:|@custom-variant\s+dark|documentElement\.(?:dir|lang)\s*=|\bdir\s*=\s*["\x27]rtl' "${S[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
} > "$O" 2> "$E"; show; fi

if g 2 'what opens a menu, dialog or panel'; then {
rg -n --pcre2 'aria-haspopup|aria-expanded|aria-controls|role=["\x27]tab["\x27]|<details\b|<dialog\b|popovertarget' "${S[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
} > "$O" 2> "$E"; show; fi

if g 4a 'layers that stay on screen and can cover the focus'; then {
rg -n --pcre2 'position\s*:\s*["\x27]?(?:fixed|sticky)\b|(?<![\w:-])(?:fixed|sticky)\b(?=[^"\x27`\n]*\b(?:top|bottom|inset|inset-x)-0\b)' "${S[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | rg -v --pcre2 '\binset-0\b|visibility:\s*hidden|opacity:\s*0\b|:\s*-\d{4,}px'
} > "$O" 2> "$E"; show; fi

if g 4b 'scroll padding'; then {
rg -n --pcre2 'scroll-padding|scroll-margin|(?<![\w-])scroll-(?:p|m)[tb]?-' "${S[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
} > "$O" 2> "$E"; show; fi

if g 6 'zoom locked, <html> with no lang, orientation locked'; then {
rg -n --pcre2 'user-scalable\s*=\s*(?:no|0)\b|maximum-scale\s*=\s*(?:1(?:\.0*)?|0?\.\d+)\b|userScalable\s*:\s*false|maximumScale\s*:\s*(?:1(?:\.0+)?|0?\.\d+)\b|<html\b(?![^>]*\blang=)[^>]*>|screen\.orientation\.lock\(|"orientation"\s*:\s*"(?:portrait|landscape)' -g '*.{html,webmanifest}' -g '**/*manifest*.json' -g '**/{layout,root,_document,app,index}.{tsx,jsx,vue,svelte,ts,js}' -g '**/app.html' "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
} > "$O" 2> "$E"; show; fi

if g 7a 'the a11y gate weakened'; then {
rg -n --pcre2 '\.disableRules\(|\.exclude\(\s*["\x27](?:main|body|html|#root|#app|#__next)["\x27]|includedImpacts|resultTypes\s*:\s*\[\s*["\x27]violations["\x27]\s*\]|\btest\s*:\s*["\x27](?:todo|off)["\x27]|["\x27]color-contrast["\x27]\s*:\s*\{\s*enabled\s*:\s*false|page\.accessibility\b|\.withTags\([^)]*\)\s*\.options\(' "${T[@]}" "${X[@]}" "${ROOTS[@]}"
} > "$O" 2> "$E"; show; fi

if g 7b 'a tag list with no wcag22aa'; then {
rg -n --pcre2 '\[(?![^\]]*wcag22aa)[^\]]*["\x27]wcag2a["\x27]|--tags[\s=](?!\S*wcag22aa)\S*wcag2' -g '*.{md,sh}' "${T[@]}" "${X[@]}" "${ROOTS[@]}"
} > "$O" 2> "$E"; show; fi

if g 7c 'stories raised to error'; then {
rg -c -U --pcre2 '\ba11y\s*:\s*\{[^}]*\btest\s*:\s*["\x27]error["\x27]' -g '*.{stories,story}.*' -g '**/.storybook/preview.*' --hidden "${X[@]}" "${ROOTS[@]}"
} > "$O" 2> "$E"; show; fi

if g 7d 'an axe run that never reads incomplete'; then {
rg -l --pcre2 'new AxeBuilder\b|\baxe\.run\(' "${T[@]}" "${X[@]}" "${ROOTS[@]}" | tr '\n' '\0' | xargs -0 -r rg --files-without-match '\bincomplete\b'
} > "$O" 2> "$E"; show; fi
