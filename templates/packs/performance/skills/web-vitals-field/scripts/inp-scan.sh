#!/usr/bin/env bash
# Prints candidate lines, grouped by the detector numbers of the pattern inp-responsiveness.md. A hit is a place to read, never a finding.
# Usage: from the repository root:  bash inp-scan.sh [UI root ...]     (default: every package that uses a UI library)
# Env:   SCAN=<dir> full output, one file per group · CAP=<n> lines printed per group (40)
# Exit:  0 ran · 1 a group could not run (named NOT-RUN) · 3 nothing ran
if [ $# -gt 0 ]; then ROOTS=("$@"); else ROOTS=(); fi
for r in "$@"; do [ -e "$r" ] || { echo "NOT-RUN: every group; no such root: $r"; exit 3; }; done
command -v rg >/dev/null 2>&1 || { echo 'NOT-RUN: every group; ripgrep (rg) is absent. Read by the questions on the page.'; exit 3; }
rg --pcre2-version >/dev/null 2>&1 || { echo 'NOT-RUN: every group; this rg has no PCRE2. Read by the questions on the page.'; exit 3; }
SCAN="${SCAN:-$(mktemp -d "${TMPDIR:-/tmp}/inp-scan.XXXXXX")}"; mkdir -p "$SCAN"; rm -f "$SCAN"/*.hits "$SCAN"/none "$SCAN"/bad; E="$SCAN/err"
g() {
  cat > "$SCAN/$1.hits"; local n; n=$(wc -l < "$SCAN/$1.hits" | tr -d ' ')
  if [ -s "$E" ]; then printf '\nNOT-RUN %s: the search failed, any hits below are partial: %s\n' "$1" "$(head -1 "$E")"; echo "$1" >> "$SCAN/bad"
  elif [ "$n" -eq 0 ]; then printf ' %s' "$1" >> "$SCAN/none"; return; fi
  printf '\n== %s %s (%s)\n' "$1" "$2" "$n"
  awk -v cap="${CAP:-40}" 'NR <= cap { print substr($0, 1, 260) }' "$SCAN/$1.hits"
  if [ "$n" -gt "${CAP:-40}" ]; then echo "... $((n - ${CAP:-40})) more in $SCAN/$1.hits"; fi
}
if [ ${#ROOTS[@]} -eq 0 ]; then
  ROOTS=( $(rg -l --pcre2 '"(?:react|react-dom|vue|svelte|@angular/core|solid-js|preact|astro)"\s*:' -g '**/package.json' -g '!**/node_modules/**' . | xargs -n1 dirname | sort -u) )
  if [ ${#ROOTS[@]} -eq 0 ]; then ROOTS=(.); fi
fi
FX=(-g '!**/node_modules/**' -g '!**/{dist,build,out,.next,.nuxt,.output,.svelte-kit,.angular,coverage,storybook-static}/**'
    -g '!**/{test,tests,__tests__,__mocks__,mocks,e2e,fixtures,__fixtures__,scripts,tools,playwright,cypress}/**'
    -g '!**/*.{test,spec,stories,story}.*' -g '!*.{md,mdx,snap,map}' -g '!**/{locales,locale,i18n,translations}/**' -g '!**/docs/**' -g '!**/*.min.*')
UI=(-g '*.{js,jsx,ts,tsx,mjs,vue,svelte,astro,html}')
{ rg -n --no-heading 'babel-plugin-react-compiler|reactCompiler' -g '**/package.json' -g '**/{next,vite,babel,rsbuild}.config.*' -g '!**/node_modules/**' "${ROOTS[@]}"; } 2>"$E" | g 0a 'React Compiler is on (gate for section 3)'
{ rg -l 'scheduler\.yield|yieldToMain|requestIdleCallback|scheduler\.postTask' "${UI[@]}" "${FX[@]}" "${ROOTS[@]}"; } 2>"$E" | g 0b 'files that already yield'
{ rg -n --no-heading --pcre2 '\bon(?:Click|Change|Input|Submit|KeyDown|KeyUp|Drop|Paste)\s*=\s*\{[^}\n]*(?:\.(?:sort|toSorted|filter|reduce)\(|\bJSON\.parse\(|\bstructuredClone\()|@(?:click|input|change|submit|keyup)="[^"]*\.(?:sort|filter|reduce)\(' "${UI[@]}" "${FX[@]}" "${ROOTS[@]}"; } 2>"$E" | g 1a 'inline handler that sorts, filters, parses or clones'
{ rg -n -U --pcre2 --max-columns 160 '\b(?:(?:const|let)\s+(?:handle|on)[A-Z]\w*\s*=\s*(?:useCallback\(\s*)?(?:async\s*)?(?:\([^)\n]*\)|\w+)\s*=>|function\s+(?:handle|on)[A-Z]\w*\s*\()[^\n]*\n(?:[^\n]*\n){0,10}?[^\n]*(?:\.(?:sort|toSorted|reduce)\(|\bJSON\.parse\(|\bstructuredClone\()' "${UI[@]}" "${FX[@]}" "${ROOTS[@]}"; } 2>"$E" | g 1b 'named handler whose first lines do the same'
{ comm -23 <(rg -l --pcre2 '\bset\w*(?:Query|Search|Filter|Term|Keyword)\w*\(\s*(?:e|ev|event)\.(?:target|currentTarget)\.value' "${UI[@]}" "${FX[@]}" "${ROOTS[@]}" | sort) \
         <(rg -l 'useDeferredValue|useTransition|startTransition|debounce|throttle' "${UI[@]}" "${FX[@]}" "${ROOTS[@]}" | sort) |
  while read -r f; do rg -l --pcre2 '\.(?:filter|sort|toSorted)\(' "$f"; done; } 2>"$E" | g 1c 'typed query filters or sorts, and nothing defers it'
{ rg -n -U --pcre2 '\.style\.\w+\s*=[^\n]*\n(?:[^\n]*\n){0,3}?[^\n]*\b(?:offset(?:Width|Height|Top|Left)|client(?:Width|Height)|scroll(?:Top|Height|Width)|getBoundingClientRect|getComputedStyle)\b' "${UI[@]}" "${FX[@]}" "${ROOTS[@]}"; } 2>"$E" | g 2a 'style written, then geometry read'
{ rg -n -U --pcre2 '(?:\bfor\s*\(|\bwhile\s*\(|\.forEach\(|\.map\()[^\n]*\n?(?:[^\n]*\n){0,3}?[^\n]*\b(?:getBoundingClientRect|getComputedStyle|offset(?:Width|Height|Top|Left))\b' "${UI[@]}" "${FX[@]}" "${ROOTS[@]}"; } 2>"$E" | g 2b 'geometry read inside a loop'
{ rg -l --pcre2 'addEventListener\(\s*["\x27](?:scroll|resize|wheel|pointermove|mousemove)["\x27]|\bon(?:Scroll|Wheel|PointerMove|MouseMove)\s*=' "${UI[@]}" "${FX[@]}" "${ROOTS[@]}"; } 2>"$E" | g 2c 'files with scroll, resize, wheel or pointer handlers'
{ rg -n --no-heading --pcre2 '<\w+(?:\.Provider|Context)\s+value=\{\s*[\{\[]' "${UI[@]}" "${FX[@]}" "${ROOTS[@]}"; } 2>"$E" | g 3a 'context value built inline'
ST=$(rg -o --no-filename --pcre2 '\b(use[A-Z]\w*)\s*=\s*create(?:WithEqualityFn)?\s*(?:<[^>]*>)?\s*\(' -r '$1' "${UI[@]}" "${FX[@]}" "${ROOTS[@]}" | sort -u | paste -sd'|' -)
{ rg -n --no-heading --pcre2 "\\buseSelector\\(\\s*\\(?\\s*(\\w+)\\s*\\)?\\s*=>\\s*\\1\\s*\\)${ST:+|\\b(?:$ST)\\(\\s*\\)}" "${UI[@]}" "${FX[@]}" "${ROOTS[@]}"; } 2>"$E" | g 3b 'selector that returns the whole state'
{ rg -n --no-heading --pcre2 '\bdeep:\s*true\b|\b(?:ref|reactive)\(\s*new\s+(?:Chart|mapboxgl\.Map|L\.map|THREE\.\w+)|\{\{\s*\w+\([^)]*\)\s*\}\}' -g '*.{vue,ts,js}' "${FX[@]}" "${ROOTS[@]}"; } 2>"$E" | g 4a 'Vue: deep watch, reactive third-party instance, call in a template'
{ rg -n --no-heading --pcre2 '@for\s*\([^)]*track\s+\$index|\bpure\s*:\s*false\b|ChangeDetectionStrategy\.(?:Default|Eager)\b' -g '*.{ts,html}' "${FX[@]}" "${ROOTS[@]}"; } 2>"$E" | g 4b 'Angular: track $index, impure pipe, eager change detection'
{ rg -n -U --pcre2 '\$effect\(\s*\(\)\s*=>\s*\{\s*\w+\s*=' -g '*.svelte' "${FX[@]}" "${ROOTS[@]}"; } 2>"$E" | g 4c 'Svelte: an effect that only derives a value'
printf '\nsearched, no hit:%s\n' "$(cat "$SCAN/none" 2>/dev/null || echo ' none')"
[ ! -s "$SCAN/bad" ]
