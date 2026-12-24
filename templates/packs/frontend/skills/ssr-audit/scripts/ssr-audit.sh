#!/usr/bin/env bash
# ssr-audit.sh: the searches of ssr-audit, one group per shape. Group N feeds class N of the page; CB feeds the client-boundary cost.
# Usage: ssr-audit.sh [repo-root] [--only=<group prefix>] [--max=<lines per group, default 60>]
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
WORK="$(mktemp -d "${TMPDIR:-/tmp}/ssr-audit.XXXXXX")" || exit 2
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
ROOTS=( $(rg -l --pcre2 '"(?:react|react-dom|vue|svelte|@angular/core|solid-js|preact|@builder\.io/qwik|astro)"\s*:' -g '**/package.json' -g '!**/node_modules/**' . | xargs -n1 dirname | sort -u) ); [ ${#ROOTS[@]} -eq 0 ] && ROOTS=(.)
X=(-g '!**/node_modules/**' -g '!**/{dist,build,out,coverage,.next,.nuxt,.output,.svelte-kit,.angular,.vercel,storybook-static}/**' -g '!**/*.min.*'
   -g '!**/{test,tests,__tests__,spec,e2e,__mocks__,mocks,__fixtures__,stories,playwright,cypress,scripts,tools,locales,i18n,generated,__generated__}/**'
   -g '!**/*.{test,spec,e2e,stories,story,mock}.*' -g '!ai/**' -g '!docs/**')
UI=(-g '*.{js,jsx,ts,tsx,mjs,vue,svelte,astro}')
TB='(?:[^>{]|\{(?:[^{}]|\{[^{}]*\})*\})*?'   # a lazy JSX tag body that survives `onClick={() => x}`

if g 0a 'frameworks, with versions'; then {
rg -n --no-heading '"(next|nuxt|@sveltejs/kit|@remix-run/[\w-]+|react-router|@react-router/dev|@angular/ssr|@angular/core|astro|@solidjs/start|@builder\.io/qwik-city|vike|@tanstack/react-start|server-only)"\s*:' -g '**/package.json' -g '!**/node_modules/**' "${ROOTS[@]}"
} > "$O" 2> "$E"; show; fi

if g 0b 'rendering mode and SSR entries'; then {
rg -n --no-heading --pcre2 'output\s*:\s*["\x27]export["\x27]|\bssr\s*:\s*(?:true|false)\b|\bexport\s+const\s+(?:ssr|prerender)\s*=|provideClientHydration\([^)\n]*\)|\bhydrateRoot\(|renderToPipeableStream|renderToReadableStream|createSSRApp\(' "${UI[@]}" "${X[@]}" "${ROOTS[@]}"
} > "$O" 2> "$E"; show; fi
SSR=( $( { rg -l --pcre2 '"(?:next|nuxt|@sveltejs/kit|@remix-run/[\w-]+|@react-router/dev|@angular/ssr|astro|@solidjs/start|@builder\.io/qwik-city|vike|@tanstack/react-start)"\s*:' -g '**/package.json' -g '!**/node_modules/**' "${ROOTS[@]}" | xargs -r -n1 dirname
  rg -l --pcre2 '\bhydrateRoot\(|renderToPipeableStream|renderToReadableStream|createSSRApp\(' "${UI[@]}" "${X[@]}" "${ROOTS[@]}" | while IFS= read -r f; do printf '%s\n' "${ROOTS[@]}" | awk -v f="$f" 'index(f, $0 "/")==1 {print length($0) "\t" $0}' | sort -n | tail -1 | cut -f2; done; } | sort -u ) )
[ ${#SSR[@]} -gt 0 ] || { printf '\n== gate  N/A (client-rendered: no SSR framework and no SSR entry): every class is N/A\n'; exit 0; }
ROOTS=( "${SSR[@]}" ); printf '\n== gate  server-rendered roots: %s\n' "${ROOTS[*]}"
NEXT=$(rg -l '"next"\s*:' -g '**/package.json' -g '!**/node_modules/**' "${ROOTS[@]}")

if g 1a 'a value that changes on each call, read while rendering'; then {
rg -n --pcre2 '^(?!.*\b(?:useEffect|useLayoutEffect|onMounted|onMount|afterNextRender|afterRender|\$effect|addEventListener|setTimeout|setInterval|requestAnimationFrame)\s*\()(?!\s*(?:const|let)\s+(?:on|handle)[A-Z]\w*\s*=)(?!.*\bon[A-Z]\w*=\{)(?!\s*(?://|\*|/\*)).*?(?:\b(?:Date\.now|Math\.random|performance\.now|crypto\.randomUUID)\(\)|\bnew Date\(\)(?!\s*\.(?:getTime|valueOf|toISOString)\(\)\s*[-+<>]))' "${UI[@]}" "${X[@]}" "${ROOTS[@]}"
} > "$O" 2> "$E"; show; fi

if g 1b 'markup that branches on server or browser'; then {
rg -n --pcre2 'typeof\s+(?:window|document|navigator|localStorage)\s*[!=]==?\s*["\x27]undefined["\x27]\s*(?:\?|&&|\|\|)|\b(?:isServer|isClient|process\.client|process\.server|import\.meta\.(?:client|server|env\.SSR)|browser)\s*\?\s*<|v-if="!?\s*(?:isClient|isServer|process\.client|\$?isBrowser)|\{#if\s+!?browser\b|@if\s*\(\s*!?isBrowser' "${UI[@]}" -g '*.html' "${X[@]}" "${ROOTS[@]}"
} > "$O" 2> "$E"; show; fi

if g 1c 'storage, window or matchMedia in the first state'; then {
rg -n --pcre2 '^\s{0,4}(?:const|let|var)\s+[\w{}\s,]+=\s*(?:window|document|localStorage|sessionStorage|navigator|matchMedia)\b|useState\(\s*(?:\(\)\s*=>\s*)?(?:localStorage|sessionStorage|window|navigator|document)\.|\b(?:ref|shallowRef|signal|\$state)\(\s*(?:localStorage|sessionStorage|window|navigator)\.|useSyncExternalStore\(\s*[^,()]+,\s*[^,()]+\)' "${UI[@]}" "${X[@]}" "${ROOTS[@]}"
} > "$O" 2> "$E"; show; fi

if g 1d 'invalid nesting on one line'; then {
rg -n --pcre2 '<p\b[^>]*>(?:(?!</p>).)*<(?:div|p|ul|ol|table|h[1-6]|section|form|blockquote|pre|hr)\b|<a\b[^>]*>(?:(?!</a>).)*<a\b|<button\b[^>]*>(?:(?!</button>).)*<(?:button|a|input|select|textarea)\b|<table\b[^>]*>\s*<tr\b|<form\b[^>]*>(?:(?!</form>).)*<form\b' "${UI[@]}" -g '*.html' "${X[@]}" "${ROOTS[@]}"
} > "$O" 2> "$E"; show; fi

if g 1e 'a date or number formatted with the machine default'; then {
rg -n --pcre2 '\.toLocale(?:Date|Time)?String\(\s*\)|\bnew\s+Intl\.(?:DateTimeFormat|NumberFormat|RelativeTimeFormat)\(\s*\)|\.toLocale(?:Date|Time)?String\(\s*undefined\b' "${UI[@]}" "${X[@]}" "${ROOTS[@]}"
} > "$O" 2> "$E"; show; fi

if g 1f 'hydration warnings switched off: on a leaf, or on an element with children?'; then {
rg -n --pcre2 'suppressHydrationWarning|data-allow-mismatch|ngSkipHydration' "${UI[@]}" -g '*.html' "${X[@]}" "${ROOTS[@]}"
} > "$O" 2> "$E"; show; fi

if g 1g 'React Router: clientLoader hydrates with no HydrateFallback'; then {
rg -l0 --pcre2 'clientLoader\.hydrate\s*=\s*true' "${UI[@]}" "${X[@]}" "${ROOTS[@]}" | xargs -0 -r rg --files-without-match 'HydrateFallback'
} > "$O" 2> "$E"; show; fi

if g 2a 'a browser global at module level'; then {
rg -n --pcre2 '^(?:export\s+)?(?:const|let|var)\s+[\w{}\s,:]+=\s*[^;\n]*?\b(?:window|document|localStorage|sessionStorage|navigator|location)\.\w|^(?:window|document|localStorage|sessionStorage|navigator)\.\w+' "${UI[@]}" "${X[@]}" "${ROOTS[@]}"
} > "$O" 2> "$E"; show; fi

if g 2b 'files that use a browser global and hold no guard at all'; then {
rg -l0 --pcre2 '\b(?:window|document|localStorage|sessionStorage|navigator)\.\w' "${UI[@]}" "${X[@]}" "${ROOTS[@]}" | xargs -0 -r rg --files-without-match --pcre2 'useEffect|useLayoutEffect|onMounted|onBeforeMount|\bonMount\b|\$effect|afterNextRender|afterRender|isPlatformBrowser|typeof\s+(?:window|document)|import\.meta\.client|process\.client|\bbrowser\b|ClientOnly|ssr\s*:\s*false|on[A-Z]\w*=\{|@click|\(click\)'
} > "$O" 2> "$E"; show; fi

if g 2c 'SvelteKit: a browser global in a load that runs on both sides'; then {
rg -n --pcre2 '\b(?:window|document|localStorage|sessionStorage|navigator)\.\w' -g '**/+{page,layout}.{ts,js}' "${X[@]}" "${ROOTS[@]}"
} > "$O" 2> "$E"; show; fi

if g 2d 'Angular: DOM access with no afterNextRender or platform check'; then {
rg -l0 --pcre2 'nativeElement\.(?:innerHTML|appendChild|insertBefore|removeChild|focus)|\bdocument\.(?:querySelector\w*|getElementById|createElement|body)' -g '*.ts' "${X[@]}" "${ROOTS[@]}" | xargs -0 -r rg -l0 '@angular/core' | xargs -0 -r rg --files-without-match 'afterNextRender|afterRender|isPlatformBrowser|PLATFORM_ID'
} > "$O" 2> "$E"; show; fi

if g 3a 'server code or a private env var inside a client file'; then {
rg -l0 --pcre2 '^\s*["\x27]use client["\x27]' "${UI[@]}" "${X[@]}" "${ROOTS[@]}" | xargs -0 -r rg -n -H --pcre2 'from\s+["\x27](?:server-only|(?:node:)?(?:fs|fs/promises|child_process|path|os|crypto)|@prisma/client|drizzle-orm[^"\x27]*|pg|mysql2(?:/promise)?|mongoose|redis|ioredis|[^"\x27]*/(?:server|db|database|prisma)(?:/[^"\x27]*)?)["\x27]|process\.env\.(?!NEXT_PUBLIC_|NODE_ENV\b)\w+'
} > "$O" 2> "$E"; show; fi

if g 3b 'Next: a server module that reads a private env var with no import of server-only'; then if [ -n "$NEXT" ]; then {
rg -l --pcre2 'process\.env\.(?!NEXT_PUBLIC_|NODE_ENV\b)\w+' "${UI[@]}" "${X[@]}" "${ROOTS[@]}" | rg --pcre2 '/(?:lib|server|services|actions|data)/' | tr '\n' '\0' | xargs -0 -r rg --files-without-match --pcre2 '^\s*import\s+["\x27]server-only["\x27]|^\s*["\x27]use server["\x27]'
} > "$O" 2> "$E"; show; else printf '\n== 3b  N/A (no Next.js)\n'; fi; fi

if g 3e 'the same outside lib, server, services, actions and data'; then if [ -n "$NEXT" ]; then {
rg -l --pcre2 'process\.env\.(?!NEXT_PUBLIC_|NODE_ENV\b)\w+' "${UI[@]}" "${X[@]}" "${ROOTS[@]}" | rg -v --pcre2 '/(?:lib|server|services|actions|data)/|\.config\.|/(?:middleware|proxy|instrumentation|route|page|layout|template|default)\.[jt]sx?$' | tr '\n' '\0' | xargs -0 -r rg --files-without-match --pcre2 '^\s*import\s+["\x27]server-only["\x27]|^\s*["\x27]use (?:server|client)["\x27]'
} > "$O" 2> "$E"; show; else printf '\n== 3e  N/A (no Next.js)\n'; fi; fi

if g 3c 'Next: a function or class instance passed from a Server Component'; then if [ -n "$NEXT" ]; then {
rg --files-without-match --pcre2 '^\s*["\x27]use client["\x27]' -g '**/app/**/*.{tsx,jsx}' "${X[@]}" "${ROOTS[@]}" | tr '\n' '\0' | xargs -0 -r rg -n -H -U --pcre2 "<[A-Z]\w*\b${TB}\s(?!action=|formAction=)\w+=\{\s*(?:\([^)]*\)\s*=>|\w+\s*=>|async\s|function\b|new\s+(?!Date\b)[A-Z])"
} > "$O" 2> "$E"; show; else printf '\n== 3c  N/A (no Next.js)\n'; fi; fi

if g 3d 'ssr: false outside a client file'; then {
rg -l0 --pcre2 '\bssr\s*:\s*false' -g '*.{tsx,jsx,ts,js}' "${X[@]}" "${ROOTS[@]}" | xargs -0 -r rg -l0 'next/dynamic' | xargs -0 -r rg --files-without-match --pcre2 '^\s*["\x27]use client["\x27]'
} > "$O" 2> "$E"; show; fi

if g 4a 'Next: request APIs read without await'; then if [ -n "$NEXT" ]; then {
rg -n --pcre2 '\b(?:cookies|headers|draftMode)\(\)\s*\.(?!then)|\b(?:params|searchParams)\.(?!then\b)\w+' -g '**/app/**/{page,layout,route,default,template}.{tsx,jsx,ts,js}' "${X[@]}" "${ROOTS[@]}"
} > "$O" 2> "$E"; show; else printf '\n== 4a  N/A (no Next.js)\n'; fi; fi

if g 4b 'Next: request APIs in a layout (the whole subtree becomes dynamic)'; then if [ -n "$NEXT" ]; then {
rg -n --pcre2 '\b(?:cookies|headers|connection|draftMode)\(\)' -g '**/app/**/layout.{tsx,jsx,ts,js}' "${X[@]}" "${ROOTS[@]}"
} > "$O" 2> "$E"; show; else printf '\n== 4b  N/A (no Next.js)\n'; fi; fi

if g 4c 'Nuxt: $fetch awaited in setup, or useAsyncData with no key'; then {
rg -n --pcre2 '^\s*(?:const|let)\s+[\w{}:\s,]+=\s*await\s+\$fetch\(|useAsyncData\(\s*(?:\(|async\b|function\b)' -g '*.{vue,ts,js}' "${X[@]}" "${ROOTS[@]}"
} > "$O" 2> "$E"; show; fi

if g 4d 'SvelteKit: a load that does not take the event fetch'; then {
rg -n --pcre2 'export\s+(?:async\s+function\s+load|const\s+load\s*(?::[^=]+)?=\s*async)\s*\(\s*(?!\{[^}]*\bfetch\b)|^import\s+axios\b' -g '**/+{page,layout}.{ts,js}' "${X[@]}" "${ROOTS[@]}"
} > "$O" 2> "$E"; show; fi

if g 4e 'Angular: hydration and transfer cache wiring (context)'; then {
rg -n --pcre2 'provideClientHydration|withHttpTransferCache|withNoHttpTransferCache|\bTransferState\b|withEventReplay|withIncrementalHydration' -g '*.ts' "${X[@]}" "${ROOTS[@]}"
} > "$O" 2> "$E"; show; fi
F4='^(?:export\s+)?(?:let|var)\s+\w+|^(?:export\s+)?const\s+\w+\s*(?::\s*[^=\n]+)?=\s*(?:new\s+(?:Map|Set|WeakMap|Array)\b|\[\s*\]|\{\s*\}|(?:ref|reactive|shallowRef|writable|signal|atom|observable|proxy)\(|\$state\(|create(?:Store)?\s*(?:<[^>\n]*>)?\(\s*(?:\(\s*set|set\b))|\baxios\.defaults\.headers|\bi18n(?:ext)?\.changeLanguage\(|\bdayjs\.locale\(|\bmoment\.locale\('

if g 4f 'module-level state on a server path: is it written per request?'; then {
rg -n --pcre2 "$F4" "${UI[@]}" -g '!*.{vue,svelte}' "${X[@]}" "${ROOTS[@]}"
rg -n --pcre2 "$F4" -g '*.{vue,svelte}' "${X[@]}" "${ROOTS[@]}" | while IFS= read -r h; do f=${h%%:*}; r=${h#*:}; awk -v n="${r%%:*}" '/^<script/ {m = (FILENAME ~ /\.vue$/ && $0 !~ /setup/) || $0 ~ /context="module"|[ ]module[ >]/} /^<\/script>/ {m=0} NR==n {exit !m}' "$f" && echo "$h"; done
} > "$O" 2> "$E"; show; fi

if g 4g 'tenant or user read from browser storage'; then {
rg -n --pcre2 '(?:localStorage|sessionStorage)\.getItem\(\s*["\x27`](?:tenant|org|organization|workspace|account|store|shop|merchant|company)\w*|document\.cookie' "${UI[@]}" "${X[@]}" "${ROOTS[@]}"
} > "$O" 2> "$E"; show; fi

if g CB1 'client files with no hook, handler or browser API'; then {
rg -l0 --pcre2 '^\s*["\x27]use client["\x27]' "${UI[@]}" "${X[@]}" "${ROOTS[@]}" | xargs -0 -r rg --files-without-match --pcre2 '\buse[A-Z]\w*\(|\buse\(|\bon[A-Z]\w*=\{|\b(?:window|document|navigator|localStorage|sessionStorage)\.|createContext\(|addEventListener|\bmotion\.|forwardRef'
} > "$O" 2> "$E"; show; fi

if g CB2 'a client page, layout or template'; then {
rg -l --pcre2 '^\s*["\x27]use client["\x27]' -g '**/app/**/{layout,page,template}.{tsx,jsx}' "${X[@]}" "${ROOTS[@]}"
} > "$O" 2> "$E"; show; fi
