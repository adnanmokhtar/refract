#!/usr/bin/env bash
# render-correctness-scan.sh: the searches of render-correctness-scan, one group per shape. Group N feeds class N of the page.
# Usage: render-correctness-scan.sh [repo-root] [--only=<group prefix>] [--max=<lines per group, default 60>] [--lint]
# A group prints its hits, `0 hits`, or NOT-RUN with the reason. A hit is a candidate, never a finding.
# Exit: 0 ran · 2 usage · 3 ripgrep missing (nothing ran). Works on bash 3.2.
# Windows: jq ends its lines with CRLF there, unless told not to.
[[ ! ${OSTYPE:-} =~ ^(msys|cygwin) ]] || ! type -P jq >/dev/null || if command jq -bn 1 >/dev/null 2>&1; then jq() { command jq -b "$@"; }; else jq() { command jq "$@" | tr -d '\r'; return "${PIPESTATUS[0]}"; }; fi # -b came in 1.7
export LC_ALL=C
ROOT=.; MAX=60; ONLY=''; LINT=0
for a in "$@"; do
  case "$a" in
    --max=*) MAX="${a#*=}" ;;
    --only=*) ONLY="${a#*=}" ;;
    --lint) LINT=1 ;;
    -h|--help) sed -n '2,5p' "$0"; exit 0 ;;
    -*) echo "unknown flag: $a" >&2; exit 2 ;;
    *) ROOT="$a" ;;
  esac
done
cd "$ROOT" || exit 2
command -v rg >/dev/null 2>&1 || { echo 'NOT-RUN: every group (ripgrep is not installed). Search by hand with the words on the page.'; exit 3; }
WORK="$(mktemp -d "${TMPDIR:-/tmp}/render-correctness-scan.XXXXXX")" || exit 2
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
ROOTS=( $(rg -l --pcre2 '"(?:react|react-dom|vue|svelte|@angular/core|solid-js|preact|@builder\.io/qwik)"\s*:' -g '**/package.json' -g '!**/node_modules/**' . | xargs -n1 dirname | sort -u) ); [ ${#ROOTS[@]} -eq 0 ] && ROOTS=(.)
X=(-g '!**/node_modules/**' -g '!**/{dist,build,out,coverage,.next,.nuxt,.output,.svelte-kit,.angular,storybook-static}/**' -g '!**/*.min.*'
   -g '!**/{test,tests,__tests__,spec,e2e,__mocks__,mocks,__fixtures__,stories,playwright,cypress,scripts,tools,locales,i18n,generated,__generated__}/**'
   -g '!**/*.{test,spec,e2e,stories,story,mock}.*' -g '!ai/**' -g '!docs/**')
UI=(-g '*.{js,jsx,ts,tsx,mjs,vue,svelte}')
LC='useEffect|useLayoutEffect|useInsertionEffect|onMounted|onBeforeMount|ngOnInit|ngAfterViewInit|afterNextRender|\$effect|onMount\(|createEffect|connectedCallback|useVisibleTask\$'
TB='(?:[^>{]|\{(?:[^{}]|\{[^{}]*\})*\})*'   # a JSX tag body that survives `onClick={() => x}`
PJ=(); [ -f package.json ] && [[ " ${ROOTS[*]} " != *" . "* ]] && PJ=(package.json)   # a workspace root holds the lint plugins

if g 0a 'libraries and lint plugins, with versions'; then {
rg -n --no-heading '"(react|next|react-router(-dom)?|vue|nuxt|svelte|@sveltejs/kit|@angular/core|solid-js|eslint-plugin-react-hooks|babel-plugin-react-compiler|@eslint-react/eslint-plugin|eslint-plugin-react|eslint-plugin-vue|eslint-plugin-svelte|angular-eslint|eslint-plugin-rxjs-x|pinia|zustand)"\s*:' -g '**/package.json' -g '!**/node_modules/**' "${PJ[@]}" "${ROOTS[@]}"
} > "$O" 2> "$E"; show; fi

if g 0b 'lint rules the config switches on'; then {
rg -n --no-heading --pcre2 '["\x27](?:react-hooks|react-compiler|@eslint-react/[\w-]+|react)/[\w-]+["\x27]\s*:' -g '{eslint.config,.eslintrc}*' -g '!**/node_modules/**' .   # rules the config switches on
} > "$O" 2> "$E"; show; fi

if g 0c 'React Compiler switched on'; then {
rg -n --no-heading 'reactCompiler|babel-plugin-react-compiler|react-compiler' -g '**/{next,vite,babel,rsbuild}.config.*' -g '**/.babelrc*' -g '!**/node_modules/**' "${ROOTS[@]}"
} > "$O" 2> "$E"; show; fi

if g 1a 'setState is the first statement of an effect: could render compute it?'; then {
rg -n -U --pcre2 'use(?:Layout)?Effect\(\s*\(\)\s*=>\s*\{\s*\Kset(?!SearchParams\b|Attribute\b|Item\b|Property\b|Header\b)[A-Z]\w*\((?![^)\n]*=>)' "${UI[@]}" "${X[@]}" "${ROOTS[@]}"
} > "$O" 2> "$E"; show; fi

if g 1b 'the state value is changed in place, then set'; then {
rg -n -U --pcre2 'const\s*\[\s*(\w+)\s*,\s*set\w+\s*\]\s*=\s*useState[\s\S]*?(?<![.\w])\K\1\.(?:push|splice|unshift|pop|shift|sort|reverse|fill|copyWithin)\(' "${UI[@]}" "${X[@]}" "${ROOTS[@]}"
} > "$O" 2> "$E"; show; fi

if g 1c 'a component declared inside a function body'; then {
rg -n --pcre2 '^[ \t]{2,}(?:const|let|function)\s+[A-Z]\w*\s*(?:=\s*(?:memo\(|React\.memo\(|forwardRef\()?\s*(?:\([^)\n]*\)|\w+)\s*=>|\()' -g '*.{jsx,tsx}' "${X[@]}" "${ROOTS[@]}"
} > "$O" 2> "$E"; show; fi

if g 1d 'Vue: a watch writes another ref'; then {
rg -n -U --pcre2 'watch(?:Effect)?\([^,\n]*,\s*\(?[^)\n]*\)?\s*=>\s*\{?\s*\w+\.value\s*=(?!=)' -g '*.{vue,ts,js}' "${X[@]}" "${ROOTS[@]}"
} > "$O" 2> "$E"; show; fi

if g 1e 'Svelte: $effect assigns state'; then {
rg -n -U --pcre2 '\$effect(?:\.pre)?\(\s*\(\)\s*=>\s*\{[^}]*?^\s*[A-Za-z_$][\w$]*\s*(?:=(?!=)|\+=|-=)' -g '*.{svelte,svelte.ts,svelte.js}' "${X[@]}" "${ROOTS[@]}"
} > "$O" 2> "$E"; show; fi

if g 1f 'Angular: effect() calls set or update'; then {
rg -n -U --pcre2 '\beffect\(\s*\(\)\s*=>\s*\{?(?:(?!\}\s*\)\s*;)[\s\S]){0,300}?\bthis\.\w+\.(?:set|update)\(' -g '*.ts' "${X[@]}" "${ROOTS[@]}"
} > "$O" 2> "$E"; show; fi

if g 1g 'state that takes its first value from a prop: does the prop change while the component stays?'; then {
rg -n -U --pcre2 '(?:function\s+[A-Z]\w*\s*\(|const\s+[A-Z]\w*[^=\n]*=\s*\(?)\s*\{[^}]*?\b(\w+)\b[^}]*\}[\s\S]{0,1500}?\K\buseState(?:<[^>\n]*>)?\(\s*(?:\(\)\s*=>\s*)?\1\b' -g '*.{jsx,tsx}' "${X[@]}" "${ROOTS[@]}"
rg -n --pcre2 '\b(?:useState(?:<[^>\n]*>)?|ref|reactive|signal|\$state)\(\s*(?:\(\)\s*=>\s*)?(?:\{\s*\.\.\.)?(?:this\.)?props\.' "${UI[@]}" "${X[@]}" "${ROOTS[@]}"
} > "$O" 2> "$E"; show; fi

if g 2a 'files that add a listener on mount and never remove one'; then {
rg -l0 'addEventListener\(' "${UI[@]}" "${X[@]}" "${ROOTS[@]}" | xargs -0 -r rg -l0 --pcre2 "$LC" | xargs -0 -r rg --files-without-match --pcre2 'removeEventListener|\bsignal\s*[:,}]|\bonce\s*:\s*true|useEventListener|AbortController'
} > "$O" 2> "$E"; show; fi

if g 2b 'files with setInterval and no clearInterval'; then {
rg -l0 'setInterval\(' "${UI[@]}" "${X[@]}" "${ROOTS[@]}" | xargs -0 -r rg --files-without-match 'clearInterval'
} > "$O" 2> "$E"; show; fi

if g 2c 'files with an observer and no disconnect'; then {
rg -l0 --pcre2 'new\s+(?:Resize|Intersection|Mutation|Performance)Observer\(' "${UI[@]}" "${X[@]}" "${ROOTS[@]}" | xargs -0 -r rg --files-without-match '\.disconnect\('
} > "$O" 2> "$E"; show; fi

if g 2d 'files with a socket, stream or worker never closed'; then {
rg -l0 --pcre2 'new\s+(?:WebSocket|EventSource|BroadcastChannel|SharedWorker|Worker)\(|\bio\(\s*[\x27"`\w]' "${UI[@]}" "${X[@]}" "${ROOTS[@]}" | xargs -0 -r rg --files-without-match --pcre2 '\.(?:close|disconnect|terminate)\('
} > "$O" 2> "$E"; show; fi

if g 2e 'files that subscribe on mount and never unsubscribe'; then {
rg -l0 --pcre2 '\.subscribe\(' "${UI[@]}" "${X[@]}" "${ROOTS[@]}" | xargs -0 -r rg -l0 --pcre2 "$LC" | xargs -0 -r rg --files-without-match --pcre2 'unsubscribe|\bunsub\w*|takeUntil|DestroyRef|toSignal|\|\s*async\b|\bfirst\(\)|\btake\(1\)|(?:=>|return)\s*[\w.]+\.subscribe\('
} > "$O" 2> "$E"; show; fi

if g 2f 'one-line effect that subscribes and returns nothing'; then {
rg -n --pcre2 'use(?:Layout)?Effect\(\s*\(\)\s*=>\s*\{(?:(?!\breturn\b).)*\b(?:addEventListener|setInterval|subscribe|observe|on)\((?:(?!\breturn\b).)*\}\s*,' "${UI[@]}" "${X[@]}" "${ROOTS[@]}"
} > "$O" 2> "$E"; show; fi

if g 2g 'a module-level Map or Set that only grows'; then {
rg -l0 --pcre2 '^(?:export\s+)?(?:const|let)\s+\w+\s*(?::[^=\n]+)?=\s*new\s+(?:Map|Set)\s*(?:<[^>\n]*>)?\(\s*\)' "${UI[@]}" "${X[@]}" "${ROOTS[@]}" | xargs -0 -r rg -l0 --pcre2 '\.(?:set|add)\(' | xargs -0 -r rg --files-without-match --pcre2 '\.delete\(|\.clear\(|\bmax\w*|\b[Ll][Rr][Uu]\b'
} > "$O" 2> "$E"; show; fi
KI='\bkey=\{\s*(?:i|idx|index|_i|ix)\s*\}|:key="\s*(?:i|idx|index)\s*"|\btrack\s+\$index\b'
KJ='\.map\(\s*\(\s*(?:\{[^{}]*\}|\[[^\]]*\]|[^,(){}\[\]]+),\s*(k|n|j)\s*\)\s*=>[\s\S]{0,600}?\K\bkey=\{\s*\1\s*\}'

if g 3a 'index used as key'; then {
rg -n --pcre2 "$KI"'|\{#each\s+[^}]*,\s*(\w+)\s*\(\s*\1\s*\)\s*\}|trackBy:\s*\w*[Ii]ndex' "${UI[@]}" -g '*.html' "${X[@]}" "${ROOTS[@]}"
rg -n -U --pcre2 "$KJ" "${UI[@]}" "${X[@]}" "${ROOTS[@]}"
} > "$O" 2> "$E"; show; fi

if g 3m 'files from 3a whose list also moves, adds or removes rows: read these first'; then {
{ rg -l --pcre2 "$KI" "${UI[@]}" -g '*.html' "${X[@]}" "${ROOTS[@]}"; rg -l -U --pcre2 "$KJ" "${UI[@]}" "${X[@]}" "${ROOTS[@]}"; } | sort -u | tr '\n' '\0' | xargs -0 -r rg -l --pcre2 '\.(?:sort|splice|unshift|toSorted|toSpliced|reverse)\(|(?:\b|(?<=on)|(?<=handle))(?:[Mm]ove|[Rr]emove|[Rr]eorder|[Ss]wap|[Ii]nsert)[A-Z]?\w*\(|\.filter\(\s*\(\s*_\w*\s*,\s*\w+\s*\)\s*=>\s*\w+\s*!==|useFieldArray|useSortable|draggable|\bindex=\{\s*(?:i|idx|index)\s*\}'
} > "$O" 2> "$E"; show; fi

if g 3b 'a key that changes on every render'; then {
rg -n --pcre2 '\bkey=\{\s*(?:Math\.random|crypto\.randomUUID|Date\.now|uuid\w*|nanoid|v4)\(|:key="\s*(?:Math\.random|Date\.now)\(' "${UI[@]}" "${X[@]}" "${ROOTS[@]}"
} > "$O" 2> "$E"; show; fi

if g 3c 'an element returned from .map with no key'; then {
rg -n -U --pcre2 "\.map\(\s*(?:\([^)]*\)|\w+)\s*=>\s*\(?\s*<[A-Za-z][\w.]*\b(?!${TB}\bkey=)${TB}>" -g '*.{jsx,tsx}' "${X[@]}" "${ROOTS[@]}"
} > "$O" 2> "$E"; show; fi

if g 4a 'reactive state or store destructured'; then {
rg -n --pcre2 'const\s*\{[^}]+\}\s*=\s*(?:\w*[sS]tore|use\w+Store\(\)|props|reactive\([^)]*\))\s*;?\s*$' -g '*.{vue,ts,js}' "${X[@]}" "${ROOTS[@]}"
} > "$O" 2> "$E"; show; fi

if g 4b 'props changed in place'; then {
rg -n --pcre2 '\bprops\.\w+(?:\.\w+)*\s*(?:=(?!=)|\+\+|--|\.(?:push|splice|pop|shift|unshift|sort|reverse)\()' -g '*.{vue,svelte}' "${X[@]}" "${ROOTS[@]}"
} > "$O" 2> "$E"; show; fi

if g 4c 'Angular: update() returns the same array'; then {
rg -n --pcre2 '\.update\(\s*\(?(\w+)\)?\s*=>\s*\{[^}]*\b\1\.(?:push|splice|unshift|sort|reverse)\(' -g '*.ts' "${X[@]}" "${ROOTS[@]}"
} > "$O" 2> "$E"; show; fi

if g 4d 'Angular: component opts out of OnPush'; then {
rg -n 'ChangeDetectionStrategy\.(Default|Eager)' -g '*.ts' "${X[@]}" "${ROOTS[@]}"
} > "$O" 2> "$E"; show; fi

if g 5a 'state starts undefined or null and feeds value= or checked='; then {
rg -n -U --pcre2 'const\s*\[\s*(\w+)\s*,\s*set\w+\s*\]\s*=\s*useState(?:<[^>]*>)?\(\s*(?:undefined|null)?\s*\)[\s\S]*?\K\b(?:value|checked)=\{\s*\1\s*\}' -g '*.{jsx,tsx}' "${X[@]}" "${ROOTS[@]}"
} > "$O" 2> "$E"; show; fi

if g 5b 'value={x?.y}'; then {
rg -n --pcre2 '\b(?:value|checked)=\{\s*\w+\?\.[\w.?]+\s*\}' -g '*.{jsx,tsx}' "${X[@]}" "${ROOTS[@]}"
} > "$O" 2> "$E"; show; fi

if g 5c 'a form with a key: does it change while the user types?'; then {
rg -n --pcre2 "<(?:form|[A-Z]\w*Form)\b(?=${TB}\bkey=)" -g '*.{jsx,tsx}' "${X[@]}" "${ROOTS[@]}"
} > "$O" 2> "$E"; show; fi

# The lint lane runs the project's own ESLint with the rules on; it can take minutes, so it is asked for.
GID=lint; GT='rules the searches cannot see (groups 1a-1g cover a few of them)'
P=''
for d in . "${ROOTS[@]}"; do [ -d "$d/node_modules/eslint-plugin-react-hooks" ] && P=react; done
if [ "$LINT" = 0 ]; then printf '\n== lint  NOT-RUN (pass --lint)  %s\n' "$GT"
elif [ -z "$P" ]; then printf '\n== lint  NOT-RUN (eslint-plugin-react-hooks is not installed here)  %s\n' "$GT"
elif ! command -v jq >/dev/null 2>&1; then printf '\n== lint  NOT-RUN (jq is not installed)  %s\n' "$GT"
else
  npx --no eslint -f json --rule '{"react-hooks/purity":"error","react-hooks/refs":"error","react-hooks/immutability":"error","react-hooks/set-state-in-render":"error","react-hooks/set-state-in-effect":"error","react-hooks/static-components":"error","react-hooks/globals":"error","react-hooks/use-memo":"error","react-hooks/preserve-manual-memoization":"error","react-hooks/error-boundaries":"error","react-hooks/no-deriving-state-in-effects":"error","react-hooks/unsupported-syntax":"warn","react-hooks/incompatible-library":"warn"}' "${ROOTS[@]}" > "$WORK/lint.json" 2> "$E"
  jq -r '.[] | .filePath as $f | .messages[] | select((.ruleId // "") | test("^react-hooks/|^@eslint-react/web-api/|^react/(jsx-key|no-array-index-key)$")) | "\($f):\(.line) \(.ruleId)"' "$WORK/lint.json" 2>> "$E" | sort > "$O"
  [ -s "$WORK/lint.json" ] && : > "$E"
  show
fi
