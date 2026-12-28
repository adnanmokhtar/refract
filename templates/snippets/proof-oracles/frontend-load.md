# Proof oracles: frontend, loading a page (LCP, layout shift, blocking)

Read [`../proof-oracles.md`](../proof-oracles.md) first: the rules every proof follows.

Measure a **production build**, never a dev server, on mobile (Lighthouse default throttling) **and** desktop. For a cost claim read [`timing.md`](timing.md).

## Oracles

- **Lighthouse median** (V48–V51, V147, V149): a Lighthouse audit id (the `*-insight` id when the version has it) passes on the median of 5 runs, mobile and desktop
- **Trace insight** (V49–V51) and **Field attribution** (V49–V51): in [`frontend-runtime.md`](frontend-runtime.md)
- **Layout-shift observer** (V149, V50): no `layout-shift` entry (excluding `hadRecentInput`) of 0.01 or more has the candidate's node in `sources`, and session-window CLS ≤ 0.1, across load, consent accept/reject and a two-viewport scroll

## Lighthouse median

`lighthouse-ci` (frontend pack) on the production build: `numberOfRuns: 5`, metric assertions with `aggregationMethod: "median-run"`
and `maxNumericValue` from `ai/runtime/perf-budgets.md`; with no budget, declaring one is the first finding. An insight asserts
`["error", { "minScore": 1 }]`.

**Read the Lighthouse version before choosing an id**, and print the version and id beside the result. `@lhci/cli` 0.15.1 (still the
latest release) bundles Lighthouse 12.6.1, which has both id families. Lighthouse 13 (13.5.0, 2026-09-18) removed the ids of the
middle column except `layout-shifts` and the metrics, so a standalone `npx lighthouse` 13 has only the insights. Assert the insight
id where both exist: it survives the upgrade.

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

Rows are paired by area; that an insight covers exactly what the old audit covered is not verified.
`largest-contentful-paint-element` (removed in 13) only names the element and has no pass or fail: read it from § Trace insight or
`lcp-breakdown-insight` (`lcp-phases-insight` in Lighthouse 12).

The band first: three re-runs of the unchanged build, each a 5-run median; a delta inside the spread is `NO-CHANGE`. Interleave base
and head on one machine (§ Noise band rules for timing oracles). One Lighthouse run (±5–10 points) is not evidence.

## Render-blocking list

After load, `performance.getEntriesByType('resource')` filtered on `renderBlockingStatus === 'blocking'`. **Fails first:** the
candidate URL is listed; green: it is gone. Chromium only (not Baseline): on another engine the list is empty, which proves nothing.
Lab cost: the row above; field: web-vitals `onLCP` attribution `elementRenderDelay`.

## Third-party ablation

Interleave 5 runs with the vendor hosts aborted (`page.route(/googletagmanager|hotjar|intercom|…/, r => r.abort())`) and 5 without,
on the mobile profile; a delta inside the measured band is `NO-CHANGE`. Localise with a buffered `long-animation-frame` observer:
group `scripts[]` by the host of `sourceURL`, sum `duration` and `forcedStyleAndLayoutDuration` (`PerformanceScriptTiming` is not
Baseline either).

## Layout-shift observer

In an init script, before the page's own code, observe `{ type: 'layout-shift', buffered: true }` and keep `value`, `startTime` and
each source's `node.outerHTML`, `previousRect`, `currentRect` where `hadRecentInput` is false. Then load the route, accept consent
with its own button (and reject it in a fresh context), scroll two viewports, wait 5 s. CLS is the largest session window (gaps
< 1 s, window ≤ 5 s) of summed values. **Fails first:** one shift ≥ 0.01 names the candidate node, or CLS > 0.1. Field: web-vitals
6.2.3 `onCLS` attribution `largestShiftTarget`, `largestShiftValue`, `loadState`.

## Class variants

### V49. LCP resource: Lighthouse median, trace insight, field attribution

- the element: `<img>`; `<picture>` / `srcset` (preload with `imagesrcset`); a CSS background; `<video poster>`; text blocked by a web font
- how it arrives: client-rendered; mounted behind a gate; the first carousel slide; a framework image component without its priority flag
- a different LCP element on mobile and on desktop

### V50. Layout shift: Lighthouse median, field attribution

- an unsized `<img>`; `fill` without a sized parent; embeds; ad slots; a banner inserted above content; a skeleton of the wrong height; a font swap; infinite scroll inserting above the viewport; `content-visibility` without an intrinsic size

### V147. Render-blocking head: render-blocking list, Lighthouse median

- **Proof**: after load, no resource entry with `renderBlockingStatus === 'blocking'` for the candidate URL (Chromium)
- a sync `<script src>` in `index.html`, `_document`, `app/layout`, `root.tsx`, `src/app.html`, Angular `index.html`, a Nuxt `app.head.script` entry
- a cross-origin stylesheet in either attribute order; a CSS `@import` of a URL, or a raw-served `@import` chain; a first-party `beforeInteractive` script; a tag a build plugin or edge rule adds to the emitted shell

### V148. Third party on the critical path: third-party ablation

- **Proof**: aborting the vendor host moves the 5-run median LCP or TBT outside the measured band; LoAF `scripts[].sourceURL` grouped by host names it
- a tag manager in the head, or injected from a mount effect; a sync consent stub; a leftover anti-flicker (`async-hide`) snippet
- `next/script` `beforeInteractive` with a vendor src; `@nuxt/scripts` `useScript` with no trigger; a chat widget loaded eagerly instead of behind a facade

### V149. Late-inserted layout shift: layout-shift observer (extends V50)

- a data-driven warning band in a `sticky` stack; a consent bar in flow; `Suspense fallback={null}` above the fold; `<ClientOnly>` with no sized `#fallback`
- `dynamic(…, { ssr: false })` with no `loading`; Angular `@defer` with no `@placeholder`; an unsized iframe or ad slot; a skeleton of the wrong height
