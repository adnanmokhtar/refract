#!/usr/bin/env bash
# critical-path-scan.sh: the searches of critical-path-scan, one group per shape. Group N feeds class N of the page.
# Usage: critical-path-scan.sh [repo-root] [--only=<group prefix>] [--max=<lines per group, default 60>]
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
WORK="$(mktemp -d "${TMPDIR:-/tmp}/critical-path-scan.XXXXXX")" || exit 2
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
ROOTS=( $(rg -l --pcre2 '"(?:react|react-dom|vue|svelte|@angular/core|solid-js|preact|astro|@builder\.io/qwik)"\s*:' -g '**/package.json' -g '!**/node_modules/**' . | xargs -n1 dirname | sort -u) ); [ ${#ROOTS[@]} -eq 0 ] && ROOTS=(.)
X=(-g '!**/node_modules/**' -g '!**/{dist,build,out,coverage,.next,.nuxt,.output,.svelte-kit,.angular,storybook-static}/**' -g '!**/*.min.*'
   -g '!**/{test,tests,__tests__,spec,e2e,__mocks__,mocks,__fixtures__,stories,playwright,cypress,scripts,tools,locales,i18n,generated,__generated__,docs}/**' -g '!**/*.doc.*'
   -g '!**/*.{test,spec,e2e,stories,story,mock}.*' -g '!*.{md,mdx,snap,map,lock}' -g '!ai/**')
NC=(rg -v --pcre2 '^[^:]+:\d+:\s*(//|/\*|\*(\s|/|$)|#|<!--)')       # drops comment-only lines; every -n grep ends in it
UI=(-g '*.{js,jsx,ts,tsx,mjs,vue,svelte,astro,html}')
SHELL_G=(-g '*.html' -g '**/{_document,document,root,layout,app}.{tsx,jsx,js,ts}' -g '**/+layout.svelte' -g '**/{nuxt,astro}.config.*' -g '*.astro')
TB='(?:[^>{]|\{(?:[^{}]|\{[^{}]*\})*\})*'                            # a JSX tag body that survives `onClick={() => x}`
V='googletagmanager\.com|google-analytics\.com|connect\.facebook\.net|static\.hotjar\.com|clarity\.ms/|cdn\.segment\.com|widget\.intercom\.io|client\.crisp\.chat|embed\.tawk\.to|js\.driftt\.com|js\.hs-scripts\.com|cdn\.optimizely\.com|dev\.visualwebsiteoptimizer\.com|cdn\.cookielaw\.org|app\.usercentrics\.eu|consent\.cookiebot\.com|js\.stripe\.com|cdn\.amplitude\.com|cdn\.mxpnl\.com|browser\.sentry-cdn\.com|snap\.licdn\.com|static\.ads-twitter\.com|analytics\.tiktok\.com|plausible\.io/js|cdn\.jsdelivr\.net|unpkg\.com|cdnjs\.cloudflare\.com'

if g 0 'lanes and versions'; then {
rg -n --no-heading '"(next|nuxt|vite|@sveltejs/kit|@angular/core|astro|react-router(-dom)?|@remix-run/react|webpack|@rsbuild/core|@next/third-parties|@nuxt/scripts|@builder\.io/partytown|web-vitals|@lhci/cli|lighthouse)"\s*:' -g '**/package.json' -g '!**/node_modules/**' "${ROOTS[@]}" | "${NC[@]}"
} > "$O" 2> "$E"; show; fi

if g 1a 'a script that blocks the first paint'; then {
rg -n --no-heading --pcre2 '<script\b(?![^>]*\b(?:async|defer|type=["\x27](?:module|application/(?:ld\+)?json|importmap|speculationrules|text/template)["\x27]))[^>]*\bsrc=' "${SHELL_G[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
} > "$O" 2> "$E"; show; fi

if g 1b 'a stylesheet or @import from another origin'; then {
rg -n --no-heading --pcre2 '@import\s+(?:url\()?["\x27]?(?:https?:)?//|<link\b(?=[^>]*\brel=["\x27]?stylesheet)(?=[^>]*\bhref=["\x27]?(?:https?:)?//)(?![^>]*\bmedia=["\x27]?print)' -g '*.{css,scss,sass,less,html,tsx,jsx,ts,js,mjs,vue,svelte,astro}' "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
} > "$O" 2> "$E"; show; fi

if g 1c 'an @import chain in CSS served as it is'; then {
rg -n --no-heading '@import\b' -g '**/{public,static}/**/*.css' -g '!**/node_modules/**' "${ROOTS[@]}" | "${NC[@]}"
} > "$O" 2> "$E"; show; fi

if g 1d 'a script forced ahead of the page'; then {
rg -n --no-heading --pcre2 'strategy=["\x27{]*beforeInteractive|\bsrc\s*:\s*["\x27](?:https?:)?//' -g '**/{nuxt,astro,next}.config.*' "${UI[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
} > "$O" 2> "$E"; show; fi

if g 2a 'third-party hosts'; then {
rg -n --no-heading -i --pcre2 "$V" "${UI[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
} > "$O" 2> "$E"; show; fi

if g 2b 'anti-flicker, consent stub, next/script with no strategy'; then {
rg -n --no-heading --pcre2 "\\basync-hide\\b|otSDKStub|<Script\\b(?!${TB}\\bstrategy=)${TB}\\bsrc=[\"\\x27{]*(?:https?:)?//" "${UI[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
} > "$O" 2> "$E"; show; fi

if g 2c 'a script added from code'; then {
rg -n --no-heading --pcre2 'createElement\(\s*["\x27]script["\x27]\s*\)' "${UI[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
} > "$O" 2> "$E"; show; fi

if g 2d 'Nuxt useScript with no trigger'; then {
rg -l0 'useScript\(' -g '*.{vue,ts,js}' "${X[@]}" "${ROOTS[@]}" | xargs -0 -r rg --files-without-match '\btrigger\s*:'
} > "$O" 2> "$E"; show; fi

if g 3a 'a banner in the page flow'; then {
rg -n -U --no-heading --pcre2 "(?<![\\w.\$])<(?:CookieBanner|Consent\\w*|Announcement\\w*|PromoBar|TopBanner|\\w*Banner|Cookie\\w*Notice|\\w*NotificationBar|\\w*WarningBar|Alert[A-Z]?\\w*Bar|Marquee)\\b(?!${TB}\\b(?:fixed|absolute))" "${UI[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
} > "$O" 2> "$E"; show; fi

if g 3b 'an iframe, embed or video with no size'; then {
rg -n -U --no-heading --pcre2 "(?<![\\w.\$])<(?:iframe|embed|video)\\b(?!${TB}\\b(?:width|height|aspect|className=[\"\\x27][^\"\\x27]*\\b(?:aspect-|h-|size-)|class=[\"\\x27][^\"\\x27]*\\b(?:aspect-|h-|size-)))" "${UI[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
} > "$O" 2> "$E"; show; fi

if g 3c 'an ad slot with no height'; then {
rg -n --no-heading --pcre2 '<ins\b(?=[^>]*adsbygoogle)(?![^>]*(?:min-height|height))|googletag\.defineSlot' "${UI[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
} > "$O" 2> "$E"; show; fi

if g 3d 'a null fallback or a client-only swap with no placeholder'; then {
rg -n --no-heading --pcre2 'fallback=\{\s*null\s*\}|\bssr\s*:\s*false\b(?![^}\n]*\bloading\s*:)|<ClientOnly>(?![\s\S]{0,80}#fallback)|@defer\b(?![^{\n]*\{[\s\S]{0,200}@placeholder)' "${UI[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
} > "$O" 2> "$E"; show; fi
