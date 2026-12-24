#!/usr/bin/env bash
# bundle-analyze.sh: the searches of bundle-analyze, one group per shape. Group N feeds class N of the page. Classes 1 to 3 are measured on a production build, not searched.
# Usage: bundle-analyze.sh [repo-root] [--only=<group prefix>] [--max=<lines per group, default 60>]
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
WORK="$(mktemp -d "${TMPDIR:-/tmp}/bundle-analyze.XXXXXX")" || exit 2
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
   -g '!**/{test,tests,__tests__,spec,e2e,__mocks__,mocks,__fixtures__,stories,playwright,cypress,scripts,tools,locales,i18n,generated,__generated__,docs}/**'
   -g '!**/*.{test,spec,e2e,stories,story,mock}.*' -g '!*.{md,mdx,snap,map,lock}' -g '!ai/**')
UI=(-g '*.{js,jsx,ts,tsx,mjs,vue,svelte,astro,html}')
CFG=(-g '**/package.json' -g '**/{.browserslistrc,browserslist,tsconfig*.json,babel.config.*,.babelrc*,angular.json,project.json}' -g '**/{vite,webpack,next,nuxt,rsbuild,rspack,svelte,astro}.config.*')
NC=(rg -v --pcre2 '^[^:]+:\d+:\s*(//|/\*|\*(\s|/|$)|#|<!--)')
OUT=(); for r in "${ROOTS[@]}"; do for d in dist build out .next/static .output/public; do [ -d "$r/$d" ] && OUT+=("$r/$d"); done; done

if g 0 'apps and build output found'; then {
echo "ROOTS: ${ROOTS[*]} · OUT: ${OUT[*]:-none — §1-§3, §6c and §7b are blocked until a production build exists}"
} > "$O" 2> "$E"; show; fi

if g 4a 'a client package resolved at more than one version'; then {
for r in "${ROOTS[@]}"; do [ -f "$r/package.json" ] && node -e '
const fs=require("fs"),p=require("path"),r=process.argv[1];let d=r,lock=null;
for(;;){for(const f of ["pnpm-lock.yaml","package-lock.json","yarn.lock"]) if(!lock&&fs.existsSync(p.join(d,f))) lock=p.join(d,f); if(lock||d===p.dirname(d)) break; d=p.dirname(d);}
if(!lock){console.log(r+": no lockfile");process.exit(0)}
const pk=JSON.parse(fs.readFileSync(p.join(r,"package.json"))),names=new Set([...Object.keys(pk.dependencies||{}),"react","react-dom","react-is","scheduler","vue","@vue/runtime-core","svelte","@angular/core","tslib","core-js","@babel/runtime","regenerator-runtime","lodash","lodash-es","moment","date-fns","dayjs","@emotion/react","styled-components","zod","rxjs"]);
const t=fs.readFileSync(lock,"utf8"),v={},add=(n,ver)=>{if(names.has(n))(v[n]??=new Set).add(ver)},uq=s=>s.replace(/^\x27|\x27$/g,"");let scope="whole lockfile";
const imp={},snap={};if(lock.endsWith("pnpm-lock.yaml")){let sec="",cur=null,sub="",dep=null,m;
for(const L of t.split("\n")){if(/^\S/.test(L)){sec=L.replace(/:.*/,"");cur=null;continue}
if(sec==="importers"){if(m=L.match(/^  (\S.*?):$/)){cur=imp[uq(m[1])]={};sub=""}else if(cur&&(m=L.match(/^    (\w+):$/)))sub=m[1];else if(cur&&(m=L.match(/^      (\S.*?):$/)))dep=uq(m[1]);else if(cur&&dep&&/^(optionalD|d)ependencies$/.test(sub)&&(m=L.match(/^        version: (.*)$/)))cur[dep]=uq(m[1])}
else if(sec==="snapshots"){if(m=L.match(/^  (\S.*?):(?: \{\})?$/)){cur=snap[uq(m[1])]={};sub=""}else if(cur&&(m=L.match(/^    (\w+):$/)))sub=m[1];else if(cur&&/^(optionalD|d)ependencies$/.test(sub)&&(m=L.match(/^      (\S.*?): (.*)$/)))cur[uq(m[1])]=uq(m[2])}}}
const rel=p.relative(p.dirname(lock),r).split(p.sep).join("/")||".";
if(imp[rel]&&Object.keys(snap).length){scope="production closure of importer "+rel;const seen=new Set(),q=[];
const walk=(base,deps)=>{for(const[n,ver]of Object.entries(deps)){if(ver.startsWith("link:")){const ir=p.posix.normalize(p.posix.join(base,ver.slice(5)));if(imp[ir]&&!seen.has(ir)){seen.add(ir);walk(ir,imp[ir])}continue}
const k=n+"@"+ver;if(!seen.has(k)){seen.add(k);q.push(k);add(n,ver.replace(/\(.*$/,""))}}};walk(rel,imp[rel]);while(q.length){const k=q.pop();if(snap[k])walk(rel,snap[k])}}
else if(lock.endsWith("pnpm-lock.yaml"))for(const m of t.matchAll(/^  \x27?((?:@[^\/@\s\x27]+\/)?[^@\s\x27\/]+)@(\d[^:\x27(\s]*)\x27?:/gm))add(m[1],m[2]);
else if(lock.endsWith("package-lock.json"))for(const[k,e]of Object.entries(JSON.parse(t).packages||{})){const m=k.match(/node_modules\/((?:@[^\/]+\/)?[^\/]+)$/);if(m&&e.version)add(m[1],e.version)}
else for(const m of t.matchAll(/^"?((?:@[^\/@\s"]+\/)?[^@\s"\/]+)@[^\n]*:\n\s+version:?\s+"?([^"\n]+)/gm))add(m[1],m[2]);
console.log(p.relative(".",lock)+": 4a scope: "+scope);
for(const[n,s]of Object.entries(v))if(s.size>1)console.log(p.relative(".",lock)+": "+n+" "+[...s].join(" "))' "$r"; done
} > "$O" 2> "$E"; show; fi

if g 5a 'dependencies no source names (only when knip cannot run)'; then {
for r in "${ROOTS[@]}"; do [ -d "$r/node_modules" ] || [ -d node_modules ] || { echo "$r: §5 knip blocked (no node_modules) — no-install fallback:"
  node -e 'for (const n of Object.keys(require(require("path").resolve(process.argv[1], "package.json")).dependencies || {})) console.log(n)' "$r" | while read -r n; do rg -q -F -e "\"$n\"" -e "'$n'" -e "\"$n/" -e "'$n/" "${UI[@]}" -g '*.{css,scss,less}' -g '**/*.config.*' "${X[@]}" "$r" || echo "  §5 no import found: $n"; done; }; done
} > "$O" 2> "$E"; show; fi

if g 6a 'old targets and polyfills'; then {
rg -n --no-heading --pcre2 '(?<![\w@/.-])(?:core-js|regenerator-runtime|@babel/polyfill|@vitejs/plugin-legacy|react-app-polyfill|whatwg-fetch)\b|polyfill\.io|polyfill-fastly|"target"\s*:\s*"ES5"|\bie\s*(?:11|>=?\s*\d)|\bop_mini\b' "${CFG[@]}" "${UI[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
} > "$O" 2> "$E"; show; fi

if g 6b 'a build target below today'\''s floor'; then {
rg -n --no-heading --pcre2 '\b(?:target|esbuildTarget)\s*:\s*\[?[^\]\n]*["\x27](?:es5|es20(?:1\d|20|21)|chrome(?:[1-9]\d|10\d|110)|safari(?:1[0-5]|16\.[0-3])|firefox(?:[1-9]\d|10\d|11[0-3])|edge(?:[1-9]\d|10\d|110))\b' -g '**/{vite,webpack,nuxt,rsbuild,rspack,svelte,astro}.config.*' -g '**/{tsconfig*.json,angular.json}' "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
} > "$O" 2> "$E"; show; fi

if g 6c 'old-browser helpers in the build, per file'; then if [ ${#OUT[@]} -gt 0 ]; then {
[ ${#OUT[@]} -gt 0 ] && rg -c --pcre2 'regeneratorRuntime|_classCallCheck|core-js/modules/|_asyncToGenerator|@babel/runtime/helpers|__publicField\(|__spreadValues\(|__async\(' -g '*.{js,mjs}' "${OUT[@]}"
} > "$O" 2> "$E"; show; else printf '\n== 6c  NOT-RUN (no production build in dist, build, out, .next/static or .output/public: build first)\n'; fi; fi

if g 7a 'dev-only packages imported by shipped source: read the guard'; then {
rg -n --no-heading --pcre2 '\bfrom\s+["\x27](?:msw(?:/browser)?|@faker-js/faker|@welldone-software/why-did-you-render|react-scan|redux-logger|@redux-devtools/\w+|@vue/devtools)["\x27]|import\(\s*["\x27](?:msw|@faker-js|react-scan|@welldone-software)|\bdevTools\s*:\s*true\b' "${UI[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
} > "$O" 2> "$E"; show; fi

if g 7b 'dev markers and source maps in the build'; then if [ ${#OUT[@]} -gt 0 ]; then {
[ ${#OUT[@]} -gt 0 ] && rg -n --no-heading -o --pcre2 'console\.(?:log|debug|trace)\(|Each child in a list should have a unique|\[Vue warn\]|setupWorker|mockServiceWorker|why-?[dD]id-?[yY]ou-?[rR]ender|react-scan|redux-logger|@faker-js|__REDUX_DEVTOOLS_EXTENSION(?:_COMPOSE)?__|devTools:\s*(?:!0|true)|sourceMappingURL=\S+\.map' -g '*.{js,mjs,html}' "${OUT[@]}" | sort | uniq -c | sort -rn | head -40
[ ${#OUT[@]} -gt 0 ] && find "${OUT[@]}" \( -name '*.map' -o -name 'mockServiceWorker.js' \) | head -20
} > "$O" 2> "$E"; show; else printf '\n== 7b  NOT-RUN (no production build in dist, build, out, .next/static or .output/public: build first)\n'; fi; fi

if g 7c 'a mock or demo switch read while running'; then {
rg -n --no-heading --pcre2 '\b(?:import\.meta\.env|process\.env)\.\w*(?:MOCK|FAKE|STUB|DEMO)\w*' "${UI[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}"
} > "$O" 2> "$E"; show; fi
