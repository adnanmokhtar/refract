# Proof oracles: frontend, loading a page (LCP, layout shift, blocking)

Read [`../proof-oracles.md`](../proof-oracles.md) first: the rules every proof follows.

Measure a **production build** (`vite preview`, `next start`, the deployed site), never a dev server, on mobile (Lighthouse default throttling) **and** desktop. INP is a field number: lab INP and Total Blocking Time only stand in for it. For a cost claim read [`timing.md`](timing.md).

## Oracles

- **Lighthouse median** (V48–V51, V147, V149): A Lighthouse audit id (the `*-insight` id when the version has it) passes on the median of 5 runs, mobile and desktop
- **Trace insight** (V49–V51): A DevTools performance insight no longer names the element, request or script
- **Field attribution** (V49–V51): The web-vitals attribution build no longer attributes the metric to the element or sub-part
- **Layout-shift observer** (V149, V50): No `layout-shift` entry (excluding `hadRecentInput`) of 0.01 or more has the candidate's node in `sources`, and session-window CLS ≤ 0.1, across load, consent accept/reject and a two-viewport scroll

## Lighthouse median

`lighthouse-ci` (frontend pack) on the production build: `numberOfRuns: 5`, assertions with
`aggregationMethod: "median-run"`, mobile and desktop. **Read the Lighthouse version before choosing
an id.** `@lhci/cli` 0.15.1 (still the latest release) bundles Lighthouse 12.6.1, where both the
Lighthouse 12 audit ids and the `*-insight` audits exist. Lighthouse 13 (13.5.0, 2026-09-18) removed
`render-blocking-resources`, `third-party-summary`, `third-party-facades`, `legacy-javascript`,
`lcp-lazy-loaded`, `largest-contentful-paint-element`, `duplicated-javascript`, `dom-size` and
`font-display`, so a standalone `npx lighthouse` 13 run has only the insight ids. Assert on the
insight id when the version has both (it survives the upgrade), and print the version and the id
beside the result.

| Area | Lighthouse 12 id | Lighthouse 13 id (also present in 12.6.1) |
|---|---|---|
| Render-blocking requests | `render-blocking-resources` | `render-blocking-insight` |
| Third parties | `third-party-summary` | `third-parties-insight` |
| Legacy JavaScript | `legacy-javascript` | `legacy-javascript-insight` |
| Duplicated JavaScript | `duplicated-javascript` | `duplicated-javascript-insight` |
| LCP request discovery | `lcp-lazy-loaded`, `prioritize-lcp-image` | `lcp-discovery-insight` |
| Layout-shift culprits | `layout-shifts` (kept in 13) | `cls-culprits-insight` |
| DOM size · font display | `dom-size` · `font-display` | `dom-size-insight` · `font-display-insight` |
| Third-party facades | `third-party-facades` | no named successor |
| Metrics | `largest-contentful-paint`, `total-blocking-time`, `cumulative-layout-shift` | unchanged |

The pairing in each row is by area: that an insight covers exactly what the removed audit covered is
not verified. `largest-contentful-paint-element` names the element and carries no pass/fail, so it is
not asserted: read the element from § Trace insight or `lcp-breakdown-insight` (`lcp-phases-insight`
in Lighthouse 12).

```json
{ "ci": { "collect": { "numberOfRuns": 5, "startServerCommand": "npm run start", "url": ["http://localhost:3000/"] },
  "assert": { "assertions": {
    "lcp-discovery-insight": ["error", { "minScore": 1 }],
    "largest-contentful-paint": ["error", { "maxNumericValue": "<the route's budget, ms>", "aggregationMethod": "median-run" }] } } } }
```

The placeholder becomes a number from `ai/runtime/perf-budgets.md`; with no budget, declaring one is
the first finding.

Measure the band before reading a delta: three re-runs of the unchanged build, each a 5-run median;
a delta inside the spread is `NO-CHANGE`, and base and head are interleaved on one machine (§ Noise
band rules for timing oracles). One Lighthouse run (±5–10 points) is not evidence.

## Render-blocking list

Chromium, production build, after load:

```ts
const blocking = await page.evaluate(() => performance.getEntriesByType('resource')
  .filter((e: any) => e.renderBlockingStatus === 'blocking')
  .map((e: any) => ({ url: e.name, bytes: e.transferSize, end: Math.round(e.responseEnd) })));
// fails first: the candidate URL is listed; green: it is gone. Lab cost: LH 12 `render-blocking-resources`
// (maxLength: 0) / LH 13 `render-blocking-insight`; field: web-vitals onLCP attribution `elementRenderDelay`.
```

`renderBlockingStatus` exists in Chromium and is not Baseline: on another engine the list is empty, which proves nothing.

## Third-party ablation

Measure the band first (three re-runs of the unchanged build, each a 5-run median). Then interleave
5 runs with `await page.route(/googletagmanager|hotjar|intercom|…/, (r) => r.abort())` and 5 without,
on the mobile profile. A delta inside the band is `NO-CHANGE`. Localise with
`new PerformanceObserver((l) => …).observe({ type: 'long-animation-frame', buffered: true })`, grouping
each entry's `scripts[]` by the host of `sourceURL` and summing `duration` and
`forcedStyleAndLayoutDuration` (`PerformanceScriptTiming` is not Baseline either). Lab: LH 12
`third-party-summary` / LH 13 `third-parties-insight`.

## Layout-shift observer

```ts
await page.addInitScript(() => { (window as any).__ls = []; new PerformanceObserver((l) => { for (const e of l.getEntries() as any[])
  if (!e.hadRecentInput) (window as any).__ls.push({ v: e.value, t: e.startTime,
    src: e.sources.map((s: any) => ({ node: s.node?.outerHTML?.slice(0, 120), prev: s.previousRect.toJSON(), cur: s.currentRect.toJSON() })) }); })
  .observe({ type: 'layout-shift', buffered: true }); });
// load the route on a production build; accept, then (fresh context) reject consent with its own buttons;
// scroll two viewports; wait 5 s. CLS = the largest session window (gaps < 1 s, window ≤ 5 s) of summed values.
// Fails first: one shift ≥ 0.01 names the candidate node, or session CLS > 0.1. Field: web-vitals 6.2.3 onCLS
// attribution `largestShiftTarget`, `largestShiftValue`, `loadState`. Lab: `layout-shifts`, `cls-culprits-insight`.
```

## Class variants

### V49. LCP resource: Lighthouse median, trace insight, field attribution

- the element: `<img>`; `<picture>` / `srcset` (preload with `imagesrcset`); a CSS background; `<video poster>`; text blocked by a web font
- how it arrives: client-rendered; mounted behind a gate; the first carousel slide; a framework image component without its priority flag
- the viewport: a different LCP element on mobile and on desktop

### V50. Layout shift: Lighthouse median, field attribution

- an unsized `<img>`; `fill` without a sized parent; embeds; ad slots; a banner inserted above content; a skeleton of the wrong height; a font swap; infinite scroll inserting above the viewport; `content-visibility` without an intrinsic size

### V147. Render-blocking head: render-blocking list, Lighthouse median

- **Proof**: After load, `performance.getEntriesByType('resource')` has no entry with `renderBlockingStatus === 'blocking'` for the candidate URL (Chromium)
- a sync `<script src>` in `index.html`, `_document`, `app/layout`, `root.tsx`, `src/app.html`, Angular `index.html`, a Nuxt `app.head.script` entry
- a cross-origin stylesheet in either attribute order; a CSS `@import` of a URL; a raw-served `@import` chain; a first-party `beforeInteractive` script; a tag a build plugin or edge rule adds to the emitted shell

### V148. Third party on the critical path: third-party ablation

- **Proof**: Aborting the vendor host moves the 5-run median LCP or TBT outside the measured band; LoAF `scripts[].sourceURL` grouped by host names it
- a tag manager in the head; a pixel or tag manager injected from a mount effect; a sync consent stub; a leftover anti-flicker (`async-hide`) snippet
- `next/script` `beforeInteractive` with a vendor src; `@nuxt/scripts` `useScript` with no trigger; a chat widget loaded eagerly instead of behind a facade

### V149. Late-inserted layout shift: layout-shift observer (extends V50)

- a data-driven warning band in a `sticky` stack; a consent bar in flow; `Suspense fallback={null}` above the fold; `<ClientOnly>` with no sized `#fallback`
- `dynamic(…, { ssr: false })` with no `loading`; Angular `@defer` with no `@placeholder`; an unsized iframe or ad slot; a skeleton of the wrong height
