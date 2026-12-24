# Proof oracles: mobile performance

Read [`../proof-oracles.md`](../proof-oracles.md) first: the rules every proof follows.

Tier **D** is a booted device or emulator, **I** an instrumented or widget test, **A** the shipped artifact (merged manifest, signed entitlements, bundle), **S** a static trace. **No booted device means `SKIPPED`, never PASS**, and a host-only unit test proves no lifecycle, permission, link, push or background fix. Use a release or profile build. Run both platforms the product ships to; one is `PARTIAL`. **[K]** marks a command not re-checked: read the installed version first. Settled questions: [`../precedents/mobile.md`](../precedents/mobile.md).

## Oracles

- **Release-mode tripwire** (V162, V178): StrictMode `penaltyDeath`, Main Thread Checker or TSan stays silent on the path

## Performance oracles

- Render cost: Reassure 1.6.0: `await measureRenders(<Screen />, { scenario })`, `reassure --baseline` on the
  base, `reassure` on the change; compare against `THR-PERF-REGRESSION` (I, host).
- Frames: Macrobenchmark `androidx.benchmark:benchmark-macro-junit4:1.5.0` with `FrameTimingMetric` on a
  release, profileable, non-debuggable build; Flutter `flutter drive --profile` with `traceAction` (D).
- Startup: Macrobenchmark `StartupTimingMetric` (`StartupMode.COLD`, `CompilationMode.None()` vs `Partial()`);
  `XCTApplicationLaunchMetric` (iOS 13+) in `measure(metrics:)`; `flutter run --profile --trace-startup` (D).
- Images: Flutter `debugInvertOversizedImages = true` in a widget test, assert no oversized-decode log line (I);
  a heap dump's bitmap total or `dumpsys meminfo` before and after (D).
- Leaks: LeakCanary 2.14 `DetectLeaksAfterTestSuccess` rule (I/D); XCTest
  `addTeardownBlock { [weak sut] in XCTAssertNil(sut) }` [K]; `leaks -atExit -- <cmd>` exits 1 on a leak
  (macOS man page); Flutter `LeakTesting.enable()` from `leak_tracker_flutter_testing` in
  `test/flutter_test_config.dart` (I); Jest fake timers: timer and listener counts are zero after unmount (I).

## Class variants

### V161. Render waste: render count (Reassure)

- an unrelated parent update; a list scroll; typing in a sibling input; with the React Compiler on and off when the project toggles it
- pass: render count and duration within the baseline's noise band (release build, repeated runs)

### V162. Main-thread and concurrency: release-mode tripwire

- prefs `commit`, Room on main, `runBlocking` (including in an interceptor), sync `execute`, `Data(contentsOf:)`, `DispatchQueue.main.sync`, large JSON decode on main, Flutter `*Sync` IO
- pass: StrictMode `penaltyDeath` / Main Thread Checker / TSan silent along the path

### V168. Lists and render waste: frame and render cost

- **Proof**: Render count, mount time and frame timing stay inside `THR-PERF-REGRESSION` against the baseline, release or profile build, ≥ 10 runs a side
- 0, 1, 20 and 200+ rows; a reorder, insert and filter (row state stays with its item); an unrelated parent update; a scroll; typing in a sibling input; with the React Compiler on and off when the project toggles it
- pass: the list is virtualized; identity holds across reorder; render count and duration within `THR-PERF-REGRESSION`, release or profile build

### V169. Image decode: oversized-decode log

- **Proof**: No image decodes larger than its display size × scale on the screen-state
- list thumbnails from camera and remote photos; a GIF or animated image in a list; the image cache under a long scroll; a CDN-resized URL; a zoom viewer
- pass: no decode above display size × scale in a list; every in-memory image cache is bounded

### V170. Startup: startup metric

- **Proof**: Cold-start time to initial display, release + profileable build, named device, repeated runs, against the project budget (MOB-9)
- cold, warm and hot start; first launch after install; with and without a baseline profile (`CompilationMode.None()` vs `Partial()`); the slowest device class in scope
- pass: time to initial display within the project budget on a release build, with n and the spread reported; work not needed for the first useful frame is deferred

### V171. Leaks: leak assertion

- open and leave the screen repeatedly; rotate; background and return; each listener, observer, receiver, timer, display link, controller, subscription, stored closure, delegate, fragment binding and static reference on the screen
- pass: the destroyed owner is collected (LeakCanary, weak teardown, `leaks` exit 0, `leak_tracker` clean); listener and timer counts return to zero after unmount
