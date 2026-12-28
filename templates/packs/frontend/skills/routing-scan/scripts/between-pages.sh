#!/usr/bin/env bash
# between-pages.sh: what makes the move between two pages slow, one group per shape. Group N feeds class N of references/between-pages.md.
# Usage: between-pages.sh [repo-root] [--only=<group prefix>] [--max=<lines per group, default 60>]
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
WORK="$(mktemp -d "${TMPDIR:-/tmp}/between-pages.XXXXXX")" || exit 2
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
ROOTS=( $(rg -l --pcre2 '"(?:react|react-dom|vue|svelte|@angular/core|solid-js|preact|astro|next|nuxt)"\s*:' -g '**/package.json' -g '!**/node_modules/**' . | xargs -n1 dirname | sort -u) ); [ ${#ROOTS[@]} -eq 0 ] && ROOTS=(.)
X=(-g '!**/node_modules/**' -g '!**/{dist,build,out,coverage,.next,.nuxt,.output,.svelte-kit,.angular,storybook-static}/**' -g '!**/*.min.*'
   -g '!**/{test,tests,__tests__,spec,e2e,__mocks__,mocks,__fixtures__,stories,playwright,cypress,locales,i18n,generated,__generated__,docs}/**'
   -g '!**/*.{test,spec,e2e,stories,story,mock}.*' -g '!*.{md,mdx,snap,map,lock}' -g '!ai/**')
NC=(rg -v --pcre2 '^[^:]+:\d+:\s*(//|/\*|\*(\s|/|$)|#|<!--|\{/\*)')
UI=(-g '*.{js,jsx,ts,tsx,mjs,vue,svelte,astro,html}')
CMP=(-g '*.{jsx,tsx,vue,svelte,astro}' -g '*.component.html')
CODE=(-g '*.{js,jsx,ts,tsx,mjs,vue,svelte,astro}')

if g 0 'the router and what it prefetches'; then {
rg -n --no-heading '"(next|nuxt|@sveltejs/kit|react-router|react-router-dom|@tanstack/react-router|vue-router|@angular/router|astro|quicklink|ngx-quicklink)"\s*:' -g '**/package.json' -g '!**/node_modules/**' "${ROOTS[@]}"
} > "$O" 2> "$E"; show; fi

if g 1a 'a plain <a> to a page of the app'; then {
rg -n --no-heading --pcre2 '<a\b[^>]*\bhref=["\x27{`]*/(?![/\\])' "${CMP[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
} > "$O" 2> "$E"; show; fi

if g 1b 'prefetch switched off'; then {
rg -n --no-heading --pcre2 '\bprefetch=\{?\s*false\b|:prefetch=["\x27]false|data-sveltekit-preload-(?:data|code)=["\x27]off|\bpreload=\{?\s*false\b' "${CMP[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
} > "$O" 2> "$E"; show; fi

if g 2 'speculation rules in use'; then {
rg -n --no-heading --pcre2 'type=["\x27]speculationrules|Speculation-Rules\s*:' "${UI[@]}" -g '**/{nuxt,next,astro}.config.*' -g '**/_headers' "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
} > "$O" 2> "$E"; show; fi

if g 3a 'unload and beforeunload listeners'; then {
rg -n --no-heading --pcre2 'addEventListener\(\s*["\x27](?:unload|beforeunload)["\x27]|\bon(?:before)?unload\s*=|useEventListener\([^,]*,\s*["\x27](?:before)?unload' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
} > "$O" 2> "$E"; show; fi

if g 3b 'files that hold a connection and never listen for pagehide'; then {
rg -l --pcre2 '\bnew\s+(?:WebSocket|BroadcastChannel|EventSource|Manager)\s*\(|\bio\s*\(|from\s+["\x27]socket\.io-client["\x27]|\bindexedDB\.open\s*\(|\bopenDB\s*\(' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | xargs -r rg --files-without-match 'pagehide'
} > "$O" 2> "$E"; show; fi

if g 4a 'Next: pages with no loading file beside them'; then {
rg --files -g '**/app/**/page.{tsx,jsx,ts,js}' "${X[@]}" "${ROOTS[@]}" | while read -r f; do ls "$(dirname "$f")"/loading.* >/dev/null 2>&1 || echo "$f"; done
} > "$O" 2> "$E"; show; fi

if g 4b 'how many places show a pending state'; then {
rg -n --no-heading --pcre2 '\buseNavigation\(\)|\buseRouterState\(|\bnavigating\b|<Suspense\b|\bisNavigating\b|\buseLoadingIndicator\(|<NuxtLoadingIndicator\b' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | wc -l
} > "$O" 2> "$E"; show; fi

if g 4c 'the old SvelteKit $app/stores import'; then {
rg -n --no-heading --pcre2 'from\s+["\x27]\$app/stores["\x27]' -g '*.{svelte,ts,js}' "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
} > "$O" 2> "$E"; show; fi

if g 5 'a full reload from code'; then {
rg -n --no-heading --pcre2 '\b(?:window\.|document\.)?location\.(?:href|pathname)\s*=(?!=)|\blocation\.(?:assign|replace)\s*\(|\bwindow\.location\s*=(?!=)' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
} > "$O" 2> "$E"; show; fi

if g 6 'manual scroll restoration'; then {
rg -n --no-heading --pcre2 'scrollRestoration\s*=\s*["\x27]manual' "${CODE[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
} > "$O" 2> "$E"; show; fi

if g 7a 'view transitions'; then {
rg -n --no-heading --pcre2 'startViewTransition\s*\(|view-transition-name|@view-transition|viewTransition\s*:|withViewTransitions\(|<ViewTransitions\b' "${CODE[@]}" -g '*.{css,scss}' "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
} > "$O" 2> "$E"; show; fi

if g 7b 'reduced-motion rules, per file'; then {
rg -c --pcre2 'prefers-reduced-motion' -g '*.{css,scss,sass,less,vue,svelte,tsx,jsx,ts}' "${X[@]}" "${ROOTS[@]}"
} > "$O" 2> "$E"; show; fi

if g 8 'live regions, focus moves and announcers'; then {
rg -n --no-heading --pcre2 'aria-live=|role=["\x27]status["\x27]|<NuxtRouteAnnouncer\b|\.focus\(\s*(?:\{[^)]*\})?\s*\)' "${CODE[@]}" -g '*.component.html' "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
} > "$O" 2> "$E"; show; fi
