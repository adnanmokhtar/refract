#!/usr/bin/env bash
# seo-audit.sh: the searches of seo-audit, one group per shape. Group N feeds class N of the page. The proof is scripts/seo-head.py on a production build.
# Usage: seo-audit.sh [repo-root] [--only=<group prefix>] [--max=<lines per group, default 60>]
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
WORK="$(mktemp -d "${TMPDIR:-/tmp}/seo-audit.XXXXXX")" || exit 2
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
ROOTS=( $(rg -l --pcre2 '"(?:react|vue|svelte|@angular/core|solid-js|preact|next|nuxt|astro|react-router)"\s*:' -g '**/package.json' -g '!**/node_modules/**' . | xargs -n1 dirname | sort -u) ); [ ${#ROOTS[@]} -eq 0 ] && ROOTS=(.)
X=(-g '!**/node_modules/**' -g '!**/{dist,build,out,.next,.nuxt,.output,.svelte-kit,.angular,.astro,.vercel,coverage,storybook-static}/**'
   -g '!**/{test,tests,__tests__,__mocks__,mocks,e2e,fixtures,__fixtures__,playwright,cypress,msw}/**' -g '!**/*.{test,spec,stories,story,e2e,mock,mocks}.*'
   -g '!**/*.{test-data,fixture,fixtures}.*' -g '!**/{locales,locale,i18n,translations,docs,generated,__generated__}/**' -g '!**/*.min.*')
J=(-g '*.{js,jsx,ts,tsx,mjs,cjs,vue,svelte,astro,html}'); C=(-g '*.{js,jsx,ts,tsx,mjs,cjs,vue,svelte,astro,html,json,toml,yml,yaml,conf}' -g '_headers' -g '!**/package-lock.json')
NC=(rg -v --pcre2 '^[^:]+:\d+:\s*(?://|/\*|\*(?:\s|/|$)|\{/\*|<!--)')   # drops comment-only lines
PR=(\( -name node_modules -o -name .next -o -name .nuxt -o -name .output -o -name dist -o -name build -o -name .svelte-kit -o -name .angular \) -prune -o)
B='\{(?:[^{}]|\{[^{}]*\})*\}'   # one JSX expression, one nesting level
META='export\s+(?:const\s+metadata\b|(?:async\s+)?function\s+generateMetadata\b)|\buse(?:Server)?SeoMeta\(|\buseHead\(|\bdefinePageMeta\(\s*\{[^)]*\btitle\b|<svelte:head>|<(?:Helmet|Head|NextSeo|Seo|SEO|title)\b|export\s+(?:const|(?:async\s+)?function)\s+meta\b|\.setTitle\(|\bmeta\.(?:updateTag|addTag|addTags)\('
T="$WORK"
RT=$(rg -l --pcre2 'createBrowserRouter|createHashRouter|createMemoryRouter|<Routes\b|\bcreateRouter\(|provideRouter\(|RouterModule\.forRoot\(' "${J[@]}" "${X[@]}" "${ROOTS[@]}" | paste -sd' ' -)
FS=$(rg -l --pcre2 '"(?:next|nuxt|@sveltejs/kit|astro|@remix-run/\w+|@react-router/dev|@tanstack/react-start|vike|vite-plugin-ssr|vite-ssg|@analogjs/platform)"\s*:' -g '**/package.json' -g '!**/node_modules/**' "${ROOTS[@]}")
{ if [ -n "$RT" ] && [ -z "$FS" ]; then : > "$T/pages"; echo "0b router-table SPA: route table in $RT — take the routes (and their class) from routing-scan grep 0b; 1a waits on §8"
  echo "0b script-set heads (never in the server HTML): $(rg -l --pcre2 '\bdocument\.title\s*=|<(?:Helmet|title)\b|\buseHead\(' "${J[@]}" "${X[@]}" "${ROOTS[@]}" | wc -l | tr -d ' ') files"
else for r in "${ROOTS[@]}"; do find "$r" "${PR[@]}" -type f \( \( -path '*/app/*' -name 'page.[jt]s*' \) -o \( -path '*/app/routes/*' -name '*.[jt]sx' \) -o -name '+page.svelte' -o \( -path '*/pages/*' ! -path '*/pages/api/*' ! -path '*/components/*' ! -name '_*' \( -name '*.vue' -o -name '*.[jt]sx' -o -name '*.astro' -o -name '*.md' -o -name '*.mdx' \) \) \) ! -name '*.test.*' ! -name '*.spec.*' ! -name '*.stories.*' ! -name '*.test-data.*' -print; done | sort > "$T/pages"; echo "0b route files: $(wc -l < "$T/pages" | tr -d ' ') ($(grep -c '\[' "$T/pages") dynamic)"; fi
} > "$WORK/0b.txt" 2>/dev/null
W=$(rg -o --no-filename --pcre2 'export\s+(?:default\s+)?(?:const|(?:async\s+)?function)\s+\K(?:use|with)\w*(?:Seo|SEO|Head|Meta)(?:Tags?|Data|Info)?\b' "${J[@]}" "${X[@]}" "${ROOTS[@]}" | sort -u | paste -sd'|' -); [ -n "$W" ] && META="$META|\\b(?:$W)\\("; :
for r in "${ROOTS[@]}"; do find "$r" "${PR[@]}" -type f \( -name 'robots.txt' -o -name 'robots.[jt]s' -o -name 'sitemap*.xml' -o -name 'sitemap.[jt]s' -o -name 'sitemap.xml.[jt]s' -o -name 'next-sitemap.config.*' -o -path '*sitemap*/+server.[jt]s' -o -path '*robots.txt/+server.[jt]s' \) -print; done | sort > "$T/crawl"

if g 0a 'frameworks, rendering and SEO libraries'; then {
rg -n --no-heading --pcre2 '"(?:next|nuxt|@sveltejs/kit|astro|@angular/(?:core|ssr|platform-server)|@nguniversal/express-engine|react-router|@remix-run/react|@tanstack/react-router|react|vue|react-helmet-async|react-helmet|next-seo|next-sitemap|@nuxtjs/(?:seo|sitemap|robots|i18n|schema-org)|nuxt-schema-org|@astrojs/sitemap|astro-seo|schema-dts|vike|vite-plugin-ssr|vite-ssg|react-snap|@prerenderer/[\w-]+|@unhead/\w+)"\s*:' -g '**/package.json' -g '!**/node_modules/**' "${ROOTS[@]}"
} > "$O" 2> "$E"; show; fi

if g 0b 'routes'; then {
cat "$WORK/0b.txt"
} > "$O" 2> "$E"; show; fi

if g 0c 'the project'\''s own SEO wrappers'; then {
echo "0c project SEO wrappers: ${W:-none}"
} > "$O" 2> "$E"; show; fi

if g 0d 'an edge rule that serves crawlers another head'; then {
rg -n -i --pcre2 '\b(?:facebookexternalhit|facebot|twitterbot|slackbot|linkedinbot|telegrambot|discordbot|googlebot|bingbot|pinterestbot|embedly)\b' -g '*.{conf,yaml,yml,toml,json,lua,vcl,js,mjs,cjs,ts}' -g 'Caddyfile*' -g '*nginx*' -g '_redirects' -g '!**/node_modules/**' -g '!**/{dist,build,coverage,test,tests,__tests__,e2e,src,app,locales,i18n}/**' -g '!**/*.{test,spec}.*' . | sed 's/^/0d crawler head served by the edge: /'
} > "$O" 2> "$E"; show; fi

if g 1a 'pages with no title or description of their own (the layout'\''s applies: read it)'; then {
tr '\n' '\0' < "$T/pages" | xargs -0 -r rg --files-without-match --pcre2 "$META" | sed 's/^/1a /'
} > "$O" 2> "$E"; show; fi

if g 1b 'one title in two or more files'; then {
rg -l --pcre2 "$META" "${J[@]}" "${X[@]}" "${ROOTS[@]}" | tr '\n' '\0' | xargs -0 -r rg -o -H --no-line-number --pcre2 '(?:\btitle\s*:\s*|<title>\s*)["\x27]([^"\x27<>{}$]{3,90})["\x27]|<title>([^<{]{3,90})</title>' -r '$1$2' | sort -u | awk -F: '{v=substr($0,length($1)+2); n[v]++; f[v]=f[v]" "$1} END {for (v in n) if (n[v]>1) print "1b", n[v]" files: \""v"\" —"f[v]}'
} > "$O" 2> "$E"; show; fi

if g 1c 'a React <title> made of two children'; then {
rg -n --pcre2 "<title>(?=(?:[^<{]|$B)*?[^\s<{}])(?=(?:[^<{]|$B)*?\{)(?:[^<{]|$B)*</title>" -g '*.{jsx,tsx}' "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | sed 's/^/1c /'
} > "$O" 2> "$E"; show; fi

if g 2a 'canonicals declared'; then {
rg -n -U --pcre2 'rel\s*[:=]\s*["\x27]canonical["\x27]|\balternates\s*:\s*\{[^}]*?\bcanonical\s*:|<\w*(?:Seo|SEO|Meta|Head)\b[^>]*?\bcanonical\s*=\s*["\x27{]|setAttribute\(\s*["\x27]rel["\x27]\s*,\s*["\x27]canonical' "${J[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | sed 's/^/2a /'
} > "$O" 2> "$E"; show; fi

if g 2b 'a relative canonical'; then {
rg -n --pcre2 '\bcanonical\s*:\s*["\x27`]/(?!/)|rel\s*=\s*["\x27]canonical["\x27][^>]*\bhref\s*=\s*["\x27]/(?!/)' "${J[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | sed 's/^/2b /'; rg -l '\bmetadataBase\b' "${J[@]}" "${X[@]}" "${ROOTS[@]}" | sed 's/^/2b metadataBase: /'
} > "$O" 2> "$E"; show; fi

if g 2c 'a canonical built from the live URL'; then {
rg -n --pcre2 '(?:canonical|og:url|ogUrl)\b[^\n]{0,100}\b(?:location\.href|window\.location|router\.asPath|route\.fullPath|\$route\.fullPath|useRequestURL\(\)(?:\.href)?|req(?:uest)?\.url|url\.href|this\.router\.url|document\.URL)\b' "${J[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | sed 's/^/2c /'
} > "$O" 2> "$E"; show; fi

if g 3a 'a relative social image'; then {
rg -n --pcre2 '(?:og|twitter):image["\x27]?\s*,?\s*(?:content\s*[:=]\s*)?["\x27`]/(?!/)|(?:og|twitter)Image\s*:\s*["\x27`]/(?!/)|\bimages\s*:\s*\[?\s*(?:\{\s*url\s*:\s*)?["\x27`]/(?!/)' "${J[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | sed 's/^/3a /'
} > "$O" 2> "$E"; show; fi

if g 3b 'social tags in the repo'; then {
echo "3b og files: $(rg -l --pcre2 'og:(?:title|image)|\bopenGraph\s*:|\bog(?:Title|Image)\s*:' "${J[@]}" "${X[@]}" "${ROOTS[@]}" | wc -l | tr -d ' ') · twitter-card files: $(rg -l --pcre2 'twitter:card|\btwitterCard\s*:|\btwitter\s*:\s*\{' "${J[@]}" "${X[@]}" "${ROOTS[@]}" | wc -l | tr -d ' ')"
} > "$O" 2> "$E"; show; fi

if g 4a 'structured data'; then {
rg -n --pcre2 'application/ld\+json|\buseSchemaOrg\(|\bdefine(?:WebPage|WebSite|Organization|Product|Article|BreadcrumbList|LocalBusiness)\(|<JsonLd\b|\bjsonLd\b' "${J[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | sed 's/^/4a /'
} > "$O" 2> "$E"; show; fi

if g 4b 'structured data written raw into a script'; then {
rg -n --pcre2 'dangerouslySetInnerHTML\s*=\s*\{\{\s*__html\s*:\s*JSON\.stringify\(|v-html\s*=\s*["\x27]JSON\.stringify\(|\{@html\s+JSON\.stringify\(|\binnerHTML\s*=\s*JSON\.stringify\(|\binnerHTML\s*:\s*JSON\.stringify\(' "${J[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | sed 's/^/4b /'
} > "$O" 2> "$E"; show; fi

if g 4c 'types Google no longer shows'; then {
rg -n --pcre2 '["\x27]?@type["\x27]?\s*:\s*["\x27](?:FAQPage|HowTo|ClaimReview|SpecialAnnouncement|Quiz)["\x27]|\bSearchAction\b|\bestimatedSalary\b|\bdefine(?:Question|HowTo|FAQPage)\(' "${J[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | sed 's/^/4c /'
} > "$O" 2> "$E"; show; fi

if g 5a 'noindex and X-Robots-Tag'; then {
rg -n --pcre2 '\bnoindex\b|\bindex\s*:\s*false\b|X-Robots-Tag' "${C[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | sed 's/^/5a /'
} > "$O" 2> "$E"; show; fi

if g 6a 'robots and sitemap files'; then {
sed 's/^/6a /' "$T/crawl"
} > "$O" 2> "$E"; show; fi

if g 5b 'robots.txt that blocks the site or its scripts'; then {
tr '\n' '\0' < "$T/crawl" | xargs -0 -r rg -n -i --pcre2 '^\s*Disallow:\s*/\s*$|^\s*Disallow:\s*/(?:_next|_nuxt|assets|static|build|_app)/|^\s*Disallow:\s*/?\*?\.(?:js|css)\b|\bdisallow\s*:\s*["\x27]/["\x27]' | sed 's/^/5b /'
} > "$O" 2> "$E"; show; fi

if g 5c 'the robots tag changed from script'; then {
rg -n --pcre2 'meta\[name=["\x27]?robots|name\s*=\s*["\x27]robots["\x27][^\n]*(?:setAttribute|\.content\s*=)|\bmeta\.(?:updateTag|removeTag|addTag)\(\s*\{?\s*name\s*:\s*["\x27]robots' "${J[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | sed 's/^/5c /'
} > "$O" 2> "$E"; show; fi

if g 6b 'sitemap and robots from config'; then {
rg -n --pcre2 '@nuxtjs/(?:sitemap|robots|seo)|@astrojs/sitemap|\bsitemap\s*:\s*\{|\brobots\s*:\s*\{|\bsite\s*:\s*\{[^}]*\burl\b' -g '{nuxt,astro,next,vite,svelte}.config.*' "${X[@]}" "${ROOTS[@]}" | sed 's/^/6b /'
} > "$O" 2> "$E"; show; fi

if g 6c 'robots.txt with no Sitemap line'; then {
grep 'robots\.txt$' "$T/crawl" | tr '\n' '\0' | xargs -0 -r rg -i --files-without-match '^\s*Sitemap:' | sed 's/^/6c no Sitemap line: /'
} > "$O" 2> "$E"; show; fi

if g 6d 'a sitemap with relative addresses'; then {
grep '\.xml$' "$T/crawl" | tr '\n' '\0' | xargs -0 -r rg -H -n --pcre2 '<loc>\s*(?!https?://)' | sed 's/^/6d /'
} > "$O" 2> "$E"; show; fi

if g 7a 'hreflang'; then {
rg -n --pcre2 '\bhreflang\b|\balternates\s*:\s*\{[^}]*\blanguages\b|\buseLocaleHead\(|\bx-default\b' "${J[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | sed 's/^/7a /'
} > "$O" 2> "$E"; show; fi

if g 7b 'language codes Google rejects'; then {
rg -n -i --pcre2 '(?:hreflang|\blanguage)\s*[=:]\s*["\x27](?:[a-z]{2,3}_[a-z]{2}|[a-z]{2}-uk)["\x27]' "${J[@]}" -g '*.config.*' "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | sed 's/^/7b /'
} > "$O" 2> "$E"; show; fi

if g 8a 'server rendering switched off'; then {
rg -n --pcre2 '\bssr\s*:\s*false\b|export\s+const\s+ssr\s*=\s*false|export\s+const\s+prerender\s*=\s*false|\brenderMode\s*:\s*RenderMode\.Client\b' "${J[@]}" -g '*.config.*' "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | sed 's/^/8a /'
} > "$O" 2> "$E"; show; fi

if g 8b 'an empty shell'; then {
rg -n --pcre2 '<div\s+id=["\x27](?:root|app|__next)["\x27]\s*>\s*</div>|<app-root>\s*</app-root>' -g 'index.html' "${X[@]}" "${ROOTS[@]}" | sed 's/^/8b /'
} > "$O" 2> "$E"; show; fi

if g 8c 'Next: a client page that loads its content in an effect'; then {
grep -E '/app/.*page\.[jt]sx?$' "$T/pages" | tr '\n' '\0' | xargs -0 -r rg -l --pcre2 '^\s*["\x27]use client["\x27]' | xargs -r rg -l '\buseEffect\(' | xargs -r rg -l --pcre2 '\bfetch\(|\baxios\b|\buseQuery\(|\buseSWR\(' | sed 's/^/8c /'
} > "$O" 2> "$E"; show; fi

if g 8d 'Next: metadata streaming override'; then {
rg -n 'htmlLimitedBots' -g 'next.config.*' "${X[@]}" "${ROOTS[@]}" | sed 's/^/8d /'
} > "$O" 2> "$E"; show; fi

if g 9a 'links that say "click here"'; then {
rg -n -i --pcre2 "<(?:a|Link|NuxtLink|RouterLink|router-link|nuxt-link)\b(?:[^>{]|$B)*>\s*(?:click here|here|read more|more|learn more)\s*</(?:a|Link|NuxtLink|RouterLink|router-link|nuxt-link)>" "${J[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | sed 's/^/9a /'
} > "$O" 2> "$E"; show; fi

if g 9b 'hash routing'; then {
rg -n --pcre2 '\bcreateHashRouter\(|<HashRouter\b|\bcreateWebHashHistory\(|\buseHash\s*:\s*true|\bHashLocationStrategy\b|\bwithHashLocation\(|\bhashRouting\b' "${J[@]}" "${X[@]}" "${ROOTS[@]}" | "${NC[@]}" | sed 's/^/9b /'
} > "$O" 2> "$E"; show; fi
