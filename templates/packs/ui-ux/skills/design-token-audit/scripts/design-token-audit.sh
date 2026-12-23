#!/usr/bin/env bash
# design-token-audit.sh: the search lanes of design-token-audit. Read the hits, not this file.
#
# Usage:  design-token-audit.sh [root]
# Prints: one "== §N" heading per class, then its hits. A heading with nothing under it was searched and is empty;
#         a lane that could not run prints NOT-RUN or BLOCKED. A hit is a candidate, never a finding.
# Exit:   0 ran · 2 bad root or a blocked lane · 3 ripgrep with PCRE2 absent (nothing was searched)
# Needs:  rg built with PCRE2. Shell: bash 3.2 and later.
export LC_ALL=C
exec 2>&1
command -v rg >/dev/null 2>&1 && rg --pcre2-version >/dev/null 2>&1 || { echo "NOT-RUN: every lane (ripgrep with PCRE2 is not installed)"; exit 3; }
cd "${1:-.}" || { echo "NOT-RUN: no such root: $1"; exit 2; }
rg() { command rg "$@"; local rc=$?; [ $rc -gt 1 ] && echo "NOT-RUN: a search in this section failed (rg exit $rc)" >&2; return $rc; }
say() { printf '\n== %s\n' "$1"; }

ROOTS=( $(rg -l --pcre2 '"(?:react|react-dom|vue|svelte|@angular/core|solid-js|preact|astro|lit|react-native)"\s*:' -g '**/package.json' -g '!**/node_modules/**' . | xargs -n1 dirname | sort -u) ); [ ${#ROOTS[@]} -eq 0 ] && ROOTS=(.)
X=(-g '!**/node_modules/**' -g '!**/{dist,build,out,.next,.nuxt,.output,.svelte-kit,.angular,coverage,storybook-static,generated,__generated__}/**'
   -g '!**/{test,tests,__tests__,__mocks__,mocks,e2e,fixtures,__fixtures__,playwright,cypress,scripts,tools}/**' -g '!**/*.{test,spec,stories,story,e2e,cy,mock}.*' -g '!**/*.{test-data,fixture,fixtures}.*'
   -g '!*.{md,mdx,snap,map,lock,json,yml,yaml,svg}' -g '!**/{locales,locale,i18n,translations,docs,illustrations,emails,email,vendor}/**' -g '!/ai/**' -g '!**/*.min.*')
S=(-g '*.{css,scss,sass,less,pcss,styl}'); M=(-g '*.{jsx,tsx,vue,svelte,astro,html}'); K=(-g '*.{jsx,tsx,js,ts,vue,svelte,astro,html}')
U=(-g '*.{css,scss,sass,less,pcss,js,jsx,ts,tsx,mjs,vue,svelte,astro,html}')
NC=(rg -v --pcre2 '^[^:]+:\d+:\s*(?://|/\*|\*(?:\s|/|$)|\{/\*|<!--)')   # drops comment-only lines
TB='(?:[^>{]|\{(?:[^{}]|\{[^{}]*\})*\})*'                                  # JSX-aware tag body
say '§0a lanes and versions'
# 0a lanes and versions. 0b CSS token sources (handled per line by the §1 lookbehinds). 0c whole-file token sources
#    (JS/TS/JSON — dropped from every literal grep). 0d the DS root(s). 0e is the theme semantic (gates §8)?
rg -n --no-heading --pcre2 '"(?:tailwindcss|@tailwindcss/(?:vite|postcss)|style-dictionary|styled-components|@emotion/react|@vanilla-extract/css|@pandacss/dev|unocss|@mui/material|@chakra-ui/react|@mantine/core|vuetify|primevue|nativewind|stylelint|stylelint-declaration-strict-value|eslint-plugin-better-tailwindcss|eslint-plugin-tailwindcss|typescript-eslint|@ast-grep/cli)"\s*:' -g '**/package.json' -g '!**/node_modules/**' "${ROOTS[@]}"
say '§0b CSS token sources'
rg -n --no-heading --pcre2 '^\s*@theme\b|^\s*:root\s*(?:,[^{]*)?\{|^\s*(?:\.dark|html\.dark|\[data-theme[^\]]*\])\s*[,{]' "${S[@]}" "${X[@]}" "${ROOTS[@]}"
say '§0c token files · §0d design-system roots · §0e files that declare semantic colours (0: §8 does not apply)'
TOKF=( $( { rg --files -g '**/tailwind.config.*' -g '**/*.tokens.json' -g '**/{tokens,design-tokens}.json' -g '!**/node_modules/**' "${ROOTS[@]}"
  rg -l --pcre2 '"\$value"\s*:' -g '*.json' -g '!**/node_modules/**' "${ROOTS[@]}"
  rg -l --pcre2 '\b(?:createTheme|createGlobalTheme|createThemeContract|defineTokens|defineSemanticTokens|createSystem|extendTheme)\s*\(' -g '*.{js,ts,mjs,tsx}' "${X[@]}" "${ROOTS[@]}"; } | sort -u ) ); printf 'token file: %s\n' "${TOKF[@]}"
TF=(-e '^$^'); for f in "${TOKF[@]}"; do TF+=(-e "^${f}:"); done; DROP=(grep -v "${TF[@]}")
DSR=( $(rg --files "${X[@]}" "${ROOTS[@]}" | rg --pcre2 -o '^.*?/(?:components/ui|shared/ui|ui-kit|design-system|packages/ui/src)(?=/)' | sort -u) ); printf 'DS root: %s\n' "${DSR[@]}"
rg -l --pcre2 -e '--color-(?:primary|secondary|accent|brand|surface|muted|destructive|success|danger|warning|info|foreground|background)\b|^\s*--(?:primary|brand|surface|destructive|accent)\s*:' "${S[@]}" "${X[@]}" "${ROOTS[@]}" | wc -l
say '§1 raw colour outside a token definition'
# 1. Colour literal outside a token definition (D-01). The two `--` lookbehinds need PCRE2 >= 10.43 (rg 15.2.0 ships 10.45);
#    older builds run the fallback, which drops them and filters custom-property lines after. 1b: native colour constructors.
P1='(?<!--[\w-]{1,60}:\s{0,3})(?<!--[\w-]{1,60}:\s{0,3}[^;{}]{1,80})(?<!href=["\x27])(?<!to=["\x27])(?<![&\w])(?:#(?:[0-9a-fA-F]{8}|[0-9a-fA-F]{6}|[0-9a-fA-F]{3,4})(?![\w-])(?!\s*\{)|(?<![\w-])(?:rgba?|hsla?|oklch|oklab|hwb)\((?!\s*(?:var\(|from\s+var\()))'
if rg --pcre2-version | awk 'NR==1{split($2,v,".");exit !(v[1]>10||(v[1]==10&&v[2]>=43))}'; then rg -n --pcre2 "$P1" "${U[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | "${DROP[@]}"
else rg -n --pcre2 "${P1#*\{1,80\})}" "${U[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | "${DROP[@]}" | rg -v --pcre2 '^[^:]+:\d+:.*--[\w-]+\s*:\s*[^;]*(?:#|rgb|hsl|okl|hwb)'; fi
say '§1b native colour constructor outside the theme'
rg -n --pcre2 '\bColor\(\s*0x[0-9A-Fa-f]{6,8}\s*\)|\bColor\.from(?:ARGB|RGBO)\(|\b(?:UI|NS)?Color\(\s*red\s*:|\bColor\(\s*red\s*=' -g '*.{dart,kt,swift}' "${X[@]}" -g '!**/{theme,themes}/**' -g '!**/*{Theme,Colors,Tokens}*.{dart,kt,swift}' "${ROOTS[@]}" | "${NC[@]}"
say '§2 Tailwind arbitrary value on a token axis'
# 2. Tailwind arbitrary value on a token axis (D-02): colour, spacing, type, radius, shadow, z. Layout sizes (w/h/min/max/inset)
#    and `var(` / `calc(` / `theme(` / `--` bodies are not this class.
rg -n --pcre2 '(?<![\w-])(?:[\w-]+:)*!?-?(?:bg|text|border(?:-[xytrblse])?|ring|ring-offset|fill|stroke|from|via|to|shadow|outline|decoration|accent|caret|divide|placeholder|p[xytrblse]?|m[xytrblse]?|gap(?:-[xy])?|space-[xy]|rounded(?:-[a-z]+)?|z|leading|tracking|font)-\[(?!var\(|calc\(|theme\(|--)(?:#|rgba?\(|hsla?\(|oklch\(|-?\d)' "${K[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | "${DROP[@]}"
say '§3 inline style literal'
# 3. Inline style literal (D-03): React style objects, Vue :style and static style, Angular [style.x] / [ngStyle]. 0 and % skipped.
rg -n --pcre2 'style=\{\{[^}]*\b(?:color|background\w*|border\w*Color|margin\w*|padding\w*|fontSize|fontWeight|lineHeight|letterSpacing|gap|borderRadius|boxShadow|zIndex)\s*:\s*["\x27\x60]?(?:#|-?(?!0(?![.\d]))(?!\d+(?:\.\d+)?%)\d|rgb|hsl|oklch)|:style="\{[^"]*\b(?:color|background\w*|margin\w*|padding\w*|fontSize|fontWeight|lineHeight|gap|borderRadius|boxShadow|zIndex)\s*:\s*\x27?(?:#|-?(?!0(?![.\d]))(?!\d+(?:\.\d+)?%)\d|rgb|hsl)|(?<![:\w.-])style="[^"]*\b(?:color|background(?:-color)?|border(?:-\w+)?-color|margin(?:-\w+)?|padding(?:-\w+)?|font-size|font-weight|line-height|gap|border-radius|box-shadow|z-index)\s*:\s*(?:#|-?(?!0(?![.\d]))(?!\d+(?:\.\d+)?%)\d|rgb|hsl)|\[style\.(?:color|background(?:-color)?|margin[\w-]*|padding[\w-]*|font-size|z-index)(?:\.px)?\]="[^"]*(?:#|\d)|\[ngStyle\]="\{[^"]*\x27(?:color|background[\w-]*|margin[\w.-]*|padding[\w.-]*|font-size[\w.-]*|z-index)\x27\s*:\s*\x27?(?:#|\d|rgb)' "${M[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
say '§4 z-index number'
# 4. z-index magic numbers (D-04): two or more digits, any syntax.
rg -n --pcre2 '(?<![\w-])z-index\s*:\s*-?\d{2,}|\bzIndex\s*:\s*-?\d{2,}|(?<![\w-])-?z-\[-?\d+\]' "${U[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | "${DROP[@]}"
say '§5 !important'
# 5. !important and the Tailwind important modifier (D-05): v3 prefix `!mt-2`, v4 suffix `mt-2!`. Only inside a class
#    string: a bound `:class="{ a: !b }"` or `className={!open && …}` is JS, where `!` is negation.
rg -n --pcre2 '!important\b|(?:(?<![:\w.-])class(?:Name)?=\{?["\x27\x60][^"\x27\x60]*?(?<![\w-]))![a-z][\w:-]*|(?:(?<![:\w.-])class(?:Name)?=\{?["\x27\x60][^"\x27\x60]*?)[a-z0-9\]]!(?=[\s"\x27\x60])' "${U[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
say '§6 native element styled where the system exports one'
# 6. A native element styled outside the DS root, in a file that does not import the DS equivalent (D-06; rg fallback —
#    the ast-grep lane below is primary). Per app root: a root is paired only with the DS roots inside it or in a
#    workspace package its package.json names (owner = longest ROOTS prefix), and a pair runs only when that DS exports it.
own() { printf '%s\n' "${ROOTS[@]}" | awk -v d="$1/" 'index(d, $0 "/")==1 {print length($0) "\t" $0}' | sort -n | tail -1 | cut -f2; }
for root in "${ROOTS[@]}"; do RDIR=(); for d in "${DSR[@]}"; do o=$(own "$d"); nm=$(rg -o -m1 --pcre2 '"name"\s*:\s*"\K[^"]+' "$o/package.json" | head -1)
  { [ "$o" = "$root" ] || { [ -n "$nm" ] && rg -q -F "\"$nm\"" "$root/package.json"; }; } && RDIR+=("$d"); done; [ ${#RDIR[@]} -eq 0 ] && continue
  NEST=( $(printf '%s\n' "${ROOTS[@]}" | awk -v r="$root" '$0!=r && index($0, r "/")==1 {sub(/^\.\//, ""); print "-g\n!" $0 "/**"}') )
  for pair in 'button:Button:<button\b(?='"$TB"'\bclass(?:Name)?\s*=)' 'dialog:Dialog:<(?:div|section)\b(?='"$TB"'(?:\brole=["\x27](?:dialog|alertdialog)["\x27]|\baria-modal\s*=|\bfixed inset-0\b))' 'select:Select:<select\b' 'checkbox:Checkbox:<input\b(?='"$TB"'\btype=["\x27]checkbox["\x27])' 'tabs:Tabs:\brole=["\x27]tablist["\x27]'; do
    f=${pair%%:*}; r=${pair#*:}; n=${r%%:*}; p=${r#*:}
    rg --files "${RDIR[@]}" | rg -q -i "/${f}s?\.(?:tsx|jsx|vue|svelte)$" || continue
    rg -l0 -U --pcre2 "$p" "${M[@]}" "${X[@]}" $(printf -- "-g !%s/** " "${RDIR[@]#./}") "${NEST[@]}" "$root" | xargs -0 -r rg --files-without-match -U --pcre2 "import\s*(?:type\s+)?\{[^}]*\b${n}\b[^}]*\}|import\s+${n}\b" | sed "s/^/§6 ${f} → ${n}: /"
  done; done
say '§6 (ast-grep) native button styled where Button is not imported'
AG="$( { [ -x node_modules/.bin/ast-grep ] && echo node_modules/.bin/ast-grep; } || command -v ast-grep || true)"
[ -n "$AG" ] || echo "§6 ast-grep NOT-RUN (ast-grep not installed — to enable: npm i -D @ast-grep/cli@0.45.3, or brew install ast-grep) → grep 6 is the lane"
[ -n "$AG" ] && "$AG" scan --globs '!**/components/ui/**' --globs '!**/shared/ui/**' --json=compact "${ROOTS[@]}" --inline-rules '
id: ds-native-button
language: tsx
rule:
  kind: jsx_opening_element
  all:
    - has: { field: name, regex: "^button$" }
    - has: { kind: jsx_attribute, regex: "^className=", stopBy: end }
  not:
    inside: { kind: program, stopBy: end, has: { kind: import_statement, regex: "\\bButton\\b", stopBy: end } }'
say '§7 deprecated exports of the system (then search their consumers)'
# 7. Deprecated DS exports: the names (read), then their consumers (the typed lint lane is primary).
[ ${#DSR[@]} -gt 0 ] && rg -n -U --pcre2 -o '@deprecated\b[^\n]*\n(?:\s*\*[^\n]*\n)*?\s*\*/\s*\n\s*export\s+(?:declare\s+)?(?:const|function|class|let|type|interface)\s+(\w+)' -r '$1' "${DSR[@]}"
say '§8 default-palette class (only when §0e is above 0)'
# 8. Default-palette utility on a semantic theme (D-08) — only when 0e > 0.
rg -n --pcre2 '(?<![\w-])(?:[\w-]+:)*!?(?:bg|text|border(?:-[xytrblse])?|ring|ring-offset|fill|stroke|from|via|to|outline|decoration|divide|placeholder|accent|caret|shadow)-(?:slate|gray|zinc|neutral|stone|red|orange|amber|yellow|lime|green|emerald|teal|cyan|sky|blue|indigo|violet|purple|fuchsia|pink|rose)-(?:50|[1-9]00|950)\b' "${K[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | "${DROP[@]}"
say '§8b primitive token used where a semantic one exists (only when 8p is above 0)'
# 8b. Primitive tier used where a semantic tier aliases it (AL-08). 8p counts declared palette ramps; 0 → 8b is N/A.
#     Definitions (`--color-primary: var(--blue-500)`) are the semantic layer itself and are dropped by the last filter.
PRIM='(?:slate|gray|grey|zinc|neutral|stone|red|orange|amber|yellow|lime|green|emerald|teal|cyan|sky|blue|indigo|violet|purple|fuchsia|pink|rose|brand)-(?:50|[1-9]00|950)'
echo "8p primitive ramps: $(rg -c --pcre2 -e "^\s*--(?:color-)?${PRIM}\s*:" "${S[@]}" "${X[@]}" "${ROOTS[@]}" | awk -F: '{s+=$NF}END{print s+0}')"
rg -n --pcre2 -e "var\(\s*--(?:color-)?${PRIM}\s*[,)]|(?<![\w-])(?:[\w-]+:)*!?(?:bg|text|border(?:-[xytrblse])?|ring|fill|stroke|outline|from|via|to|decoration|shadow)-\(--(?:color-)?${PRIM}\)" "${U[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | "${DROP[@]}" | rg -v --pcre2 '^[^:]+:\d+:\s*--[\w-]+\s*:'
say '§9 declared tokens nothing reads'
# 9. Declared CSS tokens no `var()`, no v4 `(--x)` shorthand and no Tailwind 4 utility references (D-09). Candidates, read
#    before reporting. NS lists the v4 theme namespaces a utility reads: `--z-index-chrome` is `z-chrome`.
T="$(mktemp -d "${TMPDIR:-/tmp}/dta.XXXXXX")" || { echo "NOT-RUN: §9 (no writable temp folder)"; exit 2; }; trap 'rm -rf "$T"' EXIT; NS='color|font|text|font-weight|tracking|leading|breakpoint|container|spacing|radius|shadow|inset-shadow|drop-shadow|blur|perspective|aspect|ease|animate|z-index|transition-duration|default-transition-duration|animation-duration'
rg -o -N --no-filename --pcre2 '^\s*\K--[\w-]+(?=\s*:)' "${S[@]}" -g '!**/node_modules/**' "${ROOTS[@]}" | sort -u > "$T/dta-decl"
rg -o -N --no-filename --pcre2 '\(\s*\K--[\w-]+' "${U[@]}" -g '!**/node_modules/**' "${ROOTS[@]}" | sort -u | comm -23 "$T/dta-decl" - > "$T/dta-unref"
sed -nE "s/^--($NS)-(.+)$/\2/p" "$T/dta-unref" | sort -u | sed 's/.*/(?<=[-:])&(?![\\w-])/' > "$T/dta-ns"
[ -s "$T/dta-ns" ] && rg -o -N --no-filename --pcre2 -f "$T/dta-ns" "${K[@]}" -g '*.css' -g '!**/node_modules/**' "${ROOTS[@]}" | sort -u > "$T/dta-nsused" || : > "$T/dta-nsused"
grep -v -E -x -e "--($NS)-($(paste -sd'|' "$T/dta-nsused"))" "$T/dta-unref"
say '§10 off-scale literal in a stylesheet or CSS-in-JS'
# 10. Off-scale spacing, type, radius or shadow literal in stylesheets and CSS-in-JS (D-10). 0, 1px, var()/calc()/clamp() skipped.
rg -n --pcre2 '(?<![\w-])(?:(?:margin|padding|inset)(?:-(?:top|right|bottom|left|inline|block)(?:-(?:start|end))?)?|gap|row-gap|column-gap|font-size|line-height|letter-spacing|border(?:-(?:top|bottom)-(?:left|right))?-radius)\s*:\s*(?![^;{}]*(?:var|calc|clamp|min|max|env|theme)\()[^;{},]*?(?<![\w.#-])(?!0(?:\.0+)?(?:px|rem|em)?\b)(?!1px\b)\d+(?:\.\d+)?(?:px|rem|em)\b|(?<![\w-])box-shadow\s*:\s*(?!\s*(?:none|var\(|inherit|initial|unset))[^;{}]*\d+px' "${S[@]}" -g '*.{vue,svelte,astro,js,jsx,ts,tsx}' "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | "${DROP[@]}"
exit 0
