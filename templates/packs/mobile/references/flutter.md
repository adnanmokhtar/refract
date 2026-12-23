# Flutter reference (read the installed SDK)

> **Framework**: Flutter and Dart. Run `flutter --version` first. Stable on 2026-08-20: 3.47.1 with Dart 3.13.1; it moves each quarter.
> **Official docs**: https://docs.flutter.dev/, https://api.flutter.dev/
> **Check a symbol before you use it**: `https://api.flutter.dev/flutter/<library>/<symbol>.html` says what it does and whether it is deprecated.

## What moved

- Impeller draws on iOS and on Android 10 and later by default ([Impeller](https://docs.flutter.dev/perf/impeller)). Material 3 is the default. `window` is replaced by `PlatformDispatcher`.
- `debugPrint` is **not** removed from a release: it only slows the output down. What removes a log is `if (kDebugMode)`, an `assert`, or a logger with a release level.

## Structure and choices

`lib/features/<name>/{data,domain,presentation}`, `lib/shared/`, `lib/core/`. Follow the project's own if it differs.

- **State:** Riverpod (read its major in `pubspec.lock`: the API changes) or Bloc. **Routes:** `go_router`, typed.
- **Network:** one `dio`, with `connectTimeout`, `sendTimeout` and `receiveTimeout`: dio has none by default. Models: `freezed`, `json_serializable`.
- **Storage:** `shared_preferences` for choices, `drift` for records, `flutter_secure_storage` for tokens.
- **Text:** ARB files with `gen_l10n`; `EdgeInsetsDirectional` and `AlignmentDirectional`, so right-to-left works.

## Rules

- No `!` or `late` on a value from outside. After an `await`, check `context.mounted` before using `context`.
- Each controller, subscription, timer and focus node is released in `dispose()`.
- `const` where possible. A widget with a long `build` is split into widgets, not into methods.
- Typed text survives a kill: `restorationScopeId` and `RestorationMixin`, or a stored draft.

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

- `IconButton(tooltip:)` has a name. A `GestureDetector` or `InkWell` around an icon needs `Semantics(button: true, label: …)`. Pictures: `semanticLabel`, or excluded.
- 48 dp: Material pads by itself, unless `shrinkWrap` is set.
- Never pin the text scale for the whole app. `MergeSemantics` for a row read as one; `ExcludeSemantics` never over something pressed. A message you draw yourself: `Semantics(liveRegion: true)`.
- Check: `tester.ensureSemantics()`, then `meetsGuideline(androidTapTargetGuideline)`, `iOSTapTargetGuideline`, `labeledTapTargetGuideline`, `textContrastGuideline`, and a render at `TextScaler.linear(2.0)`. `flutter analyze` sees none of it.

**Biometrics:** `local_auth` only answers yes or no. To protect the token, use the platform options of the secure store (`ai/patterns/native-storage.md`).

## Tests

`testWidgets` for screens, `test` for logic, `integration_test` on a device, golden files for looks. Measure in profile mode on a real phone.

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
