# Proof oracles: frontend, using a page (INP, re-renders, memory)

Read [`../proof-oracles.md`](../proof-oracles.md) first: the rules every proof follows.

Measure a **production build** (`vite preview`, `next start`, the deployed site), never a dev server, on mobile (Lighthouse default throttling) **and** desktop. INP is a field number: lab INP and Total Blocking Time only stand in for it. For a cost claim read [`timing.md`](timing.md).

## Oracles

- **Lighthouse median** (V48–V51, V147, V149): A Lighthouse audit id (the `*-insight` id when the version has it) passes on the median of 5 runs, mobile and desktop
- **Trace insight** (V49–V51): A DevTools performance insight no longer names the element, request or script
- **Field attribution** (V49–V51): The web-vitals attribution build no longer attributes the metric to the element or sub-part

## Trace insight

A DevTools trace of the interaction or the load, or Chrome DevTools MCP:
`performance_start_trace { reload: true, autoStop: true }`, then
`performance_analyze_insight` with `LCPBreakdown`, `LCPDiscovery`, `RenderBlocking`,
`INPBreakdown`, `CLSCulprits`, `ForcedReflow`, `ThirdParties` or `DuplicatedJavaScript`. One trace
is one lab sample: it localises a defect and shows that the fix removed it, and it never measures
cost. Throttle to the mobile profile (`emulate { cpuThrottlingRate: 4 }`).

## Field attribution

The `web-vitals` attribution build (`import { onLCP, onINP, onCLS } from 'web-vitals/attribution'`)
names the cause: LCP `timeToFirstByte`, `resourceLoadDelay`, `resourceLoadDuration`,
`elementRenderDelay`, `target`; INP `inputDelay`, `processingDuration`, `presentationDelay`,
`interactionTarget`, `longAnimationFrameEntries`; CLS `largestShiftTarget`, `largestShiftValue`,
`loadState`. A field "after" from CrUX needs 28 days of post-deploy traffic; the project's own RUM
reads sooner. **Soft navigations:** Chrome 151 (2026-07-28) shipped the `soft-navigation` and
`interaction-contentful-paint` entry types, and `web-vitals` reports per-route vitals with
`reportSoftNavs: true` in Chromium 151+ only; CrUX has published no timeframe for including them
(web.dev, *How SPA architectures affect Core Web Vitals*, updated 2026-08-11). Elsewhere, mark
route boundaries with `performance.mark` around the router's start and end events.

## Render count

Wrap the subtree in `<Profiler id="list" onRender={() => commits++}>` (or count a child's
`vi.fn()` renders), make an update the subtree does not depend on N times, and assert the commit
count is unchanged. It fails first on an unstable context value or a whole-store selector. With
React Compiler on, confirm the component is compiled (no `'use no memo'`) before writing the test.
Timing under the profiler needs the `react-dom/profiling` build.

## Yield count

Stub the yield helper (`yieldToMain`), run the handler over N = 10,000 items, and assert it
yielded at least `ceil(N / chunk)` times: 0 before the fix. Deterministic, no clock; pair it with
a LoAF check that `forcedStyleAndLayoutDuration` is 0 for the handler's script when the class is
layout thrash.

## Heap leak (memlab)

`npx memlab run --scenario leak.js` (memlab 2.0.5, MIT): the scenario exports `url`, `action` and
`back`; memlab repeats the action, reverts it and reports leak clusters, filtering detached DOM and
unmounted React Fibers by default. `memlab find-leaks --snapshot-dir <dir>` analyses saved
snapshots. Pass: no leak cluster for the action, and retained size flat across 10 cycles. On a
server, `memlab analyze unbound-object --snapshot-dir <dir>` reads three or more Node heap
snapshots of the same workload (§ Heap growth).

## Class variants

### V51. Interaction latency: yield count, trace insight, field attribution

- **Proof**: A chunked handler yields at least once per chunk
- click, typing, submit, drag, an SPA route click, an interaction during hydration
- layout thrash: read and write in a loop, in a scroll or resize handler, a write then a read in one `requestAnimationFrame`, a library that forces reflow

### V52. Re-render waste (React): render count

- **Proof**: A subtree's commits are unchanged by an unrelated update
- context value identity; prop identity into a memoised child; state held too high; a whole-store selector; a component defined inside a component; an index key on a reordered list; `setState` in an effect; an expensive list not deferred

### V53. SPA memory growth across navigations: heap leak (memlab)

- **Proof**: An action repeated and reverted leaves no leak cluster; retained size stays flat
- `window` / `document` listeners; intervals; RxJS, store, WebSocket or EventSource subscriptions; Resize, Intersection or Mutation observers; detached DOM; module-level caches; a third-party widget initialised again on every route
