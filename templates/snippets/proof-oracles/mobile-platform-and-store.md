# Proof oracles: mobile, platform conventions, store rules, native bridge, app size

Read [`../proof-oracles.md`](../proof-oracles.md) first: the rules every proof follows.

Tier **D** is a booted device or emulator, **I** an instrumented or widget test, **A** the shipped artifact (merged manifest, signed entitlements, bundle), **S** a static trace. **No booted device means `SKIPPED`, never PASS**, and a host-only unit test proves no lifecycle, permission, link, push or background fix. Use a release or profile build. Run both platforms the product ships to; one is `PARTIAL`. **[K]** marks a command not re-checked: read the installed version first. Settled questions: [`../precedents/mobile.md`](../precedents/mobile.md).

## Oracles

- **Release-mode tripwire** (V162, V178): StrictMode `penaltyDeath`, Main Thread Checker or TSan stays silent on the path

## Store probes

`apkanalyzer` needs a Java runtime and failed on a host without one, so `aapt2` is the primary Android probe.

- Android, on the release artifact (APK; for an AAB, `bundletool build-apks --mode=universal` first):
  `aapt2 dump badging app-release.apk | rg "targetSdkVersion|uses-permission"` [V];
  `zipalign -c -P 16 -v 4 app-release.apk` → `Verification successful` [V]; `check_elf_alignment.sh app-release.apk`
  or `llvm-objdump -p lib.so | rg LOAD` (`align 2**14` or higher) for each `arm64-v8a` / `x86_64` library;
  `apkanalyzer manifest print app-release.apk` where a Java runtime exists.
- iOS, on the archive or IPA: `plutil -p Payload/<App>.app/Info.plist | rg "DTXcode|DTSDKName|MinimumOSVersion"`
  (the Xcode and SDK that built it, the deployment target) [K]; `plutil -p Payload/<App>.app/PrivacyInfo.xcprivacy`
  and each `Frameworks/*.framework/PrivacyInfo.xcprivacy`; Xcode Organizer → the archive → Generate Privacy
  Report [K]; `codesign -d --entitlements :- Payload/<App>.app`.
- A probe on a stale build proves nothing about the change: record the artifact's build date beside the result.
- No artifact and no toolchain on the host → `SKIPPED (no build artifact)`; the row stays `[report-flagged]`
  with the probe written out, never PASS.

## Platform-convention capture and back-gesture probe

`device-harness` captures the screen on an API 35 and an API 36 emulator with gesture and 3-button navigation
(`adb shell cmd overlay enable com.android.internal.systemui.navbar.threebutton` / `…gestural` [K: overlay names per image]), the
keyboard up and down, and on a notched iOS simulator (`xcrun simctl io booted screenshot` [K]). Fail: a control's bounds intersect a
system-bar or gesture inset (read from the UI tree's bounds against the status-bar height, or from the screenshot). Back: on the API
36 emulator, make the screen dirty, send back: an edge swipe (`adb shell input swipe 0 <y> <x> <y>`) is the decisive variant;
`adb shell input keyevent KEYCODE_BACK` is a second one [K: whether an injected key takes the same predictive-back path as the
gesture is unverified]: and assert the guard's dialog in the tree. Flutter cheap first run:
`await tester.binding.handlePopRoute()` in a widget test asserts `PopScope` decides.

## Bridge contract test

Per module or channel: a host test compares the codegen schema (or the Pigeon definition) with the call sites; an instrumented build
(Android instrumented test, XCTest on a simulator [K], Detox, `integration_test`) calls each method once and asserts no
`undefined is not a function` / `MissingPluginException`; a native unit test forces each failure path and asserts the promise
rejects (or the result is `notImplemented`) within a bound; a sync method runs under StrictMode `penaltyDeath` / Main Thread
Checker (V162). A platform with no runtime on the host is `SKIPPED (no <platform> runtime)`.

## Release-artifact size delta

`./gradlew :app:bundleRelease`, then `bundletool build-apks` and `bundletool get-size total --apks=<app>.apks` [K] for the per-device
download size; `flutter build appbundle --analyze-size`; `EXPO_ATLAS=true npx expo export` + `npx expo-atlas .expo/atlas.jsonl`
(expo-atlas 0.4.3); iOS App Thinning Size Report from the archive export [K]. Before and after on the same toolchain; a debug or
universal-APK size against an AAB refutes the claim.

## Class variants

### V163. Store declarations: store probe

- the merged manifest (permissions, FGS types, exported components); `PrivacyInfo.xcprivacy` vs required-reason APIs; release entitlements (`aps-environment`, `get-task-allow`); 16 KB alignment (`zipalign -c -P 16 -v 4`)
- each dated gate in `store-compliance-scan` § The dated store gates, judged against the date of the run; the extension date where a store grants one
- library-injected permissions (the merged manifest, not the source); every embedded framework's privacy manifest; the Xcode and SDK recorded in the built app, not the one in the README
- pass: the shipped artifact carries every declaration the dated gate requires, cited "per the page as of <date>" with the page's URL and its last-updated date

### V175. Store-required flows: store flow walk

- account deletion: from the account screen, signed in with each provider the app offers (email, Google, Sign in with Apple), with an unpaid order or an active subscription; Play's web deletion link opened from a browser
- tracking: a fresh install with tracking denied and with it allowed; no ad-ID or attribution request before the prompt is answered (proxy log)
- purchases: a fresh install on a second device, then Restore; a refunded or expired subscription
- pass: deletion completes or tells the user its timeline; no tracking traffic before consent; owned items come back on restore

### V176. Edge-to-edge and safe area: platform-convention capture

- **Proof**: The same screen captured on both platforms at the gate's API level shows no control under a system bar, the notch, the home indicator or the IME, and each platform's back and modal idiom intact
- API 35 and API 36 emulators; gesture and 3-button navigation; keyboard up and down; landscape; a notched iOS simulator; the largest font; every screen with a bottom-pinned action or a custom top bar; screens behind the edge-to-edge opt-out
- pass: no control or text under a bar, the gesture area, the notch, the home indicator or the IME on either platform

### V177. Back handling: back-gesture probe

- every screen whose back guard lived in `onBackPressed`, `onKeyDown(KEYCODE_BACK)`, `WillPopScope`, `Form.onWillPop`; with the temporary opt-out on and off; a nested navigator; a dialog open; iOS edge swipe on screens that hid the system back button
- pass: the guard runs on the gesture on Android 16 at target 36; nothing leaves a dirty screen silently; iOS swipe-back works or an equivalent exit exists

### V178. Native boundary: bridge contract test

- **Proof**: Every method one side calls is answered on every shipped platform; every failure path rejects within a bound; a synchronous method stays under the release-mode tripwire
- every module and channel; every method; each platform the app ships (an absent platform folder is SKIPPED, never PASS); the error path, the cancel path and an unknown method; a sync method with cold caches; module teardown on reload
- pass: called = answered on every platform; every promise or future settles exactly once within its bound; no tripwire fires; nothing acquired at the boundary outlives teardown

### V179. App size: release-artifact size delta

- AAB per-device download size and the APK if one is distributed; the IPA thinned for the smallest and largest device in scope; the JS / Dart bundle; each ABI; two consecutive builds
- pass: the claimed bytes are gone on the artifact the store receives; the release smoke test on a device passes (shrinking on can strip a reflected class)
