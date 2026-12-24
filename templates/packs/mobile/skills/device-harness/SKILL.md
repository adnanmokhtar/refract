---
name: device-harness
description: "Use when asked to run, look at or screenshot a mobile app on a simulator or emulator, or when a check needs a real device: UI tree, cold start, deep link, push, permission refused, process killed and restored. Boots a named device and captures evidence; it never judges, and says SKIPPED with no device."
kind: skill
pack: mobile
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: device-harness

It boots a device, installs the build, drives it and saves what it saw. It judges nothing: not "correct", not "accessible", not "fast".

## Rules

- **Every artifact names the device (model or AVD, and OS version, copied from the tool), the variant (debug or release) and the commit.** "An iPhone" is not a name.
- No device, or the build failed: `SKIPPED (<reason>)` and stop. Never describe a screen from its source.
- One platform run: `PARTIAL (<the other>)`.
- No timing from a debug build. No timing from one run: list each run. A simulator number compares only with itself.
- A command marked `[K]` has not been run by the authors (no Xcode at hand): check `xcrun simctl help <subcommand>` first. If it fails, that row is `SKIPPED (<command> unavailable)`.
- Install as part of the run (a stale build shows last week's app). Wait for the screen to finish loading.

## Steps

1. **Stack.** Use the project's own run script. Expo: dev client or prebuild. Flutter: the CLI with a device id. Native: `xcodebuild`, or the Gradle install task. Cannot tell: ask ([`ask-policy.md`](../../../../snippets/ask-policy.md)), or park this lane and name it.
2. **Boot.** iOS: `xcrun simctl list devices available`, `xcrun simctl boot "<UDID>"`. Android: `emulator -list-avds`, `emulator -avd "<AVD>" -no-snapshot-load &`, `adb wait-for-device`, then poll `adb shell getprop sys.boot_completed` for `1`. Real phones: `adb devices -l`, `xcrun devicectl list devices`.
3. **Install and open.** `xcrun simctl install booted "<App.app>"`, `xcrun simctl launch booted "<bundle.id>"`; `adb install -r "<app.apk>"`, `adb shell am start -n "<app.id>/<.Activity>"`. **Upgrade check:** install the released build, open it once, then install the new one over it.
4. **Go to the screen** by link, not by tapping: `xcrun simctl openurl booted "<url>"`; `adb shell am start -W -a android.intent.action.VIEW -d "<url>" "<app.id>"`. Open every route in the link table; the wrong screen is a row with its command and picture.
5. **Capture** the same screens by the same way on both platforms.
   - Picture: `xcrun simctl io booted screenshot "<out>.png"`; `adb exec-out screencap -p > "<out>.png"`.
   - Tree: `adb shell uiautomator dump /sdcard/w.xml && adb pull /sdcard/w.xml "<out>.xml"`. iOS `[K]`: a UI test that prints `XCUIApplication().debugDescription`, `maestro hierarchy`, or `idb ui describe-all --udid "<UDID>"`.
   - Log: `adb logcat -c` before, `adb logcat -d > "<out>.log"` after; `xcrun simctl spawn booted log stream` (stop it at the end).
   - Variants `[K]`: Android `settings put system font_scale 2.0`, `cmd uimode night yes`, `cmd overlay enable com.android.internal.systemui.navbar.threebutton` or `.gestural`; iOS `simctl ui booted content_size accessibility-extra-extra-extra-large`, `simctl ui booted appearance dark`. **Put each back, and record it.**
6. **Measure (release only).** Android: `adb shell am force-stop "<app.id>"`, then `adb shell am start -W -n "<app.id>/<.Activity>"` gives `TotalTime`; repeat. iOS `[K]`: `XCTApplicationLaunchMetric` in a UI test with `-configuration Release`, or `xcrun xctrace record --template 'App Launch'`. Neither runs: `not measured`.
7. **Lifecycle checks:** below.
8. **Finish.** Stop log streams, put settings back, write the report, keep the files.

## 7. Lifecycle checks

**Process death, Android.** Each line matters:

```bash
adb shell input keyevent KEYCODE_HOME          # first: a kill does nothing to an app in front
adb shell am kill "<app.id>"
adb shell ps -A | grep "<app.id>"              # must print nothing: this is the proof
adb shell input keyevent KEYCODE_APP_SWITCH    # then tap the app's card: from Recents, not from the launcher
```

`ps` still shows it: `SKIPPED (kill did not land)`, never "restored". A resume after a kill that failed looks like a perfect restore. Force-stop, a swipe from Recents and `am start` on the launcher are other tests. Compare the screen with the one you left.

**Process death, iOS `[K]`.** Open another app (`xcrun simctl launch booted com.apple.Preferences`), find the PID with `xcrun simctl spawn booted launchctl list | grep "<bundle.id>"`, `kill -9 "<PID>"`, list again (no PID), launch, compare. With Xcode open: background it, press Stop, reopen from the home screen. `terminate()` then `launch()` is a cold start.

**Permissions.** `adb shell pm revoke "<app.id>" "<permission>"` (kills the process), `adb shell pm reset-permissions`; `xcrun simctl privacy booted reset all "<bundle.id>"`, `… revoke <service> "<bundle.id>"` `[K]`.

**Push `[K]`.** `xcrun simctl push booted "<bundle.id>" "<payload.apns>"`: a local payload, not delivery through Apple.

**Offline.** `adb shell svc wifi disable && adb shell svc data disable`; enable both after.

## What it cannot tell

Real speed, heat, battery, radio, GPS, real push delivery, purchases, and how a release build behaves when debug ran. List each one the caller wanted under "Not determined".

## Output

`ai/runtime/device-harness-<date>.md`, with the files in `ai/runtime/device-harness-<date>/`:

```
## Device harness — <date>
Build: <commit> · <debug|release>
Devices: iOS <name, OS, simulator|physical> · Android <name, API, emulator|physical>
Status: OK | PARTIAL (<platform>) | SKIPPED (<reason>)
### Captured            screen · entry command · ios file · android file · trees
### Divergences observed   <described, not judged>
### Deep links          route · command · landed on · expected · match
### Measurements        metric · device · runs · each value · source | not measured (<reason>)
### Lifecycle checks    process death android: restored | lost | SKIPPED (kill did not land) | not run · ios: <same, which way> · upgrade: clean | failed at <step> | not run
### Settings put back   <list>
### Not determined by this run
```

No sentence about the running app without a file behind it. `platform-conventions-audit`, `mobile-a11y-scan`, `mobile-lifecycle-scan`, `offline-sync-scan` and `@device-performance-auditor` read these.
