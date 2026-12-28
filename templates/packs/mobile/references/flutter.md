# Flutter reference (read the installed SDK)

> **Framework**: Flutter and Dart. Run `flutter --version` first. Stable on 2026-12-28: 3.50.4 with Dart 3.14.4; it moves each quarter.
> **Official docs**: https://docs.flutter.dev/, https://api.flutter.dev/
> **Check a symbol before you use it**: `https://api.flutter.dev/flutter/<library>/<symbol>.html` says what it does and whether it is deprecated.

## What moved

- Impeller draws on iOS and on Android 10 and later by default ([Impeller](https://docs.flutter.dev/perf/impeller)). `window` is replaced by `PlatformDispatcher`.
- `debugPrint` is **not** removed from a release: it only slows the output down. What removes a log is `if (kDebugMode)`, an `assert`, or a logger with a release level.

## Choices and rules

The project's own structure and libraries win. With none: `lib/features/<name>/{data,domain,presentation}`, Riverpod (its API changes by major: read `pubspec.lock`) or Bloc, `go_router`, `drift` for records, `flutter_secure_storage` for tokens.

- **dio has no timeout by default:** one client, with `connectTimeout`, `sendTimeout` and `receiveTimeout`.
- After an `await`, check `context.mounted` before using `context`. No `!` or `late` on a value from outside.
- A long `build` is split into widgets, not into methods.
- Typed text survives a kill: `restorationScopeId` and `RestorationMixin`, or a stored draft.
- `EdgeInsetsDirectional` and `AlignmentDirectional`, so right-to-left works.
- **Biometrics:** `local_auth` only answers yes or no. To protect the token, use the platform options of the secure store (`ai/patterns/native-storage.md`).

```dart
Future<void> _save() async {
  final ok = await ref.read(ordersProvider.notifier).save(draft);
  if (!mounted) return;                       // the screen may be gone
  ok ? context.pop() : _showRetry();
}
```

## Native code

Prefer Pigeon: a plain `MethodChannel` returns `dynamic`. A handler runs on the **platform's main thread**; an isolate does not change that. Use a background task queue when the channel is made ([channels](https://docs.flutter.dev/platform-integration/platform-channels)). Heavy Dart work goes to `Isolate.run`.

## Accessibility

- `IconButton(tooltip:)` has a name. A `GestureDetector` or `InkWell` around an icon needs `Semantics(button: true, label: …)`.
- 48 dp: Material pads by itself, unless `shrinkWrap` is set.
- `ExcludeSemantics` never over something pressed. A message you draw yourself: `Semantics(liveRegion: true)`.
- `flutter analyze` sees none of it. Checks: `mobile-a11y-scan` § `references/checkers.md`.

**Tests:** golden files for looks, `integration_test` on a device, timing in profile mode on a real phone.

## Render-discipline fingerprints

| # | Detector | In Flutter |
|---|---|---|
| 1 | oversized-state-scope | `setState` at the screen's root for a value one leaf shows |
| 2 | side-effect-in-build | a request, a provider write or `Navigator.push` in `build()` |
| 3 | missing-stable-subtree | no `const` where it could be |
| 4 | unstable-list-item-props | a closure over the parent's state per row in `itemBuilder` |
| 5 | unvirtualized-list | `ListView(children:)`, or `Column` with `map`, over data that grows |
| 6 | animation-rebuilds-subtree | `setState` on each tick; use `AnimatedBuilder` with `child:` |
| 7 | store-overinvalidation | `ref.watch(p)` for one field; use `p.select(…)` |
| 8 | logic-in-view | parsing, error mapping or rules in `build()` |

Lint: `flutter_lints` with `prefer_const_constructors`. Evidence: DevTools "Track widget rebuilds", before and after.
