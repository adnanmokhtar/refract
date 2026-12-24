---
name: seo-audit
description: "Use when asked to audit, review or check SEO, search indexing, page titles, canonicals, social previews, structured data, sitemap or robots on public pages before launch: checks what a crawler really receives. Not for an app behind a login."
kind: skill
pack: frontend
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: seo-audit

A crawler reads the HTML the server sends, not the page you see. A leftover `noindex`, one title on 200 posts or an empty shell never shows in a browser.

## Run

1. **Route class first:** give every route its class (below); it decides what is asked of it.
2. **About 40 files or fewer:** read every page, layout, head wrapper, robots, sitemap and server config whole and put each § question to it.
3. **More, with a shell:** `bash scripts/seo-audit.sh <repo-root>` from this skill's folder. **No shell:** search each § for its words; the row reads `checked (manual)`.
4. **Prove on a production build:** `python3 scripts/seo-head.py --base=http://localhost:3000 --routes=/,/blog/a,/blog/b --expect-index=/,/blog/ --robots`; again with `--ua=facebook` (Next puts metadata in the body for some
   readers); `--html=dist/index.html` for a static build; `--sitemap-sample=20`; `--self-test`. A development server sends other HTML.

A hit is a fault when the route's class asks for it, it is in the server's HTML or headers, and no layout, framework default (Next's `metadataBase`), SEO module or header already answers it.

## Route class decides which classes run

| Class | What it is | Ask |
|---|---|---|
| Indexable | public, linked: home, product, article, category | all nine |
| Public, not meant to rank | thank-you, print, preview, filters | §2 to its parent, §5 (`noindex` is right), §8 |
| Auth-gated | behind sign-in | only: is it reachable by a crawler without `noindex`? else `N/A (auth-gated)` |
| Not a document | robots, sitemap, API | §6 |

An admin page with no sign-in and no `noindex` is public. An empty server body (§8) is reported first: no tag matters until it is fixed.

## Classes

Raise one step on the home page and on a template with many addresses.

### 1. Title and description
Words: `metadata`, `generateMetadata`, `useSeoMeta`, `<title>`, `<Helmet`, `document.title`. A page with none of its own takes the layout's: on a page with an id in its path that is one title for every item. High. Also: the same title on two
pages; two `<title>` tags; a React `<title>` holding text and `{x}` as two children. Safe: a length outside 50-60 letters. Rows: `title-*`, `desc-*`.

### 2. Canonical
Words: `canonical`. Missing, relative with no base, built from the live address (keeps `?utm_`), more than one, in the body, or pointing at another page by mistake. High when it folds a page into another; else medium. Safe: a page naming itself, a print
view naming its article. Rows: `canonical-*`.

### 3. Social preview
Words: `og:`, `openGraph`, `twitter:card`. Missing or relative image on a page people share. A tag set by script reaches no scraper; an edge rule (group 0d) may serve them another head. Medium. Rows with `--ua=facebook`: `og-*`, `twitter-card-missing`.

### 4. Structured data
Words: `application/ld+json`. It describes something the page does not show: high (against the rules). It does not parse: medium. FAQ, How-to and `SearchAction` earn nothing now: a note. `JSON.stringify` written raw into the script is a way in for
an attacker: `xss-scan` (security), or a security row here without that pack. Row: `jsonld-invalid`.

### 5. Blocked, or left open
Words: `noindex`, `index: false`, `X-Robots-Tag`, `Disallow: /`. In the root layout or for the whole site: critical; one template: high. Removing it by script may never be read. A page both `noindex` and disallowed is never read, so the `noindex` is
lost. Safe: staging, sign-in, errors, filters, `/api/`, `/admin/`. Rows: `noindex`, `status`.

### 6. Sitemap and robots.txt
Do the pages with ids appear in the sitemap? Are addresses absolute, 200 and indexable? Does robots.txt block `/_next/`, `/_nuxt/`, `/assets/` (high)? No `Sitemap:` line: low. Rows: `robots-*`, `sitemap-*`.

### 7. hreflang
Words: `hreflang`, `alternates.languages`, `useLocaleHead`. A code like `en_US` or `en-uk`, a relative address, a page missing from its own list, a pair that does not point back: the set is ignored. Medium. `N/A` with one language. Rows: `hreflang-*`.

### 8. Content drawn only in the browser
Words: `ssr: false`, `<div id="root"></div>`, a client page that loads its content in an effect. High; critical for the home page. The fix is how the page renders (`ssr-audit`, `rendering-strategy`), never a tag. Row: `csr-shell`.

### 9. Pages a crawler cannot find
Words: `HashRouter`, `onClick` that navigates (`routing-scan` §1), "click here". A page reached only by a click handler or `#/` is not found. High for hash routes on a public site; low for link words and for no `<h1>` or several. Row: `h1-count`.

## Report

One line per site, opening with its own `path:line`: the §, the route and its class, what the server sent, the proof row, the fix in the metadata tool the project already uses (never a second one). No build to fetch: `Unconfirmed`, with the
`seo-head.py` command. Fixed when the row is gone on every template, language and reader. What looks wrong and is not: `precedents/seo.md`; proofs V180-V188 in `proof-oracles.md`.

Close with all nine classes: `checked (k hits → m)`, `checked (manual)`, `N/A (<why>)`, `NOT-RUN (<why>)` or `Live, unreviewed (n hits)`. Never write "SEO looks fine".

Never: claim content the page does not show, add FAQ markup for a result, or open a page the project means to hide.

Neighbours: `routing-scan` §4 (an unknown address answering 200), `i18n-scan` (language set), `lcp-audit` (speed). `@technical-seo` judges the rows.
