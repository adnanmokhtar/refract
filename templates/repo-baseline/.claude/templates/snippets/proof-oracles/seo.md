# Proof oracles: technical SEO

Read [`../proof-oracles.md`](../proof-oracles.md) first: the rules every proof follows.

The proof is the **server HTML of a production build**, fetched the way a crawler that runs no JavaScript fetches it. A browser, a unit test and a lint never see it. Grade a class only on the route classes `seo-audit` gives it; a row with no route class is not graded. Settled questions: [`../precedents/seo.md`](../precedents/seo.md).

## Oracles

- **Server HTML (`seo-head.py`)** (V180–V188): The finding's row (`title-dup`, `canonical-tracking`, `noindex`, `hreflang-not-reciprocal`, …) prints for the route set before the fix and is gone after it, on the same routes
- **Two user agents** (V180, V182): The head is the same under `--ua=googlebot` and `--ua=facebook`; on Next.js, no metadata is streamed into `<body>` for the agent that reads it
- **Robots and sitemap sampling** (V184, V185): `robots.txt` blocks no render asset and names a sitemap; each sitemap is absolute and within the limits, and a sample of its `<loc>` URLs answers 200 with no `noindex`

## Server HTML (`seo-head.py`)

`seo-head.py` ships with `seo-audit` (installed as `.claude/skills/seo-audit/scripts/seo-head.py`): Python 3
standard library, read-only: GET requests only, no file written.

```bash
python3 .claude/skills/seo-audit/scripts/seo-head.py --self-test
python3 .claude/skills/seo-audit/scripts/seo-head.py --base=http://localhost:3000 --routes=/,/blog/a,/blog/b,/en/shoes,/ar/shoes --expect-index=/,/blog/,/en/,/ar/ --robots
python3 .claude/skills/seo-audit/scripts/seo-head.py --html=dist/browser/index.html --expect-index='*'   # a static or prerendered build
```

Fetch a **production** build: `next build && next start`, `nuxi build && node .output/server/index.mjs`,
`vite build && vite preview` (plus the prerender output), `astro build && astro preview`, `ng build` with its
SSR server or the built `index.html`. A dev server's HTML is not what ships. Exit 0 is no finding, 1 is at
least one finding, 2 is a usage, fetch or parse error: never read as clean. `--expect-index` names the route
prefixes meant to rank: a `noindex` there is a finding; elsewhere it is printed as a fact.

The rows, by `seo-audit` class: §1 `title-missing`, `title-multiple`, `title-dup`, `desc-missing`, `desc-dup`,
`meta-in-body` · §2 `canonical-missing`, `canonical-multiple`, `canonical-relative`, `canonical-in-body`,
`canonical-tracking` · §3 `og-missing`, `og-image-relative`, `twitter-card-missing` · §4 `jsonld-invalid` ·
§5 `noindex`, `status` · §6 `robots-disallow-all`, `robots-disallow-assets`, `robots-no-sitemap`,
`sitemap-relative-loc`, `sitemap-over-limit`, `sitemap-loc-bad` · §7 `hreflang-code`, `hreflang-relative`,
`hreflang-self-missing`, `hreflang-x-default-missing`, `hreflang-not-reciprocal` · §8 `csr-shell` ·
§9 `h1-count`. **Candidates** print without changing the exit code and each needs a read:
`jsonld-no-rich-result`, `canonical-elsewhere`, `anchor-generic`, and `meta-in-body` / `canonical-in-body` on a
Next.js page.

**Fails first:** the row prints for the cited route before the fix and is gone after it, on the **same route
set**: every route template, not the one example (list, detail, article, category; every locale for §7).
Google's Rich Results Test and Search Console URL Inspection (the rendered HTML Google stored) are manual rows,
reported `manual-required`.

## Rendered vs server text

`await page.goto(url)`, wait for the route's own content marker (`networkidle` only when the route has none),
then `(await page.locator('body').innerText()).length`, set beside the oracle's `text_chars` column for the same
route. Server text under `--min-text` (200 visible characters by default) while the rendered page shows the
content is `csr-shell`. Report it first: on that route, the §1–§4 and §7 rows grade tags a crawler that runs no
JavaScript never reads, so they wait for the rendering fix (`ssr-audit`, the `rendering-strategy` pattern).

## Two user agents

`--ua=googlebot` (the default) and `--ua=facebook`. Next.js streams `generateMetadata` output into `<body>` for
user agents it does not list as HTML-limited bots and keeps it in `<head>` for those on its `htmlLimitedBots`
list (Next.js docs, *generateMetadata*, 16.3.8, updated 2026-08-25): run both agents and compare.
`meta-in-body` / `canonical-in-body` on a Next page is a candidate settled by URL Inspection. Social scrapers
run no JavaScript, so social cards are graded on the `facebook` run.

## Robots and sitemap sampling

`--robots` fetches `/robots.txt` and up to five sitemaps it names (else `/sitemap.xml`). It checks
`Disallow: /`, a `Disallow` on the asset folders the pages render with (`/_next/`, `/_nuxt/`, `/assets/`), the
`Sitemap:` line, absolute `<loc>` values and the 50,000-URL / 50 MB limit, then fetches a sample of `<loc>` URLs
(`--sitemap-sample=20` by default): each must answer 200 with no `noindex` in the header or the meta. A sitemap
index is checked for its limits, but its children are not sampled: name a child sitemap's routes with
`--routes` to cover them.

## Class variants

### V180. Title and description: server HTML, two user agents (`seo-audit` §1)

- a route file with no metadata of its own inheriting the layout's; one literal title in two metadata files; a project wrapper's fallback description; a React `<title>` with text and an expression as two children
- every route template; both user agents on Next.js (`meta-in-body`)
- pass: one title and one description per indexable route, unique across the route set, in `<head>` for both agents

### V181. Canonical: server HTML (§2)

- a canonical built from the request URL (it keeps `?utm_source=` and every filter); a relative canonical with no `metadataBase` or site URL; two canonicals by two methods; a canonical in `<body>`; trailing-slash, `www` and `http` variants
- pass: one absolute canonical in `<head>`, self-referencing or deliberately elsewhere, with no tracking parameters

### V182. Social cards: server HTML under `--ua=facebook` (§3)

- articles, products and the home page; the layout's default image; a relative `og:image`; a client-only tag on an SPA
- pass: `og:title`, an absolute `og:image` and `twitter:card` in the server HTML of every shareable route

### V183. Structured data: server HTML, Rich Results Test (manual) (§4)

- a block that does not parse (the whole block is ignored); a property the page does not show (`aggregateRating` with no visible rating); a type that does not match the page
- FAQ, How-to and `SearchAction` markup (candidates, Hardening); JSON-LD written with `JSON.stringify` into a raw `<script>` (`xss-scan`, security pack, when installed)
- pass: every block parses, its type matches the page, and every property describes visible content

### V184. Indexable route blocked, or a private route left open: server HTML, robots sampling (§5)

- a layout-level `robots: { index: false }` left from staging; a `noindex` added or removed by script; an `X-Robots-Tag` from a route rule or the host; a `noindex` route that robots.txt also disallows; an admin route with no auth gate and no `noindex`; a non-200 status on an indexable route
- pass: no `noindex` and status 200 on every `--expect-index` route; must-not-rank routes that are server-rendered and reachable carry `noindex` in the first HTML or sit behind an auth wall

### V185. Sitemap and robots.txt: robots and sitemap sampling (§6)

- `Disallow: /`; a `Disallow` on `/_next/`, `/_nuxt/` or `/assets/`; no `Sitemap:` line; a hand-written sitemap that lists only static pages; a relative `<loc>`; over 50,000 URLs or 50 MB; a sampled `<loc>` that answers non-200 or carries `noindex`
- pass: render assets crawlable, a sitemap named and generated from the dynamic routes, every sampled `<loc>` 200 and indexable

### V186. hreflang: server HTML on every locale (§7)

- an invalid code (`en-uk`, `en_US`); a relative URL; a version that omits itself; no `x-default`; a set that is not reciprocal across the fetched locales
- pass: every localized URL lists every version and itself, with absolute URLs and valid codes, plus `x-default`

### V187. Client-only content on a route that must rank: rendered vs server text (§8)

- **Proof**: The server HTML's visible body text agrees with the rendered page's; a route whose content arrives only by script is a client-only shell
- `ssr: false` / `export const ssr = false`; Angular `RenderMode.Client`; a Vite SPA with no prerendering; a Next page that fetches its content in an effect; every indexable route template
- pass: the server HTML carries the content (`text_chars` at or above `--min-text`) and agrees with the rendered text; the fix is a rendering change, never a client-side tag

### V188. Discoverable views and link signals: server HTML (§9)

- hash routing (`#/`); an indexable target reachable only through a click handler (`routing-scan` §1, V125); zero or several `<h1>`; a generic anchor (`click here`, `read more`) as the only link to its target
- pass: History-API routes, a real `<a href>` to every indexable target, exactly one `<h1>` per indexable route
