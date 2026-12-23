---
name: inp-responsiveness
description: Pattern for slow clicks and typing. Find which part of INP is slow (input delay, processing, presentation), then split long tasks, defer the update that can wait, and name the blocking script.
kind: ai-pattern
pack: performance
project_kind: browser   # requires a rendered UI layer; see templates/packs/_project-kind.md
---

# Pattern: INP responsiveness

> **Hard rule.** An input handler keeps its main-thread work inside the INP budget: good is ≤ 200 ms at the p75 of real users, and a task of 50 ms or more is a long task. Name the slow part with field data before fixing. A tighter number in `ai/runtime/perf-budgets.md` wins.

Use it when the field INP is poor, or a frequent interaction (typing, drag, a main click) does heavy work. Not when INP is already good, the work is off the main thread, or the action is rare.

## Which part is slow
Read `metric.attribution` from `web-vitals-field`:

| Part | Cause | Fix |
|---|---|---|
| `inputDelay` | the main thread was busy with something else | split that task, defer hydration, load less script |
| `processingDuration` | the handler does too much | yield, debounce, a Worker, or the server |
| `presentationDelay` | a big render after it | a deferred update, fewer rows drawn, no forced layout |

Show the visible answer first, then yield after **every** chunk:

```ts
const yieldToMain = () =>
  globalThis.scheduler?.yield?.() ?? new Promise((r) => setTimeout(r, 0)); // Safari has no scheduler.yield

async function handleClick() {
  showPending();
  for (const chunk of chunks) { process(chunk); await yieldToMain(); }
}
```

Never gate a yield on `isInputPending()`: it misses input and ignores animation. `setTimeout` alone goes to the back of the queue, so it is only the fallback.

## Detectors

Candidates: `bash .claude/skills/web-vitals-field/scripts/inp-scan.sh [UI root ...]`, grouped by the numbers below. Without Bash, search the UI files for the words in each "Look for". A hit is a place to read; [`refute-before-report.md`](../../../snippets/refute-before-report.md) decides. Without field or trace data it is **Unconfirmed**, listed with its probe.

### 1. Long synchronous work in an interaction handler
**Look for** `sort`, `filter`, `reduce`, `JSON.parse`, `structuredClone` in `onChange`, `onClick`, `@input`, or in the render they trigger.
**Ask** how many items in production; how often it fires; is there already a transition, deferred value, debounce, Worker or server filter?
**Fix** keep the input's own state urgent and defer the list (`startTransition`, `useDeferredValue`; Vue: debounce the source, `shallowRef`; Svelte: debounce), or chunk it. A transition does not speed up a data fetch.
**Severity** High when a field p75 above 200 ms is attributed to it; Medium above 100 ms in the lab at 4× CPU on a production build; else Low.
**Proof** `onINP` attribution, or a trace at 4× CPU. Fix test: stub the yield, 10,000 items, expect at least `ceil(N / chunk)` yields.

### 2. Forced synchronous layout (layout thrash)
**Look for** a style write, then `offsetWidth`, `getBoundingClientRect` or `getComputedStyle` in the same task or loop; scroll and resize handlers.
**Ask** are the reads done before any write (fine)? Is it on an interaction, or once at start? How many elements?
**Fix** read everything, then write; or `requestAnimationFrame`, `ResizeObserver`, `IntersectionObserver`.
**Severity** High above 30 ms inside an attributed frame; Medium on scroll or resize; Low at start.
**Proof** `forcedStyleAndLayoutDuration` above 0 in the frame's script entry, and 0 after.

### 3. Re-render storms (React)
**Look for** a context value built inline; a store hook with no selector, or one that returns the whole state.
**Ask** how often the value changes, and how many heavy consumers it has. With React Compiler on, inline values and missing memo are not findings unless the file says `'use no memo'` (`precedents/performance.md` § 59); whole-store selectors still are.
**Fix** split or memoise the value; one selector per field (`useShallow`, `shallowEqual`).
**Severity** High when INP points at a commit above 100 ms at 4× CPU; Medium above 16 ms while typing or dragging; else hardening.
**Proof** a render-count test: a child's count is unchanged after an unrelated parent update. It fails first.

### 4. Framework reactivity overhead (Vue, Angular, Svelte)
**Look for** Vue: `deep: true` on a big tree, `ref(new Chart())`, a method call in a template. Angular: `track $index` on changing data, `pure: false`, explicit `Default` or `Eager`. Svelte: an `$effect` that only derives a value.
**Ask** how large is the structure, and does it run per keystroke or scroll? Angular 21 and later is zoneless and 22 is OnPush by default, so a missing `trackBy` or OnPush is no finding there (§ 65).
**Fix** `shallowRef`, `markRaw`, `computed`; a stable track key, pure pipes; `$derived`, `$state.raw`.
**Proof** attributed INP, or a change-detection cycle above 50 ms while typing; else hardening.

## Owned elsewhere (when that pack is installed, else `N/A`)
Script at load: `bundle-analyze`, `code-splitting`. Hydration: `ssr-audit`, `streaming-ssr`. Long lists: `list-virtualization`. Live streams: `realtime-client`. Third-party scripts: `critical-path-scan` §2. Animation: `motion-audit` §2.

## Report
`<path:line> INP §n <name> <severity>`, the part and its milliseconds with their source, the blocking script (`invoker`, `sourceURL`), the fix. End with one line for §1 to §4: `checked (k hits, m findings)`, `N/A (<reason>)` or `blocked (<reason>)`. In a large app read the 30 busiest groups and list the rest as `Live, unreviewed`, never `checked`.
