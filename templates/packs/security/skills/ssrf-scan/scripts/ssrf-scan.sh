#!/usr/bin/env bash
# ssrf-scan: prints candidate lines per group. A hit is a candidate to read, never a finding.
# Usage: bash ssrf-scan.sh [root]    (default: the current directory)
# The last line lists the groups that ran and found nothing. NOT-RUN = that lane was not searched.
cd "${1:-.}" || exit 2
command -v rg >/dev/null 2>&1 || { echo "NOT-RUN: every group. ripgrep (rg) is not installed; search by hand from the skill page."; exit 3; }
echo x | command rg -q --pcre2 x 2>/dev/null || { echo "NOT-RUN: every group. This rg has no PCRE2 support; search by hand from the skill page."; exit 3; }
_g=setup
h() { _g="$1"; printf '\n== %s  %s\n' "$1" "$2"; }
rg() { command rg "$@"; local r=$?; [ "$r" -le 1 ] || echo "NOT-RUN: $_g (rg exit $r; its error is above, hits shown are partial)" >&3; return "$r"; }

{ exec 3>&1
X=(-g '!**/node_modules/**' -g '!**/vendor/**' -g '!**/dist/**' -g '!**/build/**' -g '!**/.next/**' -g '!**/target/**' -g '!**/*.min.js' -g '!**/*.{md,lock,map,svg}')
T=(-g '!**/{test,tests,__tests__,spec,e2e,__mocks__,mocks,fixtures,__fixtures__,__snapshots__,testdata}/**' -g '!**/*.{spec,test,e2e-spec,mock,stories}.*' -g '!**/{*_test,*_spec,test_*}.*' -g '!**/*.snap' -g '!**/*.json' -g '!ai/**')

# 1. Every outbound sink in the repo — the universe of candidates.
h 1 'every outbound request'
rg -n --pcre2 '\b(fetch|axios(\.\w+)?|got|undici|http\.request|https\.request|requests\.(get|post|put|request)|httpx\.|urlopen|http\.Get|http\.Do|open-uri|file_get_contents|curl_exec)\s*\(' "${X[@]}" "${T[@]}" .

# 2. Sinks whose URL is request-derived (§1). 2a: the request on the same line — a route handler fetching.
#    2b: the URL is a URL-shaped variable or a parameter's field (`fetch(rawUrl)`, `fetch(request.url)`) —
#    a helper or port adapter whose CALLERS carry the taint. 2c: those callers — a call that passes a
#    non-literal `url:` / `host:` / `baseUrl:` field into a shared client (matched multi-line with -U, printed
#    as one line per URL field of each file, the right-hand side to trace). 2d: a template-literal URL whose
#    HOST is interpolated (`url: \`https://${slug}.vendor.shop/…\``) — 2b sees no URL-named variable there.
h 2a 'request value on the same line'
rg -n --pcre2 '\b(fetch|axios(\.\w+)?|got|http\.request|requests\.(get|post)|httpx\.|urlopen|http\.Get)\s*\([^)]*\b(req|request|params|query|body|input|payload|dto)\b' "${X[@]}" "${T[@]}" .
h 2b 'URL taken from a variable: read its callers'
rg -n -i --pcre2 '\b(fetch|axios(\.\w+)?|got|undici\.request|http\.request|https\.request|requests\.(get|post|put|request)|httpx\.\w+|urlopen|http\.Get|file_get_contents)\s*\(\s*(new URL\(\s*)?[\w.]*\b\w*(url|uri|href|host|domain|endpoint|origin|link|webhook|callback|target|address)\w*\b' "${X[@]}" "${T[@]}" .
h 2c 'callers that pass a URL or host field into a shared client'
rg -l -U --pcre2 '\b\w+\.(?!push\b)\w+\(\s*\{(?:[^{}]|\{[^{}]*\}){0,400}?\b(url|baseUrl|baseURL|endpoint|host|hostname)\s*:\s*(?!["\x27]https?:)(?!["\x27]/)(?=[\w$`])' "${X[@]}" "${T[@]}" . | xargs -r rg -n --pcre2 '\b(url|baseUrl|baseURL|endpoint|host|hostname)\s*:\s*(?!["\x27]https?:)(?!["\x27]/)[\w$`]'
h 2d 'host interpolated into a URL'
rg -n --pcre2 '\b(url|uri|baseUrl|baseURL|endpoint|href|target)\s*[:=]\s*\x60(https?:)?//\$\{|\b(fetch|axios(\.\w+)?|got|undici\.request|request)\s*\(\s*\x60(https?:)?//\$\{' "${X[@]}" "${T[@]}" .

# 3. Redirect policy — a hit here means "check how many hops"; NO hit on a client
#    that follows redirects by default is itself the finding (§4).
h 3 'redirect limits'
rg -n 'maxRedirects|maxRedirections|allow_redirects|follow_redirects|CheckRedirect|redirect:\s*.(manual|error).' "${X[@]}" "${T[@]}" .

# 4. Hostname-only validation — the DNS-rebinding shape (§3). A file in 4a and NOT in 4b
#    validates a host string it never resolves.
h 4a 'host checks'
rg -n 'hostname|host\s*===|\.host\b|allowlist|allowedHosts|ALLOWED_HOSTS' "${X[@]}" "${T[@]}" .
h 4b 'name resolution: a file in 4a and not here checks a name only'
rg -n 'dns\.lookup|dns\.resolve|getaddrinfo|socket\.getaddrinfo|net\.LookupIP' "${X[@]}" "${T[@]}" .

# 5. Every redirect sink (§7), whatever feeds its target: a framework redirect, a Location header, a
#    meta refresh built in a string, and the browser-side assignments. Trace each target back to its source.
#    The `Location` header literal is case-sensitive and a bare `location =` skips declarations and `.location`
#    fields: a domain column named `location` and `const location = useLocation()` are not sinks.
h 5 'every redirect the app performs'
rg -n --pcre2 '(?i:\b(res|reply|response|ctx|c|w)\.redirect\s*\(|\bredirect(_to|_back)?\s*\(|\b(sendRedirect|HttpResponseRedirect|RedirectResponse|http\.Redirect)\b|\bnew\s+Redirect\w*\(|\.(setHeader|header|set|append)\(\s*["\x27`]location["\x27`]|http-equiv\s*=\s*\\?["\x27]?refresh)|["\x27`]Location["\x27`]\s*[:,]|\b(window|document|self|top|parent)\.location(\.href)?\s*=(?!=)|(?<![\w.$])(?<!const )(?<!let )(?<!var )location(\.href)?\s*=(?!=)|\blocation\.(assign|replace)\s*\(|\bwindow\.open\s*\(' "${X[@]}" "${T[@]}" .
} | awk '/^rg [A-Za-z0-9]+ exit [01]$/{next} /^== /{if(t!="")z=z" "id; t=$0; id=$2; next} $0==""&&t!=""{next} {if(t!=""){print "\n" t; t=""} print} END{if(t!="")z=z" "id; print "\nRan, no hits:" (z==""?" none":z)}'
