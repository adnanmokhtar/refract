---
name: render-correctness-scan
description: "Use when asked to audit, review or check React, Vue, Svelte or Angular components for bugs: a list that mixes up rows, a listener or timer never removed, a value that does not update, an input that loses text. Memory that grows while the tab is open."
kind: skill
pack: frontend
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: render-correctness-scan

A render bug shows the wrong thing, or keeps working after the user has left: a stale value for one frame, typed text on
the wrong row, a store change that never reaches the screen, a listener that outlives its component. No type check and
no screenshot of one state shows it.

## Run

1. **About 40 files or fewer:** read every component, hook, composable and store whole and put each § question to it. The words
   and the script then only check that nothing was skipped.
2. **More, with a shell:** `bash scripts/render-correctness-scan.sh <repo-root>` from this skill's folder. Group `1b` belongs to
   §1. Add `--lint` when the project's ESLint is installed: it sees rules the searches cannot. **No shell:** search each § for its words; the row reads `checked (manual)`.
3. Open each hit, find the route that mounts it, and answer the § questions. Then look for what a search cannot see:
   - an effect inside a hook: follow the hook to the components that call it;
   - a file where one listener is removed and another is not (groups `2a` to `2e` clear a file as a whole): count adds
     and removes, per event and per effect;
   - a keyed row component whose move or remove button lives in its own file.

A hit is a fault when a route mounts it, the trigger really happens (the list does reorder, the user does leave and come
back), and nothing in the framework already handles it.

## Classes

### 1. State computed or changed the wrong way
Words: `useEffect`, `watch`, `$effect`, `effect(`, `.push(`, `.sort(`, a capitalised function inside a component.
- An effect or watcher whose only work is to set state from other state. It renders once with the old value. Fix: compute it while
  rendering (`computed`, `$derived`). An effect that talks to something outside (title, storage, a chart) is right.
  A reset to page 1 after a filter change also sends one request for the old page: read it.
- State whose **first** value comes from a prop. It is read once: when the prop changes and the component stays, the old value stays. Safe: a `key` from the record; a name that says it (`initialPage`).
- The state value changed in place, then set. Same reference, so nothing renders. A copy that is changed is fine.
- A component declared inside another one. It is a new type on every render, so it remounts and drops focus, scroll and text.
  Fix: move it to the module level. A helper that returns markup and is called as a function is fine.
- State set, or a ref read, while rendering; a loop between an effect and its own dependency.

Medium; high when it loops, sends requests or loses input; low for one unseen extra render.
Proof: count commits in a `<Profiler>` with StrictMode off (2 before, 1 after).

### 2. An effect with no cleanup (SPA memory growth)
Words: `addEventListener`, `setInterval`, `setTimeout`, `Observer(`, `.subscribe(`, `WebSocket`, `EventSource`, `.on(`.
- Started on each mount and still alive after unmount: listener, timer, observer, socket, worker, subscription.
- The cleanup misses: another function than the one added, a different `capture`, a return inside the wrong function.
- A module-level `Map` or `Set` that gets one entry per user or record and never drops one.

Safe: started once at boot or in the app root; on an element or window that dies with the component; `once`; an aborted
`signal`; `useEventListener`, `takeUntilDestroyed`, `toSignal`, the `async` pipe, `@HostListener`, a template listener.
Fix by stack: React returns the cleanup; Vue `onUnmounted` or `onScopeDispose`; Svelte returns it from `$effect` or `onMount`;
Angular `takeUntilDestroyed()` or `DestroyRef`; Solid `onCleanup`.
Medium; high when the leaked handler repeats a request.
Proof: mount, use, unmount; adds equal removes and `vi.getTimerCount()` is 0 (V108). Across routes: heap slope on a production build (V113, V53).

### 3. Keys
Words: `key={i`, `key={index`, `:key="i`, `track $index`, `{#each`, `Math.random`.
- An index as key on a list that is sorted, filtered, inserted into or loses a middle row, when rows hold something of their own
  (an input, focus, an open panel, an animation). Fix: the record's id; give it one on creation when it has none.
- A key made anew on every render: every row remounts.
- No key.

Safe: a fixed list that is only shown. `track $index` and Svelte's index key follow the same rule.
Medium when rows hold state, low otherwise. Proof: type in row 2, remove row 1, the text stays with its record (V109).

### 4. A change that never reaches the screen
Words: `= useXStore()`, `storeToRefs`, `reactive(`, `props.`, `.update(`, `OnPush`, `$props`.
- Vue: state or getters destructured from a store or `reactive()`. Actions may be. `defineProps` destructured in
  `<script setup>` stays live from Vue 3.5; check the version.
- A prop changed in place by the child (Vue, Svelte without `bind:`): the parent's data changes behind its back.
- Angular: `update()` that returns the same array; `if (this.loading)` tests the signal, not its value, so it is always true;
  a field changed in place under OnPush.

Medium; high when the stale screen drives money, stock or a submit.
Proof: change the state by its real action, the text on screen changes (V118).

### 5. An input that loses what was typed
Words: `useState()`, `useState(null)`, `value={x?.y}`, `<Form key=`.
- A `value` that starts `undefined` or `null` and becomes a string: the input flips from uncontrolled to controlled.
- A `value` bound to something the `onChange` does not set: typing does nothing.
- A form keyed by something that changes during editing (typed text, a refetch time). Keyed by the record's id is the right reset.

Safe: `?? ''`, `defaultValue`, a design-system field that turns `undefined` into empty itself.
Low; medium when text is lost. Proof: render, type, refetch; the text stays and the console holds no controlled/uncontrolled warning (V119).

## Report

One line per site, opening with its own `path:line`: the § and class, when it happens, what the user gets, the proof, the
fix in the project's framework. One shared hook or wrapper is one line with its call sites. A site whose test did not run is still
printed, as `Unconfirmed`, with that test. Proof variants are in `proof-oracles.md`; what looks wrong and is not, in
`precedents/ui.md` § 42-46.

Close with all five classes: `checked (k hits → m)`, `checked (manual)`, `N/A (<why>)`, `NOT-RUN (<why>)` or
`Live, unreviewed (n hits)`. "No render bugs" is never printed without that line. §1 without lint reads `checked (searches only)`.

Never fix by hiding: an `eslint-disable`, an empty dependency list, a random key.

Neighbours: requests and races `client-data-scan`; server render `ssr-audit`; a stale closure inside one effect
`correctness-smell-scan` §3 (code-quality; without that pack, report it here under §1); how slow a render is, `/bundle-perf` (performance).
