#!/usr/bin/env bash
# feature-surface-scan.sh [root]: calls nobody serves, routes nobody calls, dead links, placeholders, dead buttons
# Every row is a candidate, never a finding. The number that opens a group is the class (§) in SKILL.md.
# An rg error on stderr means that search did not run: count it NOT-RUN, never zero hits. Reads only. bash 3.2 and later.
# Windows (Git Bash): Python ends its lines with CRLF, and `python3` is often the shop's empty stub beside a real `python`.
[[ ! ${OSTYPE:-} =~ ^(msys|cygwin) ]] || python3() {
  local p; p=$(type -P python3) || p=""
  case "$p" in "" | */WindowsApps/*) p=python ;; esac
  PYTHONUTF8=1 "$p" "$@" | tr -d '\r'; return "${PIPESTATUS[0]}"
}
HERE="$(cd "$(dirname "$0")" && pwd)"
cd "${1:-.}" 2>/dev/null || { echo "NOT-RUN: no such folder: $1" >&2; exit 2; }
command -v rg >/dev/null 2>&1 || { echo "NOT-RUN: ripgrep (rg) is not installed. Nothing was searched: read the files with the questions in SKILL.md."; exit 2; }

ROOTS=(.)
X=(-g '!**/node_modules/**' -g '!**/vendor/**' -g '!**/{dist,build,out,.next,.nuxt,.output,.svelte-kit,.turbo,coverage,.venv,venv,__pycache__,generated,__generated__}/**' -g '!**/*.min.*' -g '!**/{docs,ai,.claude,.git}/**')
T=(-g '!**/{test,tests,__tests__,spec,specs,e2e,fixtures,__fixtures__,mocks,__mocks__,testdata,stories}/**' -g '!**/*.{spec,test,e2e-spec,stories,test-data}.*' -g '!**/{test_*,*_test,conftest}.*')
C=(-g '*.{ts,tsx,js,jsx,mjs,cjs,vue,svelte,py,rb,go,php,dart,kt}')
NC='^[^:]+:\d+:\s*(?://|\*|/\*|#|<!--)'                                   # comment-only lines
g() { out=$("$@" 2>&1); ec=$?; [ $ec -eq 2 ] && { echo "blocked (rg exit 2): $out" | head -3; return; }; printf '%s\n' "$out" | rg -v --pcre2 "$NC" | head -40; }
# 0a. The project's own parity / link tests (run them first: § The project's own control first).
echo '# 0a The projects own parity / link tests (run them first: § The projects own control first).'
g rg --files -g '**/*{every-call,served-route,route-parity,routes-are-used,used-or-explained,unserved,every-link,dead-link,link-names-a-route}*' -g '!**/node_modules/**' "${ROOTS[@]}"
# 0b. Compile-time controls: typed routes, generated clients.
echo '# 0b Compile-time controls: typed routes, generated clients.'
g rg -n --no-heading --pcre2 -g '*.{ts,mts,js,mjs,json}' -g '!**/node_modules/**' -g '!**/*.d.ts' '\btypedRoutes\s*:\s*true|"(?:openapi-typescript|openapi-fetch|orval|@hey-api/openapi-ts|@rtk-query/codegen-openapi|swagger-typescript-api)"\s*:|\bcreateClient<\s*paths\s*>|react-router\s+typegen' "${ROOTS[@]}"
# 0c. Client wrappers: every name here goes into --client= (the script knows http, api, apiClient, client, axios, ky, dio …).
echo '# 0c Client wrappers: every name here goes into --client= (the script knows http, api, apiClient, client, axios, ky'
g rg -n --no-heading --pcre2 "${C[@]}" "${X[@]}" "${T[@]}" '\b(?:axios|ky|ofetch)\.create\s*\(|\bcreateFetch\s*\(|\bbaseURL\s*:|\bprefixUrl\s*:|^\s*export\s+const\s+(?:http|api|apiClient|client|httpClient|request)\s*=' "${ROOTS[@]}"
# 0d. Proxies and rewrites (§ 2): a production rewrite serves a path; Vite server.proxy is dev-only.
echo '# 0d Proxies and rewrites (§ 2): a production rewrite serves a path; Vite server.proxy is dev-only.'
g rg -n --no-heading --pcre2 -g '**/{next.config,vite.config,nuxt.config,svelte.config,vercel,netlify,angular,proxy.conf,firebase}.*' -g '**/{nginx,*.nginx}.conf' -g '**/Caddyfile' -g '**/netlify.toml' -g '!**/node_modules/**' '\brewrites\b|\bproxy\s*:|\bproxy_pass\b|\breverse_proxy\b|\[\[redirects\]\]|"source"\s*:\s*"/api' "${ROOTS[@]}"
# 0e. Routes meant for outside callers (§ 1): public markers, webhook / callback / health paths.
echo '# 0e Routes meant for outside callers (§ 1): public markers, webhook / callback / health paths.'
g rg -n --no-heading --pcre2 "${C[@]}" "${X[@]}" "${T[@]}" '@Public\s*\(|@ApiExcludeEndpoint|@SkipAuth|\bAllowAnonymous\b|csrf_exempt|skip_before_action\s+:authenticate|\b(?:path|route)\s*\(\s*["\x27]/?(?:webhooks?|callbacks?|oauth|health[z]?|metrics|\.well-known)' "${ROOTS[@]}"
# 4. Placeholder copy in markup: a text node after `>`, on its own line (multi-line JSX), or a string literal
echo '# 4 Placeholder copy in markup: a text node after `>`, on its own line (multi-line JSX), or a string literal'
#    (cross-check of the script's copy lane; catalog values are the script's, comments are dropped by $NC).
g rg -n --no-heading -i --pcre2 -g '*.{tsx,jsx,vue,svelte,html,erb,jinja,j2,dart}' "${X[@]}" "${T[@]}" '(?:^|>|["\x27`])\s*(?:coming soon|lorem ipsum|not (?:yet )?implemented|under construction|work in progress)\b' "${ROOTS[@]}"
# The join: routes, pages and references. CLIENT=<wrapper names from 0c>, REASONS=<allow-list file>, ROUTES=<tsv> for a stack the script cannot read, MAX=<rows>.
echo '# 1 to 5 The join (surface-map.py): FS1 unserved call, FS2 uncalled route, FS3 dead link, FS4 placeholder, FS5 dead control'
command -v python3 >/dev/null 2>&1 || { echo "NOT-RUN: python3 is not installed: the join was not built"; exit 0; }
python3 -I "$HERE/surface-map.py" . ${CLIENT:+--client="$CLIENT"} ${REASONS:+--reasons="$REASONS"} ${ROUTES:+--routes-from="$ROUTES"} --max="${MAX:-60}" 2>&1; echo "surface-map exit $?"
