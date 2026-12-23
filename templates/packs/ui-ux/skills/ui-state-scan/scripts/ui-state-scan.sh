#!/usr/bin/env bash
# ui-state-scan.sh: the search lanes of ui-state-scan. Read the hits, not this file.
#
# Usage:  ui-state-scan.sh [root]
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

ROOTS=( $(rg -l --pcre2 '"(?:react|react-dom|react-native|expo|vue|svelte|@angular/core|solid-js|preact|astro)"\s*:' -g '**/package.json' -g '!**/node_modules/**' . | xargs -n1 dirname | sort -u) )
[ ${#ROOTS[@]} -gt 1 ] && ROOTS=( $(printf '%s\n' "${ROOTS[@]}" | grep -vx '\.') ); [ ${#ROOTS[@]} -eq 0 ] && ROOTS=(.)
X=(-g '!**/node_modules/**' -g '!**/{dist,build,out,.next,.nuxt,.svelte-kit,.output,coverage,storybook-static,.dart_tool,Pods,DerivedData}/**' -g '!**/*.{min.js,md,mdx,lock,map,snap,json,svg}')
# Never a surface: tests, stories, mocks, fixtures, e2e probes, scripts/tools, catalogs, generated clients, docs, ai/.
T=(-g '!**/{test,tests,__tests__,spec,e2e,__mocks__,mocks,fixtures,__fixtures__,stories,playwright,cypress,locales,i18n,generated,__generated__,scripts,tools,bin}/**'
   -g '!**/*.{spec,test,stories,story,e2e,mock,test-data,fixture,fixtures}.*' -g '!**/*_test.dart' -g '!ai/**' -g '!docs/**')
C=(-g '*.{tsx,jsx,vue,svelte,astro}' -g '*.component.html')
W="$(mktemp -d "${TMPDIR:-/tmp}/ui-state.XXXXXX")" || { echo "NOT-RUN: every lane (no writable temp folder)"; exit 2; }; trap 'rm -rf "$W"' EXIT
# rg exit 2 is a failed grep: halt loudly, never print the empty list that would make greps 1, 3a, 4a and 15 silent.
rgok() { [ "$1" -le 1 ] || { echo "BLOCKED: grep $2 failed (rg exit $1); every grep that reads the consumer list is void" >&2; exit 2; }; }
D='\b(?:useQuery|useSuspenseQuery|useInfiniteQuery|useSuspenseInfiniteQuery|useQueries|useSWR|useSWRInfinite|createQuery|createInfiniteQuery|injectQuery|useFetch|useAsyncData|useLazyFetch|useLazyAsyncData|httpResource|rxResource|use[A-Z]\w*Query)\s*[<(]'
TB='(?:[^>{]|\{(?:[^{}]|\{[^{}]*\})*\})*'   # a JSX-aware tag body: `[^>]*` stops at the `>` of an arrow handler

# 0a files that read data (a library primitive, or an effect that fetches); 0b the hooks built on them, followed two
#    hops (api hook → model hook); 0c consumers = component files calling either, printed with the hooks they call.
#    The hook names live in a file, and every `useX(` call is listed once and joined against it: an `\b(?:a|b|…)`
#    alternation of 1,718 names is past PCRE2's compiled-pattern limit, and its unchecked exit 2 once cut 454 consumers
#    to 2. A word match (`rg -w -F -f`) is no substitute: it adds every `ReturnType<typeof useX>` presenter (680, not 454).
{ rg -l --pcre2 "$D" "${X[@]}" "${T[@]}" "${ROOTS[@]}"
  rg -l --pcre2 '\b(?:useEffect|onMounted|onMount|ngOnInit|useFocusEffect)\b' "${X[@]}" "${T[@]}" "${ROOTS[@]}" | tr '\n' '\0' | xargs -0 -r rg -l --pcre2 '\bfetch\(|\baxios\b|\bky\b|\$fetch\(|\b(?:api|apiClient|client|http)\.(?:get|post|put|patch|delete|request)\b|\bget<'
} | sort -u > "$W/def"; cp "$W/def" "$W/hookfiles"; : > "$W/names"
for hop in 1 2; do
  { cat "$W/names"; tr '\n' '\0' < "$W/hookfiles" | xargs -0 -r rg -o --no-filename -r '$1' --pcre2 'export\s+(?:async\s+)?(?:function|const)\s+(use[A-Z]\w*)'; } | sort -u > "$W/n"; mv "$W/n" "$W/names"
  rg -o -H -N --no-heading -r '$1' '\b(use[A-Z]\w*)\s*\(' -g '*.{ts,js,mjs}' "${X[@]}" "${T[@]}" "${ROOTS[@]}" > "$W/calls"; rgok $? "0b hop $hop"
  awk -F: 'FILENAME == ARGV[1] { n[$1]; next } ($NF in n) { print $1 }' "$W/names" "$W/calls" >> "$W/hookfiles"; sort -u -o "$W/hookfiles" "$W/hookfiles"
done
rg -l --pcre2 "$D" "${C[@]}" "${X[@]}" "${T[@]}" "${ROOTS[@]}" > "$W/c"; rgok $? 0c
rg -o -H -N --no-heading -r '$1' '\b(use[A-Z]\w*)\s*\(' "${C[@]}" "${X[@]}" "${T[@]}" "${ROOTS[@]}" > "$W/calls"; rgok $? 0c
{ awk -F: 'FILENAME == ARGV[1] { n[$1]; next } ($NF in n) { print $1 }' "$W/names" "$W/calls"; grep -E '\.(tsx|jsx|vue|svelte|astro)$|\.component\.html$' "$W/def"; } >> "$W/c"; sort -u "$W/c" > "$W/cons"
hooks() { while IFS= read -r f; do printf '%s\t%s\n' "$f" "$( { rg -o --no-filename --pcre2 "$D" "$f"; rg -o --no-filename --pcre2 '\buse[A-Z]\w*(?=\s*\()' "$f" | grep -Fxf "$W/names"; } | sort -u | paste -sd, -)"; done; }
echo "0a $(wc -l < "$W/def") data files · 0c $(wc -l < "$W/cons") consumers"
say '§0d shared state wrappers, global handlers, retry policy'
# 0d shared state wrappers, global handlers, retry policy (decide §1–§4, §6, §12 before any read).
rg -n --no-heading --pcre2 'export\s+(?:default\s+)?(?:function|const|class)\s+\w*(?:QueryState|QueryBoundary|AsyncBoundary|DataState|StateBlock|ErrorState|EmptyState|ErrorBoundary)\b|new\s+(?:QueryCache|MutationCache|QueryClient)\(|\bthrowOnError\b|\buseErrorBoundary\b|\bnetworkMode\b' "${X[@]}" "${T[@]}" "${ROOTS[@]}"
say '§0e proof tools already here'
# 0e proof infrastructure already in the repo: MSW, network interception, offline emulation, per-state stories.
rg -l --pcre2 'from\s+["\x27]msw(?:/\w+)?["\x27]|\bpage\.route\(|\bcontext\.setOffline\(|msw-storybook-addon|\bsetupServer\(' -g '!**/node_modules/**' .

# 1-4. Consumers with no loading token (1), lists with no empty branch (2), no error token (3a), failure turned into
#      an empty value (3b a one-line `.catch` callback; 3c a catch block, either form, whose first statement empties a
#      setter, a store field `this.x` or a Vue ref `x.value`), 3d a query result whose `.data` is folded to `[]`/0/null
#      while the file never reads its wait or failure field (the presenter split at hook level), an error branch with
#      no way out (4a), routers with no error element (4b), Next pages with no error.tsx in any ancestor segment (4c).
say '§1 reads data, no loading token'
tr '\n' '\0' < "$W/cons" | xargs -0 -r rg --files-without-match --pcre2 '\b(?:isPending|isLoading|isFetching|isInitialLoading|pending|loading|status\s*===?\s*["\x27](?:pending|loading)|aria-busy|Skeleton\w*|Spinner|<Suspense|\{#await|@defer|\.isLoading\(\))\b' | hooks
say '§2 list with no empty branch'
tr '\n' '\0' < "$W/cons" | xargs -0 -r rg -l --pcre2 '\.map\(|v-for=|\{#each\b|@for\s*\(|\*ngFor=' | tr '\n' '\0' | xargs -0 -r rg --files-without-match --pcre2 '\.length\b|\bisEmpty\b|@empty\b|\{:else\}|v-else\b|\bEmpty\w*|\bNoResults\w*|\bempty\w*\s*[=:]|\bempty\b'
say '§3a reads data, no error token'
tr '\n' '\0' < "$W/cons" | xargs -0 -r rg --files-without-match --pcre2 '\b(?:isError|isRefetchError|isLoadingError|error|errors|status\s*===?\s*["\x27]error|ErrorState|ErrorBoundary|hasError|\.error\(\)|onError|throwOnError)\b' | hooks
say '§3b a failure turned into an empty value in one line'
rg -n --pcre2 '\.catch\(\s*\(\s*\w*\s*\)\s*=>\s*(?:\[\]|null|\(\s*\{\s*\}\s*\)|set\w+\(\s*(?:\[\]|null)\s*\))\s*\)' "${X[@]}" "${T[@]}" "${ROOTS[@]}"
say '§3c a catch block that empties a value'
rg -n -U --pcre2 '(?:(?<![\w.])catch\s*(?:\([^)\n]*\))?|\.catch\(\s*(?:\(\s*\w*\s*\)|\w+)\s*=>)\s*\{(?:\s*(?://[^\n]*|if\s*\([^)]*\)))*\s*(?:set\w+\(\s*(?:\[\]|null|\{\}|["\x27]{2}|0)\s*\)|(?:this\.\w+|\w+\.value)\s*=\s*(?:\[\]|null|\{\}|["\x27]{2}|0)(?![\w.]))' "${X[@]}" "${T[@]}" "${ROOTS[@]}"
say '§3d .data folded to a default and the failure never read'
rg -n -U --pcre2 '\bconst\s+(\w+)\s*=\s*(?!use(?:QueryClient|Translation|Memo|State|Callback|Ref|Form|Confirm|Navigate|Params|Location|SearchParams|Id|Context|Reducer)\b)(?!use\w*(?:Mutation|Create|Update|Delete|Save|Add|Remove|Toggle|Send|Upload))use[A-Z]\w*\s*[<(](?=[\s\S]*?\b\1\.data\b(?:\?\.[\w?.]+)?\s*(?:\?\?|\|\|)\s*(?:\[\]|0\b|\{\}|null\b|["\x27]{2}))(?![\s\S]*\b\1\.(?:isPending|isLoading|isError|error|status|isSuccess|isFetched|isPlaceholderData|failureReason|isLoadingError)\b)' -g '*.{ts,tsx,js,jsx}' "${X[@]}" "${T[@]}" "${ROOTS[@]}"
say '§4a error branch with no way out'
tr '\n' '\0' < "$W/cons" | xargs -0 -r rg -l --pcre2 '\b(?:isError|error)\b' | tr '\n' '\0' | xargs -0 -r rg --files-without-match --pcre2 '\b(?:refetch|retry|onRetry|reset|resetErrorBoundary|invalidateQueries|reload|tryAgain|ErrorState|QueryBoundary|QueryState)\b'
say '§4b router with no error element'
rg -l --pcre2 'createBrowserRouter|createHashRouter|createMemoryRouter|RouterProvider|provideRouter|createRouter\(' "${X[@]}" "${T[@]}" "${ROOTS[@]}" | tr '\n' '\0' | xargs -0 -r rg --files-without-match --pcre2 'errorElement|ErrorBoundary|errorComponent|withNavigationErrorHandler|ErrorHandler'
say '§4c Next page with no error.tsx at or above it'
for r in "${ROOTS[@]}"; do find "$r" -path '*/node_modules' -prune -o -type f -name 'page.[jt]sx' -path '*/app/*' -print; done | while IFS= read -r p; do d=$(dirname "$p"); ok=0; while :; do ls "$d"/error.[jt]sx >/dev/null 2>&1 && { ok=1; break; }; case "$d" in */app|.|/) break ;; esac; d=$(dirname "$d"); done; [ $ok = 0 ] && echo "4c no error.tsx at or above: $p"; done

say '§5 one failing part takes all'
# 5. Independent widgets loaded all-or-nothing. 6. Where the app tells 401/403 apart (6a, a count) and its retry policy (0d).
rg -n --pcre2 'await\s+Promise\.all\(\s*\[|\buseQueries\s*\(|\bcombineLatest\(|\bforkJoin\(' "${X[@]}" "${T[@]}" "${ROOTS[@]}"
say '§6 where 401 and 403 are told apart (a count per file; its siblings are the ones to read)'
rg -c --pcre2 '\b40[13]\b|[Ff]orbidden|FORBIDDEN|PERMISSION_DENIED|[Uu]nauthori[sz]ed|AccessDenied' "${C[@]}" -g '*.{ts,js}' "${X[@]}" "${T[@]}" "${ROOTS[@]}"
say '§7 offline primitives (none: the class applies only where offline is promised)'
# 7. Any network-state primitive at all (repo-level).
rg -n --pcre2 'navigator\.onLine|\bonlineManager\b|\buseOnline\b|\bisPaused\b|addEventListener\(\s*["\x27](?:online|offline)["\x27]|@react-native-community/netinfo|\bNetInfo\b|connectivity_plus|\bNWPathMonitor\b|ConnectivityManager|\bnetworkMode\b' "${X[@]}" "${T[@]}" "${ROOTS[@]}"
say '§8a form with no pending binding'
# 8. Forms with no pending binding (8a); an action button whose own tag carries no disabled/loading (8b, JSX-aware);
#    optimistic cache writes with no restore (8c TanStack, 8d RTK Query).
rg -l --pcre2 '<form\b[^>]*\bonSubmit=|\(ngSubmit\)=|@submit(?:\.prevent)?=|\bonsubmit=|\bhandleSubmit\(' "${C[@]}" "${X[@]}" "${T[@]}" "${ROOTS[@]}" | tr '\n' '\0' | xargs -0 -r rg --files-without-match --pcre2 '\bdisabled=|aria-disabled|\bisPending\b|\bisSubmitting\b|useFormStatus|\bpending\b|\bsubmitting\b|\bloading\b|\bbusy\b'
say '§8b action button that never disables'
rg -n -U --pcre2 "<(?:button|Button|IconButton|Pressable|TouchableOpacity)\b(?!$TB\b(?:(?:disabled|isDisabled|loading|isLoading|aria-disabled|busy)\b|(?:pending|isPending|submitting|isSubmitting)\s*=))$TB\bon(?:Click|Press)=\{\s*(?:\(\)\s*=>\s*)?(?:\w+\.)*(?:handle|on|do)?(?:[Ss]ubmit|[Ss]ave|[Pp]ay|[Cc]reate|[Rr]efund|[Ss]end|[Pp]lace|[Cc]heckout|[Tt]ransfer|[Pp]ublish|[Cc]harge|[Cc]onfirm)(?:[A-Z]\w*)?\(" "${C[@]}" "${X[@]}" "${T[@]}" "${ROOTS[@]}"
say '§8c optimistic cache write with no restore (TanStack Query)'
rg -l --pcre2 '\bonMutate\s*:' "${X[@]}" "${T[@]}" "${ROOTS[@]}" | tr '\n' '\0' | xargs -0 -r rg --files-without-match --pcre2 '\bonError\s*[:(]'
say '§8d optimistic cache write with no undo (RTK Query)'
rg -l --pcre2 'updateQueryData\(' "${X[@]}" "${T[@]}" "${ROOTS[@]}" | tr '\n' '\0' | xargs -0 -r rg --files-without-match --pcre2 '\.undo\(\)'
say '§9 text that cannot wrap'
# 9. Text that cannot wrap and is not truncated (a render candidate only).
rg -n --pcre2 'className=["\x27`{][^"\x27`}\n]*\bwhitespace-nowrap\b(?![^"\x27`}\n]*\b(?:truncate|text-ellipsis|overflow-(?:hidden|x-auto|auto|clip)))' "${C[@]}" "${X[@]}" "${T[@]}" "${ROOTS[@]}"
say '§10 dirty form with no leave guard'
# 10. Dirty-tracking forms with no leave guard.
rg -l --pcre2 '\bisDirty\b|\.dirty\b|meta\.dirty|\bdirtyFields\b' "${C[@]}" "${X[@]}" "${T[@]}" "${ROOTS[@]}" | tr '\n' '\0' | xargs -0 -r rg --files-without-match --pcre2 'useBlocker|usePrompt|beforeunload|useBeforeUnload|onBeforeRouteLeave|beforeRouteLeave|beforeNavigate|canDeactivate|CanDeactivate|PopScope|BackHandler'
say '§11a HTTP clients: read each for a timeout'
# 11. HTTP clients (read each for a timeout) and raw fetch with no signal or timeout.
rg -n --pcre2 '\baxios\.create\(|\bky\.(?:create|extend)\(|\bofetch\.create\(|\$fetch\.create\(' "${X[@]}" "${T[@]}" "${ROOTS[@]}"
say '§11b raw fetch with no signal or timeout'
rg -l --pcre2 '\bfetch\(' "${X[@]}" "${T[@]}" "${ROOTS[@]}" | tr '\n' '\0' | xargs -0 -r rg --files-without-match --pcre2 'AbortSignal\.timeout|\bsignal\b|\btimeout\b'
say '§12 a refetch that blanks data on screen'
# 12. A background refetch that blanks the data it already has.
rg -n --pcre2 'if\s*\([^)\n]*\bisFetching\b[^)\n]*\)\s*(?:\{\s*)?return\b|\bisFetching\s*\?\s*\(?\s*<\w*(?:Skeleton|Loading)\w*' "${C[@]}" "${X[@]}" "${T[@]}" "${ROOTS[@]}"
say '§13 destructive call wired straight to the control'
# 13. A destructive call wired straight to the control (a call that stages a confirm — set/ask/open… — is not matched).
rg -n --pcre2 '(?:onClick|onPress|onPressed|@click|v-on:click|\(click\)|onclick|on:click)\s*[=:]\s*["{]?\s*(?:\(\)\s*=>\s*)?(?:\w+\.)*(?:handle|on|do)?(?:[Dd]elete|[Rr]emove|[Dd]estroy|[Aa]rchive|[Pp]urge|[Rr]evoke|[Dd]iscard)(?:[A-Z]\w*)?(?:\.mutate(?:Async)?)?\((?!\s*(?:i|idx|index)\s*\))' "${C[@]}" -g '*.dart' "${X[@]}" "${T[@]}" "${ROOTS[@]}"
# 13f follows each grep-13 handler to its definitions three directories up (the feature's model hook): a confirm or an
#     undo in the first 8 body lines dismisses the hit; NO-CONFIRM rows on a server call and NO-DEF rows are what to read.
say '§13f where each §13 handler is defined: NO-CONFIRM and NO-DEF rows are the ones to read'
rg -n -o --no-heading -r '$1' --pcre2 '(?:onClick|onPress|onPressed|@click|v-on:click|\(click\)|onclick|on:click)\s*[=:]\s*["{]?\s*(?:\(\)\s*=>\s*)?(?:\w+\.)*((?:handle|on|do)?(?:[Dd]elete|[Rr]emove|[Dd]estroy|[Aa]rchive|[Pp]urge|[Rr]evoke|[Dd]iscard)(?:[A-Z]\w*)?)(?:\.mutate(?:Async)?)?\((?!\s*(?:i|idx|index)\s*\))' "${C[@]}" -g '*.dart' "${X[@]}" "${T[@]}" "${ROOTS[@]}" | while IFS=: read -r f l h; do
  rg -n -A8 --pcre2 "\b(?:const|let|function)\s+$h\b|\b$h\s*[:=]\s*(?:async\s*)?(?:\([^)\n]*\)|\w+)\s*=>(?!\s*(?:void|Promise|unknown|boolean)\b)|^\s*(?:async\s+)?$h\s*\([^)\n]*\)\s*\{" -g '*.{ts,tsx,js,jsx,vue,svelte,dart}' "${X[@]}" "${T[@]}" "$(dirname "$(dirname "$(dirname "$f")")")" | awk -v h="$h" -v at="$f:$l" 'function out(){ if (loc != "") print "13f " (ok ? "confirm/undo " : "NO-CONFIRM   ") at "  " h " → " loc } /^--$/{ next } match($0, /^[^:]*:[0-9]+:/){ out(); loc = substr($0, 1, RLENGTH - 1); ok = 0 } /[Cc]onfirm|[Uu]ndo/{ ok = 1 } END{ if (NR == 0) print "13f NO-DEF       " at "  " h " (read the parent that passes it)"; out() }'; done
say '§14a validation while typing'
# 14. Validation that fires while typing (14a); field errors from the server never mapped to fields (14b).
rg -n --pcre2 'useForm\s*(?:<[^>]*>)?\(\s*\{[^}]*\bmode\s*:\s*["\x27](?:onChange|all)["\x27]|@if\s*\(\s*\w+(?:\.controls\.\w+|\.get\([^)]*\))\??\.(?:errors|invalid)\s*\)|validateOnInput\s*:\s*true' "${X[@]}" "${T[@]}" "${ROOTS[@]}"
say '§14b server field errors never mapped to a field'
rg -l --pcre2 '\b422\b|fieldErrors|\bfield_errors\b|\bviolations\b' "${C[@]}" -g '*.{ts,js}' "${X[@]}" "${T[@]}" "${ROOTS[@]}" | tr '\n' '\0' | xargs -0 -r rg --files-without-match --pcre2 '\bsetError\(|\bsetErrors\(|\bsetFieldError\(|setFields\('
say '§15 detail read with no not-found branch'
# 15. Detail consumers (they read a route param) that never tell "not found" apart.
tr '\n' '\0' < "$W/cons" | xargs -0 -r rg -l --pcre2 '\buseParams\b|\$route\.params|useRoute\(\)\.params|\bpage\.params\b|ActivatedRoute|\bparams\.\w+' | tr '\n' '\0' | xargs -0 -r rg --files-without-match --pcre2 '\b404\b|notFound|NotFound|not[_-]found|NOT_FOUND|statusCode\s*:\s*404|error\(\s*404'
say '§16 state table: every view that reads data. A dash is a question to answer, a line number is not yet a yes'
# One line per consumer and per async server page: the first line that mentions each state.
# A store that fetches (Pinia, Zustand) hides its reads from the component, so its callers are listed too.
rg -l --pcre2 '\bdefineStore\(|\bcreate(?:<[^>]*>)?\(\)?\(|\bcreateStore\(' "${X[@]}" "${T[@]}" "${ROOTS[@]}" | tr '\n' '\0' | xargs -0 -r rg -l --pcre2 '\bfetch\(|\baxios\b|\$fetch\(|\b(?:api|apiClient|client|http)\.(?:get|post)\b' | tr '\n' '\0' | xargs -0 -r rg -o --no-filename -r '$1' --pcre2 'export\s+const\s+(use[A-Z]\w*)' | sort -u > "$W/stores"
{ cat "$W/cons"; [ -s "$W/stores" ] && rg -l -w -F -f "$W/stores" "${C[@]}" "${X[@]}" "${T[@]}" "${ROOTS[@]}"; rg -l --pcre2 'export\s+default\s+async\s+function' -g '**/{app,pages}/**/page.{tsx,jsx}' "${X[@]}" "${ROOTS[@]}"; } | sort -u > "$W/views"
mark() { tr '\n' '\0' < "$W/views" | xargs -0 -r rg -H -n -m1 -o --no-heading --pcre2 "$2" | awk -F: -v k="$1" '{ print k "\t" $1 "\t" $2 }'; }
{ mark loading '\b(?:isPending|isLoading|pending|loading|aria-busy|Skeleton\w*|Spinner\w*)\b|<Suspense'
  mark empty '\.length\s*(?:===?|<|\?|&&|>)|!\w+(?:\.\w+)*\.length|\bisEmpty\b|\bEmpty\w*|@empty\b|\{:else\}'
  mark error '\b(?:isError|error|errors|hasError|ErrorState|ErrorBoundary|catch)\b'
  mark retry '\b(?:refetch|retry|onRetry|reset|reload|tryAgain)\b'
  mark refused '\b40[13]\b|[Ff]orbidden|[Uu]nauthori[sz]ed|AccessDenied|NoAccess'
} | awk -F'\t' 'FILENAME == ARGV[1] { v[$1]; n[++c] = $1; next } ($2 in v) { s[$2, $1] = $3 } END { for (i = 1; i <= c; i++) { f = n[i]; o = f; split("loading empty error retry refused", K, " "); for (j = 1; j <= 5; j++) o = o "  " K[j] ":" ((f, K[j]) in s ? s[f, K[j]] : "-"); print o } }' "$W/views" -
say '§16b async server page with no loading.tsx at or above it and no Suspense'
grep -E '/page\.[jt]sx$' "$W/views" | while IFS= read -r p; do command rg -q 'export\s+default\s+async' "$p" || continue; command rg -q 'Suspense' "$p" && continue; d=$(dirname "$p"); ok=0; while :; do ls "$d"/loading.[jt]sx >/dev/null 2>&1 && { ok=1; break; }; case "$d" in */app|.|/) break ;; esac; d=$(dirname "$d"); done; [ $ok = 0 ] && echo "$p"; done
say '§17 where the product promises offline use: then every write must be refused or queued in plain sight'
rg -n -i -m3 --pcre2 '\boffline\b|\bservice-?worker\b|\bworkbox\b|vite-plugin-pwa|next-pwa|@serwist' -g '!**/node_modules/**' -g '!**/{dist,build,out,.next,.nuxt,coverage}/**' -g '!**/{test,tests,e2e,__tests__}/**' -g '!**/*.lock' -g '!**/{pnpm-lock.yaml,package-lock.json,CHANGELOG.md}' -g '!.claude/**' . | cut -c1-220
# M. Mobile lanes: Flutter builders with no error arm (Ma), forced unwraps of async values (Mb), Compose collectors
#    with no Loading/Error arm (Mc), SwiftUI tasks with no failure case (Md).
say '§Ma Flutter builder with no error arm'
rg -l --pcre2 '\b(?:FutureBuilder|StreamBuilder)\b' -t dart "${X[@]}" "${T[@]}" . | tr '\n' '\0' | xargs -0 -r rg --files-without-match --pcre2 'hasError|snapshot\.error|ConnectionState\.\w+'
say '§Mb async value unwrapped by force (Flutter)'
rg -n --pcre2 '\.requireValue\b|\.value!\s*[.;)]' -t dart "${X[@]}" "${T[@]}" .
say '§Mc Compose collector with no loading or error arm'
rg -l --pcre2 'collectAsState(?:WithLifecycle)?\(' -t kotlin "${X[@]}" "${T[@]}" . | tr '\n' '\0' | xargs -0 -r rg --files-without-match --pcre2 '\b(?:Loading|Error|Empty|isLoading|errorMessage)\b'
say '§Md SwiftUI task or image with no failure case'
rg -l --pcre2 '\.task\s*(?:\(id:[^)]*\))?\s*\{|\bAsyncImage\(' -t swift "${X[@]}" "${T[@]}" . | tr '\n' '\0' | xargs -0 -r rg --files-without-match --pcre2 '\.failure\b|case\s+\.error|\bProgressView\b|\bisLoading\b|ContentUnavailableView'
exit 0
