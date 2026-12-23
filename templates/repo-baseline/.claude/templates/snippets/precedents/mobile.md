# Precedents: Mobile (lifecycle, permissions, links, push, updates, offline, accessibility, size, store)

The verifier opens this for a mobile candidate ([`refute-before-report.md`](../refute-before-report.md) § 4). Proofs:
[`proof-oracles.md`](../proof-oracles.md) § Mobile. A match makes the candidate **Hardening** when shown with a `file:line`, a lockfile line or a device run; the **Flips** evidence brings it back.
Numbers are stable. § 42 to 48 are read by security's [`finding-verification.md`](../finding-verification.md).

## The claim, restated

> On **[platform, OS version, merged target SDK, a release build]**, when **[process death, a second denial, a cold-start link, a push while closed, a hung request, an update on an old binary]**, **[file:line]** gives
> **[lost input, a crash, a dead end, a notice for the wrong account]**, proven on **[a device, an instrumented test, or the shipped artifact]**.

No device or emulator is SKIPPED, never PASS. Read the **merged** manifest, the signed entitlements and the Expo prebuild, not the source alone.

## Do not post

1. **Lines the diff did not touch.** 2. **Debug-only paths.** 3. **Generated native folders of an Expo project** (ignored by git): the place is `app.json` or a plugin. 4. **What lint fails in CI.** 5. **A scanner hit nobody read.** 6. **Store wording.** 7. **Duplicates.** 8. **Security classes** when that pack is installed.

## Lifecycle and background

9. **Force-stop, swipe from Recents, `terminate()` are not process death.** Flips: used as its proof, or lost data was promised durable (a draft, an outbox). 10. **"Don't keep activities" passing proves nothing:** use `am kill` in the background, then relaunch. 11. **Menus and animations may be lost.** Flips: typed text, a step, a selection.
12. **A ViewModel cache re-read on restore.** 13. **Both react-native-screens `onCreate` fixes.** 14. **App-lifetime listeners.** 15. **Selector observers** clean up; block ones leak. 16. **`[weak self]`** is not needed in non-escaping closures. 17. **`setState` after `mounted`.**
18. **Exact alarms in an alarm app.** 19. **A wake lock with a timeout.** 20. **BGTask ids through a constant.** 21. **`runBlocking` in a Worker.** 22. **Unique periodic work.**

## Permissions, network, links, push, updates

23. **Asking on the screen that needs it.** 24. **No notification request at target 32 or less.** 25. **An injected permission removed** in the manifest.
26. **OkHttp and URLSession have default timeouts.** Flips: axios, dio, Dart `http`, React Native on Android have none. 27. **Links to public screens.** 28. **`getInitialMessage()` is null the second time.** 29. **A token sent on every launch.**
30. **Chosen update policies.** Flips: a manual `runtimeVersion` nobody raises on a native change. 31. **Unsigned updates from Expo's own service** are lower.

## Rendering and code

32. **Compose strong skipping (Kotlin 2.0.20).** Flips: disabled, or a new instance each recomposition. 33. **React Compiler on.** 34. **FlashList 2 has no `estimatedItemSize`;** a `key` in its item is a fault. 35. **Hermes is default.** 36. **20 fixed items need no list.** Flips: fetched. 37. **Material pads to 48 dp.** Flips: a bare `clickable`, or the minimum overridden.
38. **RN swaps `marginLeft` in RTL.** Flips: transforms, directional icons, `textAlign`. 39. **Force-unwrapped literals.** Flips: `try!`, `as!`. 40. **`lateinit` on injected fields; `!!` in tests.** 41. **Minify off in a library.**

## Device security

42. **Keychain and Keystore are fine.** Plain app-private storage is advisory unless the app is finance, health or government; in logs, backups or external storage it is a fault. 43. **No pinning is fine;** an expired pin set is no pinning.
44. **Firebase and publishable keys are not secrets** (Supabase's only behind RLS); a Gemini key is. 45. **Cleartext to localhost in debug.** 46. **The launcher must be exported.** 47. **`FLAG_SECURE`** only on PIN, card, seed, OTP screens. 48. **The template `debug.keystore`.** Flips: release uses it.
49. **Web checkout for physical goods** is allowed; Apple 4.8 asks for an equal private login, not Apple's own.

## Versions

50. **React Native 0.82 has only the New Architecture.** 51. **`InteractionManager` is gone in 0.87; `AppState.removeEventListener` crashes from 0.70.** 52. **Target gates:** 33 notification request; 34 typed foreground services; 35 a 6-hour budget; 36 predictive back, no orientation lock. Play has asked for 36 since 2026-08-31.
53. **AGP 9.3 names minify `optimization`.** 54. **`expo-background-task` replaces fetch;** no Android push in Expo Go from SDK 53. 55. **CodePush and notifee are retired.** 56. **FCM v1 answers `UNREGISTERED`;** the old name never prunes.
57. **Flutter background entry points** need `@pragma('vm:entry-point')`. 58. **Swift 6.2 may default to the main actor.** 59. **`flutter_secure_storage` 11** loses values without its migration.

## Accessibility, speed, offline

60. **Names come from child text.** Flips: only an icon. 61. **Badges may not scale.** Flips: a pin on the root. 62. **Hidden decoration.** Flips: it holds a control. 63. **Library roles.** 64. **A banner there from the start.** 65. **Hints are optional.** 66. **Web content.**
67. **Glide, Coil, Reanimated.** 68. **One small `JSON.parse`.** Flips: in a row or scroll handler. 69. **`useNativeDriver: false` on layout.** 70. **A controller the parent owns.** 71. **Sized images.** 72. **Not shipped.**
73. **Written to disk before the acknowledgement.** Flips: after. 74. **GET, PUT, DELETE retried.** Flips: PATCH increments, POST. 75. **Safe library defaults.** Flips: a custom retry condition or manual cache write. 76. **An offline banner.** Flips: it blocks sending. 77. **One wipe of the only database.** 78. **One writer needs no conflict rule.** 79. **Fire-and-forget analytics.**

## Store, platform, bridge, size

80. **No privacy manifest** when nothing needs one. Flips: a required-reason API in native code, or collected data. 81. **`AD_ID` with ads.** 82. **Debug manifests.** 83. **A date past its extension** blocks now. 84. **One look on both platforms.** 85. **Tap to dismiss the keyboard.** 86. **A background that ignores safe areas.** Flips: it holds controls.
87. **`canPop: false` with a handler.** 88. **Bar colours under edge-to-edge** are low. 89. **A synchronous constant.** Flips: disk or crypto. 90. **A method in a dependency,** once read. 91. **A guarded call with a fallback.** 92. **What the build fails.** 93. **Pigeon.**
94. **A debug APK's size.** 95. **Test assets.** 96. **The asset is the product.** 97. **An autolinked dependency.**

## Do not dismiss with

"Users never kill the app" (the OS does) · "unit tests pass" · "it is compiled" (Hermes decompiles) · "uninstall wipes the Keychain" (not on iOS) · "the source manifest has no such permission" · "Expo handles that" (show the prebuild).
