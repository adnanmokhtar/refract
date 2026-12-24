# Precedents: SEO (what a crawler that runs no JavaScript receives)

The verifier opens this for a technical-SEO candidate ([`refute-before-report.md`](../refute-before-report.md) § 4). Proofs:
[`proof-oracles.md`](../proof-oracles.md) § SEO. A match clears the candidate when shown with a `file:line` or a `seo-head.py` row; the **Flips** evidence
brings it back. Numbers are stable. UI: [`ui.md`](ui.md).

## The claim, restated

> On **[a route and its class: indexable, public but not to rank, behind login]**, the **server HTML of a production build** carries **[no title, one title on N
> routes, a canonical with `?utm_source=`, a `noindex`, an empty body]** from **[file:line]**, so a crawler **[indexes the wrong URL / drops the page / shows no card]**.

The `seo-head.py` row on a production build is the proof. No build: Unconfirmed, with the command. Read the layout, the SEO wrapper and the host's headers first.

## Do not post

1. **Lines the diff did not touch.** 2. **A class outside its route class** (Open Graph on a page behind login). 3. **Page speed as ranking.** 4. **Headings and `alt` as accessibility.**
5. **AI-crawler directives** (`llms.txt`): nobody must obey them. 6. **One wrapper or layout default** is one finding with N routes.

## Titles, canonicals, cards

7. **A title outside 50 to 60 characters** is guidance. 8. **A duplicate between a layout and the page that overrides it** is fine. Flips: two indexable routes print the same.
9. **A self canonical** is expected. 10. **A relative canonical** is fine when the server HTML shows it absolute. 11. **A print view pointing at its article** is meant. 12. **Slash, `www`, `http` variants** are one finding at most.

## Structured data and indexation

13. **Leftover FAQ, How-to, `SearchAction` markup** is dead weight, never a fault or a proposal. 14. **`Organization` on every page** is fine.
15. **`noindex` on staging, login, thank-you, filter pages** is right. Flips: production carries it on a page meant to rank. 16. **`Disallow` of `/api/`, `/admin/`** is right; of asset folders is not. 17. **`X-Robots-Tag: noindex` on a login segment** is right.

## Rendering and links

18. **An app behind login** has nothing to rank. 19. **A stray `index.html` in Next or Nuxt** is never served. 20. **`router.back()`** is no crawler link. 21. **A card with a real link inside** passes.

## Versions and Google's rules

22. **Next fails the build on a relative metadata URL with no `metadataBase`.** 23. **Next streams metadata into `<body>` for agents it does not list:** settle with URL Inspection.
24. **React 19 `<title>` takes one string:** `<title>Results {n}</title>` is two. 25. **FAQ, How-to and the sitelinks search box** are no longer in Google's search gallery.
26. **A `noindex` in the first HTML may stop rendering,** so removing it by script is no fix. 27. **A page in `Disallow` is never read,** so its `noindex` is not either.
28. **A sitemap** holds 50,000 URLs or 50 MB, absolute; `priority` and `changefreq` are ignored.
29. **hreflang:** valid language and region codes, full URLs, each version listing itself and all others, or the set is ignored. Read the module's config field.

## Do not dismiss with

"Google renders JavaScript" (social scrapers and many crawlers do not) · "the tab title is right" (what does the server send?) · "the canonical is set" (from the request URL?) ·
"it is only staging" (is the gate right in production?) · "we submitted the sitemap" (does a sampled URL answer 200?).
