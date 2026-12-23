#!/usr/bin/env bash
# client-data-scan.sh: the searches of client-data-scan, one group per shape. Group N feeds class N of the page.
# Usage: client-data-scan.sh [repo-root] [--only=<group prefix>] [--max=<lines per group, default 60>]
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
WORK="$(mktemp -d "${TMPDIR:-/tmp}/client-data-scan.XXXXXX")" || exit 2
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
   -g '!**/{locales,locale,i18n,translations,docs,generated,__generated__}/**' -g '!**/*.{gen,generated}.*' -g '!**/*.min.*')
J=(-g '*.{js,jsx,ts,tsx,mjs,vue,svelte}'); T=(-g '*.{jsx,tsx,vue,svelte}')
NC=(rg -v --pcre2 '^[^:]+:\d+:\s*(?://|/\*|\*(?:\s|/|$)|\{/\*|<!--)')   # drops comment-only lines
NET='(?:\bfetch|\$fetch|\baxios(?:\.\w+)?|\bky(?:\.\w+)?|\b(?:api|http|client|apiClient|request)\.(?:get|post|put|patch|delete|request|query))\s*[<(]'

if g 0a 'libraries, with versions'; then {
rg -n --no-heading --pcre2 '"(?:@tanstack/(?:react|vue|svelte|solid|angular)-query(?:-experimental)?|@tanstack/eslint-plugin-query|swr|@reduxjs/toolkit|@apollo/client|urql|@pinia/colada|pinia|@ngrx/\w+|rxjs|ky|axios|axios-retry|msw|next|nuxt|@sveltejs/kit|react-router(?:-dom)?|zustand)"\s*:' -g '**/package.json' -g '!**/node_modules/**' "${ROOTS[@]}"
} > "$O" 2> "$E"; show; fi

if g 0b 'the query client and its global defaults: read them before class 4 and 8'; then {
rg -n --pcre2 'new\s+(?:QueryClient|MutationCache|QueryCache)\s*\(|defaultOptions\s*:' "${J[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
} > "$O" 2> "$E"; show; fi

if g 1a 'two awaited reads in a row: does the second use the first?'; then {
rg -n -U --pcre2 '^[ \t]*(?:const|let|var)\s+[^=\n]+=\s*await\s+[\w.$]+\s*[<(][^\n]*\n(?:[ \t]*(?://[^\n]*)?\n){0,2}[ \t]*(?:const|let|var)\s+[^=\n]+=\s*await\s+[\w.$]+\s*[<(]' -g '**/{routes,pages,app,views,screens,features,components,hooks,composables}/**/*.{ts,tsx,js,jsx,vue,svelte}' "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
} > "$O" 2> "$E"; show; fi

if g 1b 'one request per list item (a mapped Promise.all, an awaited call in a loop, mapped queries)'; then {
rg -n -U --pcre2 'Promise\.all(?:Settled)?\(\s*\w+(?:\??\.\w+)*\.map\(\s*(?:async\s*)?\(?[\w{}\s,]*\)?\s*=>\s*(?:await\s+)?[\w.$]+\(|for\s*(?:await\s*)?\(\s*(?:const|let)\s+(?:\w+|\{[^}]*\}|\[[^\]]*\])\s+of\s+[^)]+\)\s*\{(?:[^{}]|\{[^{}]*\}){0,200}?\bawait\s+(?:'"$NET"'|[\w.$]+\.mutateAsync\s*\()|\buseQueries\(\s*\{\s*queries\s*:\s*\w+(?:\??\.\w+)*\.map\(' "${J[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
} > "$O" 2> "$E"; show; fi

if g 1p 'the same behind a bounded-concurrency helper'; then {
rg -n --pcre2 '\b(?:mapBounded|mapLimit|mapSeries|pMap|pLimit|asyncPool|promisePool)\s*\(\s*[\w.]+' "${J[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
} > "$O" 2> "$E"; show; fi

if g 1c 'a component that fetches, rendered inside .map (React; read Vue v-for and Svelte each by hand)'; then {
W="$WORK"   # name lists, never one PCRE2 alternation (thousands of names exceed its size limit)
OWN='NR==FNR{h[$1]=1;next} FNR==1{cur=""} match($0,/^(export[ \t]+)?(default[ \t]+)?(async[ \t]+)?(function|const|let)[ \t]+[A-Za-z_$][A-Za-z0-9_$]*/){s=substr($0,RSTART,RLENGTH); sub(/.*[ \t]/,"",s); cur=(s ~ P) ? s : ""} {l=$0; while(cur!="" && match(l,/use[A-Z][A-Za-z0-9_]*[ \t]*[<(]/)){n=substr(l,RSTART,RLENGTH); sub(/[ \t]*[<(]$/,"",n); if(n in h) print cur; l=substr(l,RSTART+RLENGTH)}}'
printf '%s\n' useQuery useQueries useInfiniteQuery useSuspenseQuery useSuspenseQueries useSuspenseInfiniteQuery useSWR useSWRInfinite useSWRImmutable useFetch useLazyFetch useAsyncData useLazyAsyncData > "$W/hooks"
rg -l0 --pcre2 '\buse[A-Z]\w*\s*[<(]' "${J[@]}" "${X[@]}" "${ROOTS[@]}" > "$W/jf"
for hop in 1 2 3; do xargs -0 -r awk -v P='^use[A-Z]' "$OWN" "$W/hooks" < "$W/jf" | cat - "$W/hooks" | sort -u > "$W/h2" && mv "$W/h2" "$W/hooks"; done
rg -l0 --pcre2 '\buse[A-Z]\w*\s*[<(]' "${T[@]}" "${X[@]}" "${ROOTS[@]}" | xargs -0 -r awk -v P='^[A-Z]' "$OWN" "$W/hooks" | sort -u > "$W/comps"
rg -n -U -o --pcre2 '\.map\(\s*\(?[^)]*\)?\s*=>\s*\(?\s*<([A-Z]\w*)' -r '$1' "${T[@]}" "${X[@]}" "${ROOTS[@]}" | awk -F: 'NR==FNR{c[$1]=1;next} ($NF in c)' "$W/comps" -
} > "$O" 2> "$E"; show; fi

if g 2a 'a network call written in a component, outside a query or mutation function'; then {
rg -n --pcre2 "$NET" "${T[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | rg -v --pcre2 'queryFn|mutationFn|fetcher' | while IFS= read -r h; do f=${h%%:*}; r=${h#*:}
  awk -v n="${r%%:*}" 'NR<n{L[NR]=$0;next} {d=match($0,/[^ \t]/); for(i=n-1;i>0;i--){ if(L[i]!~/[^ \t]/) continue; j=match(L[i],/[^ \t]/); if(j<d){ if(L[i]~/(queryFn|mutationFn|fetcher)[ \t]*[:=(]/) exit 1; d=j; if(j==1) exit 0 } } exit 0}' "$f" && echo "$h"; done
} > "$O" 2> "$E"; show; fi

if g 9a 'a store that fetches and keeps its own loading flag'; then {
rg -l --pcre2 'createAsyncThunk|createSlice|\bcreate\(\s*\(set|defineStore\(|createStore\(|signalStore\(|createReducer\(' "${J[@]}" "${X[@]}" "${ROOTS[@]}" | xargs -r rg -l --pcre2 "$NET" | xargs -r rg -l --pcre2 '\b(?:loading|isLoading|status|error)\s*[:=]'
} > "$O" 2> "$E"; show; fi

if g 3a 'files where an effect or watcher fetches and writes state, with no cancellation and no keyed cache'; then {
rg -l --pcre2 '\buseEffect\(|\bwatch(?:Effect)?\(|\$effect\(|\bonMount\(' "${J[@]}" "${X[@]}" "${ROOTS[@]}" | xargs -r rg -l --pcre2 "$NET" | xargs -r rg -l --pcre2 '\bset(?!Interval|Timeout|Immediate)[A-Z]\w*\b|\.value\s*=|\bthis\.\w+\s*=(?!=)' | xargs -r rg --files-without-match --pcre2 'AbortController|\bsignal\b|\bignore\b|cancel(?:l)?ed|isMounted|\bactive\s*=\s*false|onCleanup|onWatcherCleanup|switchMap|useQuery|useSWR|createQuery'
} > "$O" 2> "$E"; show; fi

if g 3b 'RxJS input flattened with mergeMap or concatMap'; then {
rg -n -U --pcre2 '(?:valueChanges|fromEvent\([^)]*\)|\w+\$)\s*\.pipe\([^;]{0,300}?\b(?:mergeMap|flatMap|concatMap)\(' -g '*.ts' "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
} > "$O" 2> "$E"; show; fi

if g 4a '4a: a mutation that touches no cache. 4d: a mutation that sends several requests and has no onSettled'; then {
MB='FNR==1{o=0} !o && match($0,/(useMutation|createMutation|injectMutation)[ \t]*(<[^>(]*>)?[ \t]*[(]/){o=1; d=0; b=""; L=FNR; $0=substr($0,RSTART)}
o{s=$0; for(i=1;i<=length(s);i++){c=substr(s,i,1); if(c=="(")d++; else if(c==")" && --d==0) break} b=b s "\n"
  if(d==0){o=0; h=FILENAME":"L": "; if(b !~ C) print h "4a no cache op in this mutation block"
    m=b; if(match(m,/mutationFn/)){m=substr(m,RSTART); if(match(m,/\n[ \t]*on(Success|Error|Settled|Mutate)[ \t]*[:(]/)) m=substr(m,1,RSTART)
      if(((m ~ /for[ \t]*(await[ \t]*)?[(][^)]*[ \t]of[ \t]/ && m ~ /await/) || m ~ /Promise[.]all(Settled)?[(]/) && b !~ /onSettled/) print h "4d multi-request mutationFn, no onSettled"}}}'
rg -l0 --pcre2 '\b(?:useMutation|createMutation|injectMutation)\s*[<(]' "${J[@]}" "${X[@]}" "${ROOTS[@]}" | xargs -0 -r awk -v C='invalidateQueries|setQueryData|setQueriesData|refetchQueries|resetQueries|removeQueries|refetch[(]|revalidate|[Ii]nvalidat[A-Za-z]*[(]|cache[.](modify|evict|writeQuery|updateQuery)|update[ \t]*[(][ \t]*cache|awaitRefetchQueries|queryClient|(^|[^A-Za-z0-9_])qc([^A-Za-z0-9_]|$)' "$MB"
} > "$O" 2> "$E"; show; fi

if g 4b 'RTK Query mutations: match invalidatesTags with providesTags'; then {
rg -n --pcre2 '\b\w+\s*:\s*(?:builder|build)\.mutation\s*[<(]' "${J[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
} > "$O" 2> "$E"; show; fi

if g 4c 'Server Action files that never revalidate'; then {
rg -l --pcre2 "^['\"]use server['\"]" "${J[@]}" "${X[@]}" "${ROOTS[@]}" | xargs -r rg --files-without-match --pcre2 'revalidatePath|revalidateTag|updateTag|\brefresh\(|\bredirect\('
} > "$O" 2> "$E"; show; fi

if g 5a 'files with onMutate and no onError'; then {
rg -l --pcre2 '\bonMutate\s*[:(]' "${J[@]}" "${X[@]}" "${ROOTS[@]}" | xargs -r rg --files-without-match --pcre2 '\bonError\s*[:(]'
} > "$O" 2> "$E"; show; fi

if g 5b 'RTK updateQueryData never undone'; then {
rg -l --pcre2 '\bupdateQueryData\(' "${J[@]}" "${X[@]}" "${ROOTS[@]}" | xargs -r rg --files-without-match --pcre2 '\.undo\(\)'
} > "$O" 2> "$E"; show; fi

if g 5c 'SWR rollback switched off'; then {
rg -n --pcre2 'rollbackOnError\s*:\s*false' "${J[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
} > "$O" 2> "$E"; show; fi

if g 6a 'a one-word key whose fetcher takes an argument'; then {
rg -n -U --pcre2 'queryKey\s*:\s*\[\s*["\x27`][^"\x27`$]+["\x27`]\s*\]\s*,\s*queryFn\s*:\s*(?:async\s*)?\(\s*\)\s*=>\s*[^\n]*\(\s*(?!(?:await|async)\b)[a-z]\w*' "${J[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
} > "$O" 2> "$E"; show; fi

if g 6b 'SWR: a fixed key with an argument in the fetcher'; then {
rg -n --pcre2 "useSWR(?:Immutable|Infinite)?\(\s*['\"][^'\"\$]+['\"]\s*,\s*(?:async\s*)?\(\)\s*=>\s*\w+\(\s*[a-z]" "${J[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
} > "$O" 2> "$E"; show; fi

if g 6c 'sign-out sites'; then {
rg -n --pcre2 '\b(?:logout|logOut|signOut|signout)\s*(?:=\s*(?:async\s*)?\(|\(|:\s*(?:async\s*)?\()' "${J[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
} > "$O" 2> "$E"; show; fi

if g 6e 'places that clear the cache: does every sign-out of 6c reach one?'; then {
rg -n --pcre2 '(?:queryClient|qc|client)\.(?:clear|removeQueries|resetQueries)\(|\.(?:clearStore|resetStore)\(|cache\.reset\(|\bmutate\(\s*\(\)\s*=>\s*true' "${J[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
} > "$O" 2> "$E"; show; fi

if g 6d 'caches kept in storage'; then {
rg -n --pcre2 'persistQueryClient|PersistQueryClientProvider|create(?:Sync|Async)StoragePersister|persister\s*:' "${J[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
} > "$O" 2> "$E"; show; fi

if g 7a 'polling, and polling kept on in a hidden tab'; then {
rg -n --pcre2 '\b(?:refetchInterval|refreshInterval|pollingInterval|pollInterval)\s*:|refetchIntervalInBackground\s*:\s*true|refreshWhenHidden\s*:\s*true' "${J[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
} > "$O" 2> "$E"; show; fi

if g 7b 'files where setInterval fetches with no visibility check'; then {
rg -l -U --pcre2 'setInterval\(\s*(?:async\s*)?(?:\(\)\s*=>|function)[^;]{0,300}?(?:'"$NET"'|refetch\(|invalidate\w*\()' "${J[@]}" "${X[@]}" "${ROOTS[@]}" | xargs -r rg --files-without-match --pcre2 'visibilitychange|visibilityState|document\.hidden|focusManager|useDocumentVisibility'
} > "$O" 2> "$E"; show; fi

if g 7c 'an object rebuilt on each render that feeds an effect'; then {
rg -n -U --pcre2 'const\s+(\w+)\s*=\s*\{[^;]{0,400}?\};?[\s\S]{0,800}?useEffect\([\s\S]{0,600}?\[\s*[^\]]*\b\1\b[^\]]*\]\s*\)' "${T[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
} > "$O" 2> "$E"; show; fi

if g 8a 'a write that is retried'; then {
rg -n -U --pcre2 'mutations\s*:\s*\{[^}]{0,200}?\bretry\s*:(?!\s*(?:0|false)\b)|\b(?:useMutation|createMutation|injectMutation)\s*[<(][^;]{0,600}?\bretry\s*:(?!\s*(?:0|false)\b)' "${J[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
} > "$O" 2> "$E"; show; fi

if g 8b 'retry settings: read them for 4xx and POST'; then {
rg -n -U --pcre2 '\bretry\s*:\s*(?:true|[1-9]\d*)\b|\bretry\s*:\s*\{[^}]*methods\s*:[^}]*\bpost\b|axiosRetry\(|retryCondition\s*:' "${J[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
} > "$O" 2> "$E"; show; fi

if g 8c 'a hand-written retry around a write'; then {
rg -n -U --pcre2 '\b(?:withRetry|retry\w*|pRetry|backoff\w*)\(\s*(?:async\s*)?\(\)\s*=>[^;]{0,400}?\bmethod\s*:\s*["\x27](?:POST|PATCH|DELETE|post|patch|delete)\b' "${J[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
} > "$O" 2> "$E"; show; fi

# The query lint lane: a toolchain the user installed once, never by this script. Its rules see a key that lacks an input of
# its fetcher; no rule sees a write with no invalidation (4a) or no rollback (5a).
GID=6lint; GT='TanStack Query lint: exhaustive-deps (class 6), no-unstable-deps and stable-query-client (class 7)'
TC="${REFRACT_QUERY_LINT:-$HOME/.cache/refract/query-lint}"
if ! rg -q '"@tanstack/[a-z]+-query' -g '**/package.json' -g '!**/node_modules/**' "${ROOTS[@]}"; then printf '\n== 6lint  N/A (no TanStack Query)\n'
elif [ ! -x "$TC/node_modules/.bin/eslint" ]; then
  printf '\n== 6lint  NOT-RUN (toolchain not installed)  %s\n' "$GT"
  echo "to enable, the user runs: mkdir -p \"$TC\" && cd \"$TC\" && echo '{\"private\":true}' > package.json && npm i --no-audit --no-fund eslint@9 @tanstack/eslint-plugin-query@5.104.1 typescript-eslint"
else
  L="$WORK/lint"; mkdir "$L"; ln -s "$TC/node_modules" "$L/node_modules"
  trap 'rm -f "$L"/* "$WORK"/* 2>/dev/null; rmdir "$L" "$WORK"' EXIT
  cat > "$L/query.mjs" <<'EOL'
import pluginQuery from '@tanstack/eslint-plugin-query'; import tseslint from 'typescript-eslint';
export default [{ ignores: ['**/node_modules/**', '**/dist/**', '**/build/**', '**/.next/**', '**/*.{test,spec,stories,mock}.*', '**/{test,tests,__tests__,e2e,scripts}/**'] },
  ...pluginQuery.configs['flat/recommended'],
  { files: ['**/*.{ts,tsx,js,jsx}'], languageOptions: { parser: tseslint.parser, parserOptions: { ecmaFeatures: { jsx: true } } } }];
EOL
  "$L/node_modules/.bin/eslint" --no-config-lookup -c "$L/query.mjs" -f json "${ROOTS[@]}" > "$L/query.json" 2> "$E"
  node -e 'const r=JSON.parse(require("fs").readFileSync(process.argv[1]));for(const f of r)for(const m of f.messages)if(/exhaustive-deps|no-unstable-deps|stable-query-client/.test(m.ruleId||""))console.log(f.filePath+":"+m.line+"  "+m.ruleId+"  "+m.message)' "$L/query.json" > "$O" 2>> "$E"
  [ -s "$L/query.json" ] && : > "$E"
  show
fi
