#!/usr/bin/env bash
# routing-scan.sh: the searches of routing-scan, one group per shape. Group N feeds class N of the page.
# Usage: routing-scan.sh [repo-root] [--only=<group prefix>] [--max=<lines per group, default 60>]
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
WORK="$(mktemp -d "${TMPDIR:-/tmp}/routing-scan.XXXXXX")" || exit 2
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
ROOTS=( $(rg -l --pcre2 '"(?:react|vue|svelte|@angular/core|solid-js|preact|next|nuxt)"\s*:' -g '**/package.json' -g '!**/node_modules/**' . | xargs -n1 dirname | sort -u) ); [ ${#ROOTS[@]} -eq 0 ] && ROOTS=(.)
X=(-g '!**/node_modules/**' -g '!**/{dist,build,out,.next,.nuxt,.output,.svelte-kit,.angular,coverage,storybook-static}/**'
   -g '!**/{test,tests,__tests__,__mocks__,mocks,e2e,fixtures,__fixtures__,playwright,cypress,msw,scripts}/**' -g '!**/*.{test,spec,stories,story,e2e,mock,mocks}.*'
   -g '!**/*.{test-data,fixture,fixtures}.*' -g '!**/{locales,locale,i18n,translations,docs,generated,__generated__}/**' -g '!**/*.min.*')
J=(-g '*.{js,jsx,ts,tsx,mjs,vue,svelte}'); M=(-g '*.{jsx,tsx,vue,svelte,html}')
NC=(rg -v --pcre2 '^[^:]+:\d+:\s*(?://|/\*|\*(?:\s|/|$)|\{/\*|<!--)')   # drops comment-only lines
TB='(?:[^>{]|\{(?:[^{}]|\{[^{}]*\})*\})*'
NAV='(?:navigate(?!\(\s*-1\s*\))|router\.(?:push|replace|navigate|navigateByUrl)|\$router\.(?:push|replace)|this\.router\.(?:navigate|navigateByUrl)|goto|history\.push|navigateTo)\('
NET='(?:\bfetch|\$fetch|\baxios(?:\.\w+)?|\bky(?:\.\w+)?|\b(?:api|http|client|apiClient|request)\.(?:get|post|put|patch|delete|request|query))\s*[<(]'
S2='const\s*\[\s*(?:filters?|sort\w*|order(?:By|Dir\w*)|page|pageIndex|pageNumber|pageSize|perPage|query|q|search\w*|keyword|activeTab|tab|selectedTab|view(?:Mode)?|dateRange|statusFilter)\s*,\s*set\w+\s*\]\s*=\s*useState\b|\bconst\s+(?:filters?|sort\w*|page|pageSize|search\w*|activeTab|tab|dateRange)\s*=\s*ref\(|\blet\s+(?:filters?|sort\w*|page|pageSize|search\w*|activeTab|tab)\s*=\s*\$state\('

if g 0a 'routers and param parsers, with versions'; then {
rg -n --no-heading --pcre2 '"(?:next|nuxt|vue-router|@sveltejs/kit|@angular/router|react-router(?:-dom)?|@remix-run/react|@tanstack/react-router|wouter|nuqs|zod|valibot)"\s*:' -g '**/package.json' -g '!**/node_modules/**' "${ROOTS[@]}"
} > "$O" 2> "$E"; show; fi

if g 0b 'route tables, guards and middleware files'; then {
rg -l --pcre2 'createBrowserRouter|createHashRouter|createMemoryRouter|<Routes\b|createRouter\(|createFileRoute\(|provideRouter\(|RouterModule\.for(?:Root|Child)\(|\bRoutes\s*=\s*\[|defineNuxtRouteMiddleware|router\.beforeEach' "${J[@]}" "${X[@]}" "${ROOTS[@]}"
for r in "${ROOTS[@]}"; do find "$r" \( -name node_modules -o -name .next -o -name dist \) -prune -o -type f \( -name 'middleware.[jt]s' -o -name 'proxy.[jt]s' -o -name 'hooks.server.[jt]s' -o -name 'routes.[jt]s' \) -print; done
} > "$O" 2> "$E"; show; fi

if g 1a 'an element that is not a link navigates on click'; then {
rg -n -U --pcre2 '<(?:div|span|tr|td|li|section|article|img|p|Card|Box|Stack|Row|TableRow)\b(?='"$TB"'\s(?:onClick|@click|v-on:click|\(click\)|onclick|on:click)\s*=\s*["{]\s*(?:\(\s*\w*\s*\)\s*=>\s*\{?\s*)?'"$NAV"')'"$TB"'>' "${M[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
} > "$O" 2> "$E"; show; fi

if g 1b 'a button whose only job is to navigate (low)'; then {
rg -n -U --pcre2 '<(?:button|Button)\b(?='"$TB"'\s(?:onClick|@click|\(click\)|onclick)\s*=\s*["{]\s*(?:\(\s*\)\s*=>\s*)?'"$NAV"'[^;{}]*\)\s*["}])'"$TB"'>' "${M[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
} > "$O" 2> "$E"; show; fi

if g 1c 'a row or card prop that navigates'; then {
rg -n --pcre2 '\bon(?:Row|Card|Item|Select)Click\s*=\s*\{\s*(?:\(\s*\w*\s*\)|\w+)\s*=>\s*\{?\s*'"$NAV" "${M[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
} > "$O" 2> "$E"; show; fi

if g 1d 'the same through a named handler: open the component that receives it'; then {
W="$WORK"
rg -o -U --no-filename --pcre2 '(?:(?:const|let)\s+(\w+)\s*=\s*(?:useCallback\(\s*)?(?:async\s*)?(?:\([^()\n]*\)|\w+)\s*(?::[^=\n]{1,60})?=>|function\s+(\w+)\s*\([^()\n]*\)[^{\n]*\{)[^\n]*\n?(?:[^\n]*\n){0,2}?[^\n]*?'"$NAV" -r '$1$2' "${J[@]}" "${X[@]}" "${ROOTS[@]}" | rg -v -i '^(?:handle)?(?:log|sign)_?out$' | sort -u > "$W/navfn"
rg -n -o --pcre2 '\bon[A-Z]\w*\s*=\s*\{\s*(?:(?:async\s*)?\(\s*[\w,\s]*\)\s*=>\s*\{?\s*)?(?:[\w.]+\.)?(\w+)\s*[(}]|\b\w+=\{\s*(?:[\w.]+\.)?(\w+)\s*\}' -r '$1$2' "${M[@]}" "${X[@]}" "${ROOTS[@]}" | awk -F: 'NR==FNR{n[$1]=1;next} ($NF in n)' "$W/navfn" -
} > "$O" 2> "$E"; show; fi

if g 2a 'filter, sort, page, tab or search kept in component state, in a file that never writes the URL'; then {
rg -l --pcre2 "$S2" -g '**/{pages,routes,app,views,screens,features}/**' "${X[@]}" "${ROOTS[@]}" | xargs -r rg --files-without-match --pcre2 'setSearchParams|useQueryStates?\b|router\.(?:replace|push)\(\s*\{[^}]*query|navigate\(\s*\{[^}]*search|[?&]page=|goto\(\s*[`"\x27]\?|queryParamsHandling|\$page\.url\.searchParams\.set' | rg -v --pcre2 '(?:Dialog|Popover|Combobox|Picker|Sheet|Drawer|Modal|Select|Menu)\w*\.(?:tsx|vue|svelte)$' | xargs -r rg -H -n --pcre2 "$S2"
} > "$O" 2> "$E"; show; fi

if g 3a 'a param cast or coerced with no check'; then {
rg -n --pcre2 '\b(?:Number|parseInt|parseFloat|BigInt)\(\s*(?:params|searchParams|query|route\.(?:params|query)|\$route\.(?:params|query)|page\.(?:params|url\.searchParams)|this\.route\.snapshot\.(?:params|queryParams|paramMap))\b|\bsearchParams\.get\(\s*["\x27]\w+["\x27]\s*\)\s*(?:as\s+[A-Z]|!(?!=))|\buseParams(?:<[^>]*>)?\(\)\s*as\b|\b(?:route|\$route)\.(?:params|query)\.\w+\s+as\s+(?!const)\w' "${J[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
} > "$O" 2> "$E"; show; fi

if g 3b 'every place that reads a route param: what does it do with a bad one?'; then {
rg -n --pcre2 'const\s*\{[^}]+\}\s*=\s*(?:use(?:Params|Route)(?:<[^>]*>)?\(\)|await\s+(?:props\.)?params\b|props\.params\b|route\.params|\$page\.params|page\.params)' "${J[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
rg -n --pcre2 'const\s*\{[^}]+\}\s*=\s*params\b' -g '**/{page,layout,route,default,template}.{js,jsx,ts,tsx}' -g '**/+{page,layout}{,.server}.{js,ts}' -g '**/{routes,pages}/**/*.{js,jsx,ts,tsx,vue}' "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
} > "$O" 2> "$E"; show; fi

if g 4a 'catch-all routes, error elements and 404 files that exist'; then {
rg -n --pcre2 'path\s*:\s*["\x27](?:\*|\*\*)["\x27]|path=["\x27]\*["\x27]|pathMatch\(\.\*\)\*|:catchAll\(\.\*\)|errorElement\s*[:=]|ErrorBoundary\b' "${J[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
for r in "${ROOTS[@]}"; do find "$r" \( -name node_modules -o -name .next -o -name dist -o -name .nuxt -o -name .svelte-kit \) -prune -o -type f \( -name 'not-found.[jt]s*' -o -name '+error.svelte' -o -name 'error.vue' -o -name '404.*' -o -path '*\[...*' -o -path '*\[\[...*' \) -print; done
} > "$O" 2> "$E"; show; fi

if g 4b 'catch-all pages that never answer 404'; then {
for r in "${ROOTS[@]}"; do find "$r" \( -name node_modules -o -name .next -o -name dist \) -prune -o -type f \( -path '*/\[...*/page.[jt]s*' -o -path '*/\[\[...*/page.[jt]s*' -o -path '*/\[...*\].vue' -o -path '*/\[...*/+page.*' \) -print; done | tr '\n' '\0' | xargs -0 -r rg --files-without-match --pcre2 'notFound\(|createError\(|error\(\s*404|statusCode\s*:\s*404|status\s*:\s*404'
} > "$O" 2> "$E"; show; fi

if g 4d 'route tables with no catch-all and no error element'; then {
rg -l --pcre2 'createBrowserRouter|createHashRouter|<Routes\b|createRouter\(\s*\{|provideRouter\(|RouterModule\.forRoot\(|\bRoutes\s*=\s*\[' "${J[@]}" "${X[@]}" "${ROOTS[@]}" | xargs -r rg --files-without-match --pcre2 'path\s*:\s*["\x27](?:\*|\*\*)["\x27]|path=["\x27]\*["\x27]|pathMatch\(\.\*\)\*|:catchAll\(|errorElement|ErrorBoundary'
} > "$O" 2> "$E"; show; fi

if g 4c 'Next: dynamic pages with no notFound(), and the nearest not-found file'; then {
for r in "${ROOTS[@]}"; do for A in $(find "$r" \( -name node_modules -o -name .next \) -prune -o -type d -name app -print); do find "$A" -type f -name 'page.[jt]s*' -path '*\[*' | while read -r p; do case "$(printf '%s' "${p#"$A"/}" | sed -E 's#^\[(locale|lang|lng|language)\]/##')" in *\[*) ;; *) continue ;; esac; grep -Eq 'notFound\(' "$p" && continue; d=$(dirname "$p"); nf=""; while :; do [ -n "$(find "$d" -maxdepth 1 -name 'not-found.[jt]s*' | head -1)" ] && { nf="$d"; break; }; [ "$d" = "$A" ] && break; d=$(dirname "$d"); done; echo "NO-notFound() $p (nearest not-found: ${nf:-none, Next default})"; done; done; done
} > "$O" 2> "$E"; show; fi

if g 5a 'redirects and their targets'; then {
rg -n --pcre2 '(?:redirect|navigate|router\.(?:push|replace)|navigateTo|goto|createUrlTree|parseUrl|next)\(\s*\[?\s*["\x27`]/(?:login|signin|sign-in|auth|dashboard|home|onboarding|welcome|select-\w+|setup)\b|<Navigate\b[^>]*\bto=\{?\s*["\x27`]/|return\s+["\x27`]/(?:login|signin|auth)\b|\{\s*name\s*:\s*["\x27](?:login|signin|auth)["\x27]' "${J[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
} > "$O" 2> "$E"; show; fi

if g 5b 'guards that send to sign-in and never look at the current path'; then {
{ rg -l --pcre2 'NextResponse\.redirect|router\.beforeEach|defineNuxtRouteMiddleware|CanActivateFn|\bcanActivate\s*\(|export\s+(?:const|async\s+function)\s+handle\b' "${J[@]}" "${X[@]}" "${ROOTS[@]}"; for r in "${ROOTS[@]}"; do find "$r" \( -name node_modules -o -name .next -o -name dist \) -prune -o -type f \( -name 'middleware.[jt]s' -o -name 'proxy.[jt]s' -o -name 'hooks.server.[jt]s' -o -name '*.guard.ts' -o -path '*/middleware/*.[jt]s' \) -print; done; } | sort -u | tr '\n' '\0' | xargs -0 -r rg -l --pcre2 '["\x27`]/(?:login|signin|sign-in|auth)\b|name\s*:\s*["\x27](?:login|signin)' | xargs -r rg --files-without-match --pcre2 'matcher|pathname|to\.(?:name|path|fullPath|meta|matched)|state\.url|isPublic|publicPaths|PUBLIC_|startsWith\(\s*["\x27`]/(?:login|auth)'
} > "$O" 2> "$E"; show; fi

if g 6a 'a redirect decided in an effect'; then {
rg -n -U --pcre2 '(?:useEffect|onMounted|onMount|\$effect|ngOnInit)\s*\(\s*(?:async\s*)?(?:\(\)\s*=>|function\s*\(\))?\s*\{?\s*if\s*\(\s*!\s*(?:\w+\.)*(?:user|session|isAuthenticated|isLoggedIn|loggedIn|token|auth\w*|currentUser)\b[^)]*\)\s*\{?\s*(?:return\s+)?(?:router\.(?:push|replace|navigate)|navigate|redirect|goto|navigateTo|this\.router\.navigate)\(' "${J[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
} > "$O" 2> "$E"; show; fi

if g 6b 'a guard that returns <Navigate>: what shows while the session is unknown?'; then {
rg -n --pcre2 'if\s*\(\s*!\s*(?:\w+\.)*(?:user|session|isAuthenticated|isLoggedIn|token|auth\w*|currentUser|principal)\b[^)]*\)\s*(?:\{\s*)?return\s+<Navigate\b' "${J[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
} > "$O" 2> "$E"; show; fi

if g 7a 'Next: components with useSearchParams, and how many of their renderers wrap them in Suspense'; then {
rg -l --pcre2 "from\s+['\"]next/navigation['\"]" "${J[@]}" "${X[@]}" "${ROOTS[@]}" | xargs -r rg -l '\buseSearchParams\(' | while read -r f; do n=$(rg -o --no-filename --pcre2 'export\s+(?:default\s+)?function\s+([A-Z]\w+)' -r '$1' "$f" | head -1); [ -z "$n" ] && { echo "$f (no named export: read)"; continue; }; imp=$(rg -l --pcre2 "<$n\b" "${J[@]}" "${X[@]}" "${ROOTS[@]}" | grep -vxF "$f")
  s=$(printf '%s\n' "$imp" | while IFS= read -r i; do [ -n "$i" ] && awk -v n="$n" '{s=$0; while (match(s, "</?Suspense([^A-Za-z0-9_]|$)|<" n "([^A-Za-z0-9_]|$)")) {t=substr(s,RSTART,RLENGTH); s=substr(s,RSTART+RLENGTH); if (t ~ /^<\/Suspense/) d--; else if (t ~ /^<Suspense/) d++; else if (d<1) bad=1}} END{exit bad}' "$i" && echo "$i"; done | wc -l | tr -d ' '); echo "$f <$n> rendered by $(printf '%s' "$imp" | grep -c .) file(s), $s with every <$n> inside <Suspense>"; done
} > "$O" 2> "$E"; show; fi

if g 8a 'files keyed on a route param that fetch in an effect with no cancellation'; then {
rg -l --pcre2 '\buseParams\(|\buseRoute\(\)|\broute\.params\b|\$route\.params|\bpage\.params\b|\bparamMap\b|\buseSearchParams\(' "${J[@]}" "${X[@]}" "${ROOTS[@]}" | xargs -r rg -l --pcre2 '\buseEffect\(|\bwatch(?:Effect)?\(|\$effect\(|ngOnInit|\.subscribe\(' | xargs -r rg -l --pcre2 "$NET" | xargs -r rg --files-without-match --pcre2 'AbortController|\bsignal\b|\bignore\b|cancel(?:l)?ed|\bactive\s*=\s*false|onCleanup|onWatcherCleanup|switchMap|takeUntil|useQuery|useSWR|createQuery|loader'
} > "$O" 2> "$E"; show; fi

if g 8b 'Angular: params flattened without switchMap, or a nested subscribe'; then {
rg -n -U --pcre2 '(?:paramMap|params|queryParamMap|queryParams)\s*\.\s*pipe\([^;]{0,300}?\b(?:mergeMap|concatMap|flatMap)\(|(?:paramMap|params)\.subscribe\([^;]{0,200}?\.subscribe\(' -g '*.ts' "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
} > "$O" 2> "$E"; show; fi
