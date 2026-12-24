#!/usr/bin/env bash
# xss-scan: prints candidate lines per group. A hit is a candidate to read, never a finding.
# Usage: bash xss-scan.sh [root]    (default: the current directory)
# The last line lists the groups that ran and found nothing. NOT-RUN = that lane was not searched.
cd "${1:-.}" || exit 2
command -v rg >/dev/null 2>&1 || { echo "NOT-RUN: every group. ripgrep (rg) is not installed; search by hand from the skill page."; exit 3; }
echo x | command rg -q --pcre2 x 2>/dev/null || { echo "NOT-RUN: every group. This rg has no PCRE2 support; search by hand from the skill page."; exit 3; }
_g=setup
h() { _g="$1"; printf '\n== %s  %s\n' "$1" "$2"; }
rg() { command rg "$@"; local r=$?; [ "$r" -le 1 ] || echo "NOT-RUN: $_g (rg exit $r; its error is above, hits shown are partial)" >&3; return "$r"; }

{ exec 3>&1
X=(-g '!**/node_modules/**' -g '!**/vendor/**' -g '!**/dist/**' -g '!**/build/**' -g '!**/out/**'
   -g '!**/.next/**' -g '!**/.nuxt/**' -g '!**/.output/**' -g '!**/.svelte-kit/**' -g '!**/coverage/**'
   -g '!**/*.min.js' -g '!**/*.map' -g '!.git/**' -g '!**/*.md' -g '!ai/**'
   -g '!**/*.{test,spec,stories,mock}.*' -g '!**/{__tests__,__mocks__,__snapshots__,test,tests,e2e,cypress,fixtures,mocks}/**'
   -g '!**/{locales,i18n,translations}/**/*.json')

# 1. Raw-HTML sinks, every framework — document writers under any receiver name (doc.write, contentDocument.write).
#    Then jQuery's HTML-parsing methods — only when it is a dependency.
h 1a 'raw-HTML sinks, every framework'
rg -n --pcre2 'dangerouslySetInnerHTML|\bv-html\b|\[innerHTML\]|bypassSecurityTrust(Html|Script|Style|Url|ResourceUrl)\b|\{@html\s|\b(inner|outer)HTML\s*(\+?=|:)(?!=)|insertAdjacentHTML\s*\(|\b\w*[dD]oc(ument)?\.write(ln)?\s*\(|createContextualFragment\s*\(|\bsrc[dD]oc\s*=|(set|parse)HTMLUnsafe\s*\(|\bx-html\b|\bunsafeHTML\s*\(' "${X[@]}" .
h 1b 'jQuery methods that parse HTML'
rg -q -g 'package.json' -g '!**/node_modules/**' '"jquery"' . && rg -n --pcre2 '\.(html|append|prepend|after|before|replaceWith|wrap(All|Inner)?)\s*\(\s*[^)\s\x22\x27]|(\$|jQuery)\s*\(\s*(location|window\.location|document\.(URL|referrer)|decodeURI\w*\s*\(|[\w.\]\[]+\s*\+)' "${X[@]}" .

# 2. Markdown / rich-text renderers in files that import NO sanitiser (file-level set difference).
h 2 'Markdown or rich text rendered in a file with no sanitiser'
comm -23 <(rg -l --pcre2 'from\s+[\x22\x27](marked|markdown-it|showdown|rehype-raw|remark-html|micromark|@mdx-js/\w+|next-mdx-remote)[\x22\x27]|require\(\s*[\x22\x27](marked|markdown-it|showdown)[\x22\x27]|\bmarked(\.parse)?\(|allowDangerousHtml|\bhtml\s*:\s*true\b|^\s*(import|from)\s+(markdown|mistune|markdown2)\b|Redcarpet|Commonmarker|Kramdown|Parsedown|CommonMarkConverter|goldmark|blackfriday|Markdig|flexmark' "${X[@]}" . | sort) \
        <(rg -l --pcre2 'DOMPurify|dompurify|sanitize-html|sanitizeHtml|rehype-sanitize|rehypeSanitize|\bnh3\b|\bbleach\b|bluemonday|HtmlSanitizer|HtmlPolicyBuilder|HTMLPurifier|setSafeMode\s*\(\s*true|html_input|escape_html|filter_html' "${X[@]}" . | sort)

# 3. URL attributes bound to a variable (a JSX `action={<Button/>}` is a component prop, not a form action), then
#    navigation sinks fed from one (`const location = useLocation()` is a declaration, not a navigation).
h 3a 'URL attributes bound to a variable'
rg -n --pcre2 '\b(href|xlink:href)=\{(?!\s*[\x22\x27\x60][/#])|\b(action|formAction|formaction)=\{(?!\s*($|<|\{|\(|[\x22\x27\x60][/#]))|(:|v-bind:)(href|action|formaction)=\x22|\[(href|action|formaction|attr\.href)\]=\x22|\b(href|action|formaction)=\x22\s*(\{\{|\{!!|<%[=-]|\$\{|#\{)|th:(href|action)=\x22\$\{|<(iframe|embed|object|frame)\b[^>]*[\s:\[](src|data)\b' "${X[@]}" .
h 3b 'navigation from a variable'
rg -n --pcre2 '(?<!const\s|\blet\s|\bvar\s)\blocation(\.href)?\s*=(?!=)|\blocation\.(assign|replace)\s*\(|\bwindow\.open\s*\(|\b(router|\$router|history)\.(push|replace|navigateByUrl)\s*\((?!\s*[\x22\x27\x60]/)|\b(navigate|navigateTo|goto)\s*\((?!\s*[\x22\x27\x60]/)' "${X[@]}" .

# 4. DOM-based XSS: files holding BOTH a client-side source and a script/HTML sink — read each flow.
h 4 'files holding both a browser source and a script sink'
comm -12 <(rg -l --pcre2 'location\.(hash|search|href)|document\.(URL|documentURI|referrer|baseURI|cookie)|window\.name|URLSearchParams|useSearchParams|searchParams\.get|route\.(query|params|hash)|queryParamMap|queryParams|(local|session)Storage\.getItem' "${X[@]}" . | sort) \
        <(rg -l --pcre2 '\beval\s*\(|\bnew\s+Function\s*\(|\bset(Timeout|Interval)\s*\(\s*([\x22\x27\x60]|\w+\s*\+)|\b(inner|outer)HTML\s*(\+?=|:)(?!=)|insertAdjacentHTML|[dD]oc(ument)?\.write|dangerouslySetInnerHTML|v-html|\{@html|\.html\s*\(|\$\(\s*location|(?<!const\s|\blet\s|\bvar\s)\blocation(\.href)?\s*=(?!=)|location\.(assign|replace)\s*\(' "${X[@]}" . | sort)

# 5. postMessage: every listener with the head of its body (the origin check must come first); wildcard sends.
h 5a 'message listeners (the origin check must come first)'
rg -n -A6 --pcre2 'addEventListener\s*\(\s*[\x22\x27]message[\x22\x27]|\bonmessage\s*=' "${X[@]}" .
h 5b 'postMessage to '\''*'\'''
rg -nU --pcre2 '\.postMessage\s*\((?:[^()]|\([^()]*\))*?,\s*[\x22\x27]\*[\x22\x27]' "${X[@]}" .

# 6. Server-rendered raw output: every engine's escape hatch (a JS `|| raw` and a JSX `{!!x}` are not hatches); HTML built
#    in a handler; every handler that serves text/html; state serialised into <script>; Jinja2 with autoescape off; Pug and
#    JSP, whose unescaped forms need their own file types; then HTML documents built in the BROWSER (print pipelines, popups).
h 6a 'template escape hatches'
rg -n --pcre2 '<%-|<%==|<%=\s*raw\b|\.html_safe\b|\{!![^}]*!!\}|(?<!\|)\|\s*(safe|raw)\b|autoescape\s*[=:]\s*(False|false)|\{%-?\s*autoescape\s+(false|off)|\bmark_safe\s*\(|\bMarkup\s*\(|\bSafeString\s*\(|th:utext|\{\{\{|\btemplate\.(HTML|JS|JSStr|URL|HTMLAttr|CSS)\s*\(|\x22text/template\x22|Html\.Raw\s*\(' "${X[@]}" .
h 6b 'HTML built in a handler'
rg -n --pcre2 '\b(res|reply)\.(send|write|end)\s*\(\s*\x60[^\x60]*<\w[^\x60]*\$\{|\b(HttpResponse|HTMLResponse|Response|make_response)\s*\(\s*f[\x22\x27][^\x22\x27]*<\w|fmt\.Fprint(f|ln)?\s*\(\s*w\s*,\s*[\x22\x60][^\x22\x60]*<\w|\becho\s+[^;]*\$_(GET|POST|REQUEST|COOKIE)|<\?=\s*\$_(GET|POST|REQUEST|COOKIE)' "${X[@]}" .
h 6c 'every handler that serves text/html'
rg -n -i --pcre2 '\.type\(\s*[\x22\x27]text/html|[\x22\x27]Content-Type[\x22\x27]\s*,\s*[\x22\x27]text/html|\b(reply|res|response)\.(header|set|setHeader)\([^)]*text/html|@Header\(\s*[\x22\x27]Content-Type[\x22\x27]\s*,\s*[\x22\x27]text/html|(content_type|media_type|mimetype)\s*=\s*[\x22\x27]text/html|\bHTMLResponse\b' "${X[@]}" .
h 6d 'state written into <script>'
rg -n --pcre2 '<script[^>]*>[^<]*(JSON\.stringify|json\.dumps|json_encode|to_json)\s*\(|__\w*STATE\w*__\s*=\s*\$?\{?\s*JSON\.stringify|(__html|innerHTML)\s*:\s*JSON\.stringify' "${X[@]}" .
h 6e 'Jinja environments with no autoescape'
rg -n --pcre2 '\bEnvironment\s*\(|render_template\s*\(\s*[\x22\x27][^\x22\x27]+\.(j2|jinja2?|txt|tpl)[\x22\x27]' -g '*.py' "${X[@]}" .
h 6f 'Pug unescaped output'
rg -n --pcre2 '^\s*[\w.#:-]*(\([^)]*\))?\s*!=|!\{' -g '*.pug' -g '*.jade' "${X[@]}" .
h 6g 'JSP unescaped output'
rg -n --pcre2 '<%=|\$\{' -g '*.jsp' -g '*.jspx' "${X[@]}" . | rg -v 'c:out|fn:escapeXml'
h 6h 'HTML documents built in the browser'
rg -n -i --pcre2 '\x60\s*<!doctype\s+html|\x60\s*<html\b[^\x60]*<(head|body)\b|new\s+Blob\s*\([^)]*text/html' "${X[@]}" .

# 7–8. CSP and framing: where each is set (app, framework config, <meta>, reverse proxy) — zero hits on a repo that
#      serves HTML means no policy anywhere; then weak or disabled values; then HTML-serving configs that set neither.
h 7a 'where CSP and framing are set (no hit on an app that serves HTML = no policy)'
rg -n -i --pcre2 'content-security-policy|contentSecurityPolicy|\bhelmet\s*\(|\bcsp\s*[:=(]|SECURE_CSP|\bCSP_\w+\s*=|content_security_policy|x-frame-options|frameguard|frame-ancestors|X_FRAME_OPTIONS|xframe_options|frameOptions|nuxt-security|autoCsp' "${X[@]}" .
h 7b 'weak or disabled policy'
rg -n --pcre2 "'unsafe-(inline|eval|hashes)'|script-src[^;\n]*?\s(\*|https?:|data:|blob:)(?![^\s;\x22\x27\x60,])|contentSecurityPolicy\s*:\s*false|frameguard\s*:\s*false|xframe_options_exempt|frameOptions\s*\(\s*(\)\s*\.\s*disable|\w+\s*->\s*\w+\.disable)|ALLOW-FROM|reportOnly\s*:\s*true|Content-Security-Policy-Report-Only" "${X[@]}" .
h 7c 'configs that serve HTML and set neither'
comm -23 <(rg -l --pcre2 'try_files[^;]*index\.html|^\s*index\s+index\.html|\bfile_server\b|DocumentRoot|express\.static|useStaticAssets|serveStatic|ServeStaticModule|sendFile\([^)]*index\.html|StaticFiles\(|http\.FileServer' "${X[@]}" . | sort) \
        <(rg -l -i --pcre2 'content-security-policy|contentSecurityPolicy|frame-ancestors|x-frame-options|\bhelmet\s*\(|frameguard' "${X[@]}" . | sort)

# 9. CSRF: is auth cookie-borne at all (no hits → § 9 is N/A); does any CSRF control exist; protection switched off;
#    GETs that mutate; every mutating route; server-rendered POST forms with no token field; then the handlers that
#    READ a cookie — on a hybrid app (bearer everywhere, one path-scoped refresh cookie) they are the whole surface.
#    The GET-that-mutates verb must END a path segment: `:id/cancel` and `logout`, never `cancellations` or `payout-accounts`.
h 9a 'is auth carried by a cookie (no hit = §9 is N/A)'
rg -n --pcre2 'express-session|cookie-session|iron-session|next-auth|@auth/core|lucia|SessionMiddleware|SESSION_ENGINE|session_store|req\.session\b|request\.session\b|withCredentials\s*:\s*true|credentials\s*:\s*[\x22\x27]include|\b(res|reply|response)\.cookie\s*\(|\.setCookie\s*\(|cookies\(\)\.set\s*\(' "${X[@]}" .
h 9b 'files with a CSRF control'
rg -l -i --pcre2 'csrf|xsrf|lusca|CrossOriginProtection|sec-fetch-site|forgery' "${X[@]}" .
h 9c 'protection switched off'
rg -n --pcre2 'csrf_exempt|csrf\s*\(\s*\)\s*\.\s*disable|\.csrf\s*\(\s*(AbstractHttpConfigurer::disable|\w+\s*->\s*\w+\.disable)|skip_before_action\s+:verify_authenticity_token|skip_forgery_protection|protect_from_forgery\s+with:\s*:null_session|validateCsrfTokens\s*\(\s*except|protected\s+\$except|WTF_CSRF_ENABLED\s*=\s*False|WTF_CSRF_CHECK_DEFAULT\s*=\s*False|checkOrigin\s*:\s*false|withNoXsrfProtection' "${X[@]}" .
h 9d 'a GET that changes something'
rg -n -i --pcre2 '(\b(app|router|r|e|api|route|server|fastify)\.get|@(Get|GetMapping|RequestMapping)|Route::get|^\s*get|@(app|router|bp|blueprint)\.(get|route)|\bpath)\s*\(?\s*[\x22\x27]([^\x22\x27]*[/_-])?(delete|remove|destroy|logout|log-?out|sign-?out|approve|reject|cancel|confirm|transfer|pay|refund|unsubscribe|toggle|activate|deactivate|reset|grant|revoke)(?=[/\x22\x27?.]|$)' "${X[@]}" .
h 9e 'mutating routes'
rg -n -i --pcre2 '@(Post|Put|Patch|Delete)(Mapping)?\s*\(|\b(app|router|r|e|api|route|server|fastify)\.(post|put|patch|delete)\s*\(|Route::(post|put|patch|delete)\s*\(|@(app|router|bp|blueprint)\.(post|put|patch|delete)\s*\(|^\s*(post|put|patch|delete)\s+[\x22\x27]' "${X[@]}" .
h 9f 'POST forms with no token field'
comm -23 <(rg -l -i --pcre2 '<form\b[^>]*method=[\x22\x27]?post' "${X[@]}" . | sort) <(rg -l -i --pcre2 'csrf|authenticity_token|_token|xsrf|hidden_tag|form_with|form_for|form_tag|th:action' "${X[@]}" . | sort)
h 9g 'handlers that read a cookie'
rg -n --pcre2 '\b(req|request|ctx)\.cookies\b|@Cookies?\s*\(|\.unsignCookie\s*\(|\bcookies\(\)\.get\s*\(|\$_COOKIE\b|request\.COOKIES|\bgetCookie\s*\(' "${X[@]}" .

# 10. Auth material in web storage, or in a cookie written by script.
h 10 'auth material in web storage or a script-written cookie'
rg -n -i --pcre2 '(local|session)Storage\s*(\.\s*(setItem|getItem)\s*\(|\[|\.\w+\s*=(?!=))[^\n]*(token|jwt|auth|session|bearer|credential|refresh|access)|cacheLocation\s*:\s*[\x22\x27]localstorage|storage\s*:\s*(window\.)?(local|session)Storage|persistSession\s*:\s*true|document\.cookie\s*=[^;\n]*(token|jwt|auth|session)' "${X[@]}" .

# 11. Every cookie write (Fastify's is reply.setCookie) and session-cookie config; then explicit downgrades.
h 11a 'cookie writes and session-cookie config'
rg -n --pcre2 '\b(res|reply|response)\.cookie\s*\(|\.setCookie\s*\(|CookieSerializeOptions|\bhttpOnly\s*:|\bcookies\(\)\.set\s*\(|\bcookies\.set\s*\(|\bset_cookie\s*\(|\bsetcookie\s*\(|\bSetCookie\s*\(|Set-Cookie|\bnew\s+Cookie\s*\(|http\.Cookie\s*\{|ResponseCookie\.from|\bcookies(\.signed|\.encrypted|\.permanent)?\[\s*:|\bcookie\s*:\s*\{|session_store|SESSION_COOKIE_\w+|server\.servlet\.session\.cookie|[\x22\x27](secure|http_only|same_site)[\x22\x27]\s*=>' "${X[@]}" .
h 11b 'explicit downgrades'
rg -n -i --pcre2 '\b(http_?only|secure)\s*[:=]\s*(false|0)\b|same_?site\s*[:=]\s*[\x22\x27:]?none|SESSION_COOKIE_(SECURE|HTTPONLY)\s*=\s*False|CSRF_COOKIE_SECURE\s*=\s*False|cookie\.(secure|http-only)\s*=\s*false|[\x22\x27]secure[\x22\x27]\s*=>\s*(false|env\()' "${X[@]}" .

# 12. What the client bundle carries.
#  a. Public-prefixed vars with a secret-shaped name. .env* is often git-ignored AND still read by the build.
h 12a 'public-prefixed variables with a secret-shaped name'
rg -n --hidden --no-ignore --pcre2 '\b(NEXT_PUBLIC|VITE|REACT_APP|NUXT_PUBLIC|NUXT_ENV|PUBLIC|EXPO_PUBLIC|GATSBY|VUE_APP|STORYBOOK)_\w*(SECRET|PRIVATE|SERVICE_?ROLE|SERVICE_?KEY|ADMIN|PASSWORD|PASSWD|TOKEN|ACCESS_?KEY|DATABASE_URL|DB_|WEBHOOK|SIGNING|CLIENT_SECRET)\w*' "${X[@]}" .
#  b. Build config that inlines non-public env or widens the public prefix.
h 12b 'build config that inlines private env'
rg -n --pcre2 'envPrefix\s*:|[\x22\x27]process\.env[\x22\x27]\s*:|:\s*process\.env\s*[,}]|\b(DefinePlugin|EnvironmentPlugin)\b|^\s*env\s*:\s*\{|runtimeConfig\s*:' -g '*.config.*' -g '**/environments/*.ts' -g '!**/node_modules/**' .
#  c. Server-only modules imported by client code: Next.js marks it 'use client'; a Vite SPA ships its whole src/, so
#     look there for the server workspace's package or source, and for process.env (undefined unless `define` inlines it).
h 12c 'server modules in '\''use client'\'' files'
rg -l -0 --pcre2 '^\s*[\x22\x27]use client[\x22\x27]' "${X[@]}" . | xargs -0 -r rg -Hn --pcre2 'from\s+[\x22\x27][^\x22\x27]*(/server\b|/db\b|prisma|firebase-admin|supabase-admin|service-?role|/admin\b)|SERVICE_?ROLE'
h 12c-vite 'server modules in a Vite app'
rg --files . -g 'vite.config.*' -g '!**/node_modules/**' | xargs -r -n1 dirname | sort -u | while IFS= read -r d; do [ -d "$d/src" ] && \
  rg -Hn --pcre2 'from\s+[\x22\x27](@[\w-]+/(api|server|backend|db)\b|(\.\./)+(apps/)?(api|server|backend)/src/)|\bprocess\.env\.\w+' "${X[@]}" "$d/src"; done
#  d. The proof — secret prefixes in the built output, at any depth. Needs a production build: on a read-only target,
#     build in a throwaway worktree (`git worktree add <tmp> HEAD`, install, build) or read CI's build artifact.
#     "No files were searched" here means no build output — blocked, not clean.
B=(-uu -g '**/dist/**' -g '**/build/**' -g '**/out/**' -g '**/.next/static/**' -g '**/.output/public/**' -g '!**/node_modules/**')
h 12d 'secret prefixes in the built output'
[ -n "$(command rg --files "${B[@]}" . 2>/dev/null | head -1)" ] || echo "NOT-RUN: $_g (no build output here: build in a throwaway worktree or read CI's artifact)"
rg -n --pcre2 '\b(sk_live_|rk_live_|sk-ant-|sk-proj-|AKIA[0-9A-Z]{16}|ghp_|github_pat_|xox[baprs]-|service_role|-----BEGIN [A-Z ]*PRIVATE KEY)' "${B[@]}" .

# 13. Source maps: (a) a production config that emits them, (b) maps actually present in the build output.
h 13a 'config that emits source maps'
rg -n --hidden --pcre2 'productionBrowserSourceMaps\s*:\s*true|\bsourcemap\s*:\s*(true|[\x22\x27](inline|hidden)[\x22\x27]|\{[^}]*client\s*:\s*true)|devtool\s*:\s*[\x22\x27][\w-]*source-map|GENERATE_SOURCEMAP\s*=\s*true|[\x22\x27]sourceMap[\x22\x27]\s*:\s*(true|\{)' "${X[@]}" -g '!**/tsconfig*.json' .
h 13b 'maps in the built output'
[ -n "$(command rg --files "${B[@]}" . 2>/dev/null | head -1)" ] || echo "NOT-RUN: $_g (no build output here: build in a throwaway worktree or read CI's artifact)"
rg -l 'sourceMappingURL=' "${B[@]}" .; rg --files "${B[@]}" . | rg '\.map$'

# 14. Cross-origin <script> / stylesheet with no integrity attribute (multi-line tags); scripts injected at runtime;
#     then tag managers, pixels and "custom head code" settings — whatever a runtime injector loads or writes.
h 14a 'cross-origin script or stylesheet with no integrity'
rg -nU --pcre2 '<[sS]cript\b(?:(?!integrity)[^>])*\bsrc=[\x22\x27]?(https?:)?//(?:(?!integrity)[^>])*>|<link\b(?=[^>]*stylesheet)(?:(?!integrity)[^>])*\bhref=[\x22\x27]?(https?:)?//(?:(?!integrity)[^>])*>' "${X[@]}" .
h 14b 'scripts injected at runtime'
rg -n --pcre2 'createElement\s*\(\s*[\x22\x27]script[\x22\x27]' "${X[@]}" .
h 14c 'tag managers, pixels, custom head code'
rg -n -i --pcre2 'googletagmanager\.com|\bgtm\.js|\bgtag\s*\(|\bfbq\s*\(|connect\.facebook\.net|static\.hotjar\.com|clarity\.ms/tag|cdn\.segment\.com|snap\.licdn\.com|analytics\.tiktok\.com|\b(custom|extra|additional)_?(head(er)?|body|footer)?_?(code|scripts?|snippets?)\b' "${X[@]}" .

# 15. New-window links with no rel (multi-line tags), and window.open with no noopener (balanced parens, multi-line calls).
h 15a 'new-window links with no rel'
rg -nU --pcre2 '<a\b(?:(?!\brel=)[^>])*\btarget=\{?[\x22\x27]_blank[\x22\x27]\}?(?:(?!\brel=)[^>])*>' "${X[@]}" .
h 15b 'window.open with no noopener'
rg -nU --pcre2 '\bwindow\.open\s*\((?!(?:[^()]|\([^()]*\))*noopener)' "${X[@]}" .

# 16. Client-side authorization gates — map each to the API call it guards (§ 16 has the shortcut for large counts).
h 16 'client-side authorization gates'
rg -n --pcre2 '\b(canActivate|canMatch|CanActivateFn|beforeEach|beforeEnter|beforeLoad|ProtectedRoute|PrivateRoute|RequireAuth|AuthGuard|withAuth|isAdmin|hasRole|hasPermission|hasAuthority|usePermissions?|useAbility|v-can|v-permission)\b|<Can\b' "${X[@]}" .
} | awk '/^rg [A-Za-z0-9]+ exit [01]$/{next} /^== /{if(t!="")z=z" "id; t=$0; id=$2; next} $0==""&&t!=""{next} {if(t!=""){print "\n" t; t=""} print} END{if(t!="")z=z" "id; print "\nRan, no hits:" (z==""?" none":z)}'
