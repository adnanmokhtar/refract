---
name: critical-path-scan
description: "Finds what blocks a page's first paint and what pushes content down after it: the page head, tag managers, chat widgets, consent banners, embeds. For a page that is slow to show or jumps while loading. The main picture: lcp-audit."
kind: skill
pack: frontend
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: critical-path-scan

It owns `/bundle-perf` rows L2 (§1), I3 (§2) and X1b (§3).

Read the document shell whole (`index.html`, `app/layout.*`, `_document`, `root.*`, `app.html`, `nuxt.config`), every script the app adds, and everything drawn above the page content; or `bash scripts/critical-path-scan.sh <repo-root>` from this skill's folder. On a built app read the final `index.html` once: a plugin or the edge may add tags the source never shows.

Fonts are `font-optimization`'s, unsized pictures `image-optimization` §3, the main picture `lcp-audit`'s, bytes `bundle-analyze`'s.

## Classes (the number is the §)

1. **The head blocks the first paint.** Safe: a tiny inline script that sets theme or language, small CSS from the same address, `media="print"`, an `@import` the bundler inlines. Medium; high for a script from another address. V147.
2. **A third party on the critical path,** also one added by script (`createElement('script')`, `useScript(`). `async` does not block the paint, it still takes the main thread. **A leftover anti-flicker snippet (`async-hide`) hides the page and is always a fault.** Fix: after consent, on idle, `lazyOnload`, a picture that loads the widget when clicked. Medium; high when removing it moves the median beyond the noise. V148.
3. **Something arrives late and pushes the page:** after a request, a lazy file or a consent answer; `fallback={null}`, `ssr: false` with no `loading`, `<ClientOnly>`, an iframe or ad slot; in the flow (`sticky` is, `fixed` is not). Safe: drawn with the first paint, below the screen, or within half a second of the user's own press. Fix: hold its height, or show it as an overlay. Medium; high when field CLS is over 0.1. V149.

## Proof and report

Production build only, phone and desktop, median of five; a change inside the noise is `NO-CHANGE`. Lighthouse ids by version: `lighthouse-ci`. Proofs: `proof-oracles.md`; what looks wrong and is not: `precedents/performance.md` § 83-90. Field: web-vitals `largestShiftTarget`, `elementRenderDelay`.

One line per site, opening with its own `path:line`: the §, the page, what waits or moves, the proof, the fix. Not measured: `Unconfirmed`, with the run that settles it. Close with the three classes: `checked (k hits → m)`, `checked (manual)`, `N/A (<why>)`, `NOT-RUN (<why>)` or `Live, unreviewed (n hits)`.

Never fix by hiding: a higher CLS limit, `content-visibility` on the moving band, consent removed.
