# Proof oracles: frontend, using a page (INP, re-renders, memory)

Read [`../proof-oracles.md`](../proof-oracles.md) first: the rules every proof follows.

Measure a **production build**, never a dev server, on mobile (Lighthouse default throttling) **and** desktop. INP is a field number: lab INP and Total Blocking Time only stand in for it. For a cost claim read [`timing.md`](timing.md).

## Oracles

- **Lighthouse median** (V48–V51, V147, V149): in [`frontend-load.md`](frontend-load.md)
- **Trace insight** (V49–V51): a DevTools performance insight no longer names the element, request or script
- **Field attribution** (V49–V51): the web-vitals attribution build no longer attributes the metric to the element or sub-part

## Trace insight

A DevTools trace, or Chrome DevTools MCP: `performance_start_trace { reload: true, autoStop: true }`, then
`performance_analyze_insight` with `LCPBreakdown`, `LCPDiscovery`, `RenderBlocking`, `INPBreakdown`, `CLSCulprits`, `ForcedReflow`,
`ThirdParties` or `DuplicatedJavaScript`; mobile profile `emulate { cpuThrottlingRate: 4 }`. One trace is one lab sample: it
localises a defect and shows the fix removed it; it never measures cost.

## Field attribution

`web-vitals/attribution` names the cause: LCP `timeToFirstByte`, `resourceLoadDelay`, `resourceLoadDuration`, `elementRenderDelay`,
`target`; INP `inputDelay`, `processingDuration`, `presentationDelay`, `interactionTarget`, `longAnimationFrameEntries`; CLS
`largestShiftTarget`, `largestShiftValue`, `loadState`. A field "after" from CrUX needs 28 days of post-deploy traffic; the
project's own RUM reads sooner.

**Soft navigations:** Chrome 151 (2026-07-28) shipped the `soft-navigation` and `interaction-contentful-paint` entry types;
`web-vitals` reports per-route vitals with `reportSoftNavs: true` in Chromium 151+ only, and CrUX has published no timeframe for
including them (web.dev, updated 2026-08-11). Elsewhere, `performance.mark` around the router's start and end events.

## Render count

Count commits with `<Profiler onRender>` (or a child's `vi.fn()` renders), make N updates the subtree does not depend on, and assert
the count is unchanged. With React Compiler on, first confirm the component is compiled (no `'use no memo'`). Timing under the
profiler needs the `react-dom/profiling` build.

## Yield count

Stub the yield helper, run the handler over N = 10,000 items, assert at least `ceil(N / chunk)` yields: 0 before the fix. For layout
thrash add a LoAF check that `forcedStyleAndLayoutDuration` is 0 for the handler's script.

## Heap leak (memlab)

`npx memlab run --scenario leak.js` (memlab 2.0.5, MIT): the scenario exports `url`, `action` and `back`; memlab repeats the action,
reverts it and reports leak clusters, filtering detached DOM and unmounted React Fibers by default. `memlab find-leaks
--snapshot-dir <dir>` reads saved snapshots. Pass: no leak cluster for the action, and retained size flat across 10 cycles. For a
server, `memlab analyze unbound-object --snapshot-dir <dir>` reads three or more Node heap snapshots of one workload (§ Heap growth).

## Class variants

### V51. Interaction latency: yield count, trace insight, field attribution

- **Proof**: a chunked handler yields at least once per chunk
- click, typing, submit, drag, an SPA route click, an interaction during hydration
- layout thrash: read and write in a loop or a scroll handler; a write then a read in one `requestAnimationFrame`; a library that forces reflow

### V52. Re-render waste (React): render count

- **Proof**: a subtree's commits are unchanged by an unrelated update
- context value identity; prop identity into a memoised child; state held too high; a whole-store selector; a component defined inside a component; an index key on a reordered list; `setState` in an effect; an expensive list not deferred

### V53. SPA memory growth across navigations: heap leak (memlab)

- **Proof**: an action repeated and reverted leaves no leak cluster; retained size stays flat
- `window` / `document` listeners; intervals; RxJS, store, WebSocket or EventSource subscriptions; Resize, Intersection or Mutation observers; module-level caches; a third-party widget initialised again on every route
