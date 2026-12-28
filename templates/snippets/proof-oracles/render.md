# Proof oracles: client rendering (cleanup, memory, reactivity)

Read [`../proof-oracles.md`](../proof-oracles.md) first: the rules every proof follows.

Production build driven by Playwright (Testing Library for one component), at a named **route-state**: the route plus what shows the defect (dialog open, theme, viewport, locale, the answer the API gave). A clean run is "automated floor clean", never "accessible". Settled questions: [`../precedents/ui.md`](../precedents/ui.md).

## Oracles

- **Heap slope** (V113, V53, V108 (cost)): across 20 A → B → A client navigations on a production build, the GC'd JS heap does not grow linearly, or it plateaus

## Mount/unmount balance, reorder identity, request order

- **Balance:** with fake timers, mount, exercise, unmount, then `expect(vi.getTimerCount()).toBe(0)`; spy the add and remove halves
  (`addEventListener`, `observe`, `subscribe`) and assert the counts match per event type. React StrictMode's double mount must not
  double-register. The browser-level form across navigations is memlab (§ Heap leak (memlab)).
- **Reorder identity:** type into row 2's input, then insert at the head, delete the middle, sort and filter; the typed value, focus
  and expansion stay with the same item id.
- **Request order:** two requests for one view, the first delayed past the second; the UI must show the second request's data and
  never flash the first's.

## Heap slope

Chromium only (CDP), on the **production** build, never a dev server: StrictMode mounts twice and HMR keeps old modules alive. Three
warm-up cycles, then 20 measured A → B → A cycles through client-side links; `HeapProfiler.collectGarbage` before every
`Performance.getMetrics` sample of `JSHeapUsedSize`, `Nodes` and `JSEventListeners` (`performance.memory` is quantised).

- **Finding:** the least-squares slope of the heap over the 20 samples is greater than max(64 KB, 0.5 % of the first sample) per
  cycle, **and** R² ≥ 0.8, **and** nodes or listeners are also non-decreasing.
- **Plateau check (refutes):** the slope over the second 10 cycles is under 10 % of the slope over the first 10: a bounded cache
  warming up (TanStack Query `gcTime`, a router cache, Apollo with eviction). Run past the cache's TTL before calling a plateau a leak.
- **Severity input:** > 1 MB per cycle on a primary route is high.
- **Retainers:** memlab (§ Heap leak (memlab)) names what holds the memory: `npx memlab analyze unbound-object`, `detached-DOM`,
  `unmounted-fiber-node`.

## Console warning

Spy the console in the component test, or `page.on('console')` in Playwright, and fail on the framework's family for the class: React
`Maximum update depth exceeded`; React's controlled/uncontrolled warning (wording not re-verified for 19.3: match
`uncontrolled input to be controlled|controlled input to be uncontrolled`); Svelte runtime `effect_update_depth_exceeded`,
`state_unsafe_mutation`, `ownership_invalid_mutation`.

## View update

Change the state through the real action (the store action, the emitted event, the signal setter), not by assigning the test's own
reference, and assert the rendered text changes. Angular: `fakeAsync` with **one** `fixture.detectChanges()`; Vue: `await nextTick()`;
Svelte 5: `flushSync()`.

## Class variants

### V108. Effect and subscription cleanup: mount/unmount balance

- **Proof**: after unmount, timers, listeners, observers and subscriptions are back at their starting count
- listener, interval, timeout, observer, WebSocket, EventSource, store or RxJS subscription, `matchMedia` listener, a `requestAnimationFrame` loop; StrictMode remount

### V113. SPA memory growth per navigation: heap slope, heap leak (memlab) (extends V53)

- any V108 source, a timeout chain, detached DOM held by a closure, a module-level cache, a third-party widget initialised again on every route
- a bounded cache that must plateau (run past its TTL)

### V118. Reactivity loss: view update

- **Proof**: changing the state through the real action changes the rendered output
- Pinia / `reactive` destructure; mutated props; `signal.update` returning the same array; OnPush opt-out with in-place mutation; a Svelte 5 child mutating a non-bound `$props` value

### V119. Controlled ↔ uncontrolled: console warning

- **Proof**: a component test logs none of the framework's warning family for the class
- `useState()` feeding `value`; `value={x?.y}` before data loads; a form keyed by a value that changes during editing
