---
name: critical-path-scan
description: "Use when a page is slow to show or jumps while loading, or when asked to review the page head, tag managers, chat widgets, banners and embeds: what blocks the first paint, and what pushes content down after it."
kind: skill
pack: frontend
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: critical-path-scan

Between the first byte and the first paint the browser does what the document tells it. This page owns `/bundle-perf` rows L2 (§1), I3 (§2) and X1b (§3).

## Run

1. Read the document shell whole (`index.html`, `app/layout.*`, `_document`, `root.*`, `app.html`, `nuxt.config`), every script the app adds, and everything drawn above the page content.
2. With a shell: `bash scripts/critical-path-scan.sh <repo-root>` from this skill's folder. Without one, search each § for its words; the row reads `checked (manual)`.
3. On a built app read the final `index.html` once: a plugin or the edge may add tags the source never shows.

A hit is a fault when a real page loads it first, it is really in the way (below), and nothing already reserves the space or delays the tag. Fonts are `font-optimization`'s, unsized pictures `image-optimization` §3, the main picture `lcp-audit`'s,
bytes `bundle-analyze`'s, consent as a privacy question security's.

## Classes

### 1. The head blocks the first paint
Words: `<script src=` with no `async`, `defer` or `type="module"`; a stylesheet or `@import` from another address; `beforeInteractive`. Safe: a tiny inline script that sets theme or language, small CSS from the same address, `media="print"`, an `@import`
the bundler inlines. Fix: `defer`, self-host, `afterInteractive`. Medium; high for a script from another address. Proof: V147.

### 2. A third party on the critical path
Words: `googletagmanager`, `fbq`, `intercom`, `crisp`, `hotjar`, `createElement('script')`, `useScript(`. When does it run: in the head, on mount, after consent, when idle, on a click? `async` does not block the paint, it still takes the main
thread. A leftover anti-flicker snippet (`async-hide`) hides the page and is always a fault. Fix: after consent, on idle, `lazyOnload`, a picture that loads the widget when clicked. Medium; high when removing it moves the median beyond the noise. Proof: V148.

### 3. Something arrives late and pushes the page
Words: `<…Banner`, `Consent`, `fallback={null}`, `ssr: false` with no `loading`, `<ClientOnly>`, `<iframe`, an ad slot. It comes after a request, a lazy file or a consent answer; it is above or among the content; it is in the flow (`sticky` is, `fixed` is not). Safe: drawn with the first
paint, below the screen, or within half a second of the user's own press. Fix: hold its height, or show it as an overlay. Medium; high when field CLS is over 0.1. Proof: V149.

## Lighthouse ids by version

Lighthouse 12.6.1 (inside `@lhci/cli` 0.15.1) has both sets; 13 has only the `-insight` ones. Print the version and use what it ships.

| § | 12.6.1 | 13 |
|---|---|---|
| 1 | `render-blocking-resources`, `render-blocking-insight` | `render-blocking-insight` |
| 2 | `third-party-summary`, `third-parties-insight`, `third-party-facades` | `third-parties-insight` |
| 3 | `cumulative-layout-shift`, `layout-shifts`, `cls-culprits-insight` | the same |

## Proof and report

Production build only, phone and desktop, median of five; a change inside the noise is `NO-CHANGE`. V147-V149 are in `proof-oracles.md`; what looks wrong and is not, `precedents/performance.md` § 83-90. Field: web-vitals `largestShiftTarget`, `elementRenderDelay`.

One line per site, opening with its own `path:line`: the §, the page, what waits or moves, the proof, the fix. Not measured: `Unconfirmed`, with the run that settles it. Close with the three classes: `checked (k hits → m)`, `checked (manual)`,
`N/A (<why>)`, `NOT-RUN (<why>)` or `Live, unreviewed (n hits)`.

Never fix by hiding: a higher CLS limit, `content-visibility` on the moving band, consent removed.
