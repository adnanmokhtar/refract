---
name: mobile-perf-scan
description: "Use when asked why a mobile app is slow, janky, heavy on memory or slow to open, or to check a list, row, image, animation, start-up path or listener before release. React Native, Expo, Flutter, Compose, SwiftUI: eager lists, row identity, render waste, blocked UI thread, full-size images, leaks."
kind: skill
pack: mobile
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: mobile-perf-scan

A phone gives the app one UI thread, a frame of 16.7 ms (8.3 ms at 120 Hz) and a memory limit enforced by killing it. The faults that break those limits are written in the source.

A candidate is a finding when it ships and runs on a real path (launch, scroll, animation, tap); the version makes it true; the number of items or bytes is large or unbounded; and nothing already handles it (a library, a wrapper, a parent that disposes).

**Read versions from the lockfile first.** They turn old advice into noise: with the React Compiler on, a missing memo is nothing; with Kotlin 2.0.20 or later (strong skipping), an "unstable parameter" is nothing; `estimatedItemSize` is required on FlashList v1 and dead on v2.

## Run it

`bash scripts/mobile-perf-scan.sh <root>` from this skill's folder. Group `0` is versions; groups `1` to `7` are the classes below. No mobile project: it says so, and every class is `N/A`.

Without Bash: read every screen, row, provider, start-up file and `State` or view-model class, and put each class's question to it.

## Classes

### 1. Unvirtualized list
Search `ScrollView` with `.map(`, `ListView(children:`, `SingleChildScrollView` over a `Column`, `verticalScroll` with `forEach`, `ScrollView { VStack { ForEach`, `shrinkWrap: true`. **Ask where the array comes from**: a query, a page or user content is unbounded; about 20 fixed rows are fine. Fix (`virtualize-list`): `FlatList`, `FlashList`, `ListView.builder`, `LazyColumn`, `LazyVStack`. High for remote or paged data, medium for local data that grows. Proof: render count and time with 200 rows.

### 2. Row identity
No `keyExtractor`; an index as key; a `key` inside a FlashList item (it stops recycling); `items(list)` with no `key` over rows that hold state; `ForEach(0..<n)` or `id: \.self` on values that repeat; reorderable children with no `Key`. Safe: an append-only list of rows with no state. Medium: state goes to the wrong row. Proof: move an item, assert its state moved with it.

### 3. Render waste
A context value built inline (`value={{`), a screen-wide store read for one field, `setState` from a scroll or animation listener, animated `Opacity`, `firstVisibleItemIndex` or a sort or formatter read straight in composition, `@ObservedObject` created in place, a formatter made in `body`. Ask how often the trigger fires and how large the subtree is. Fix verbs (from `render-discipline`): `scope-state-down`, `scope-animation`, `split-store-selector`, `extract-const-subtree`, `memoize`. Medium on lists and animation, else low until measured.

### 4. UI or JS thread blocked
`runBlocking`, `.execute()`, `.commit()`, `allowMainThreadQueries`, `Thread.sleep`; `Data(contentsOf:)`, `DispatchQueue.main.sync`, a semaphore wait; `readAsStringSync`, a large `jsonDecode` on the UI isolate; `useNativeDriver: false` on opacity or transform. `InteractionManager` defers nothing from React Native 0.80 and is gone in 0.87 (a build break). Safe: inside a worker, an IO dispatcher, `Task.detached`, an isolate; a layout property the native driver cannot take. High for network or a remote read, medium for disk on launch or scroll. Proof: StrictMode with `penaltyDeath`, Main Thread Checker, a frame trace.

### 5. Full-size images
`Image.network` with no `cacheWidth`, core `Image` from a URL in a row, `BitmapFactory.decode*` with no sampling, `SIZE_ORIGINAL`, `UIImage(data:)` in a cell, `NSCache` or a bitmap map with no limit. `react-native-fast-image` is no longer maintained. Safe: decoded size is about display size × screen scale; the CDN already resizes; a zoom viewer. High in lists, low for one picture.

### 6. Work before the first frame
Three or more SDKs started in `Application.onCreate`, several `await`s before `runApp`, ObjC `+load`, `inlineRequires: false`, a whole library imported at start, no baseline profile in a native Android app. Ask what the first useful screen needs; the rest waits. Libraries add start-up providers only the merged manifest shows. Medium; high when launch is over the project's budget. Proof: a cold-start metric on a release build.

### 7. Leaks
For each thing acquired, find its release: listener, `setInterval`, subscription, controller, `Timer`, `_binding`, receiver, `CADisplayLink`, observer token, strong `delegate`, a stored closure on `self`, an `Activity` or `View` in a static. Safe: a returned unsubscribe, an app-lifetime listener at module level, selector observers, a parent that disposes, a closure that does not escape. High when each visit adds one. Proof: LeakCanary, a weak reference that must be nil, timer count zero after unmount.

## Prove it

Shapes: [`mobile-performance.md`](../../../../snippets/proof-oracles/mobile-performance.md). Settled cases: [`precedents/mobile.md`](../../../../snippets/precedents/mobile.md) § 14 to § 16, § 21, § 32 to § 36, § 51, § 53, § 58, § 67 to § 72.

- That a fault **exists** is a pass or fail check. What it **costs** is measured on a release or profile build, on a named device, at least 10 runs a side (`THR-PERF-REGRESSION`). A debug build, one run or an emulator number given as user experience is refused.
- No device: the row stays, marked `unconfirmed (no device)`, with the command. Never a pass.
- A high finding is read again by someone else ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)). `@device-performance-auditor` measures and ranks cost.

Neighbours: size `app-size-scan`; background work and wake locks `mobile-lifecycle-scan`; sync native calls `native-bridge-audit`; crashes and data races `correctness-smell-scan` (code-quality).

## Output

```
<file:line>  high  §1 list  <the array and where it comes from, what the user feels, on which path>. Gate: <version line>. Fix: <verb and change>. Proof: <result | unconfirmed: command>
§1 1 found · §2 none · … · §7 not run: <why>
```
