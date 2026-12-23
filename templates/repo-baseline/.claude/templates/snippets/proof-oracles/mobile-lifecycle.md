# Proof oracles: mobile, lifecycle, permissions, links and push

Read [`../proof-oracles.md`](../proof-oracles.md) first: the rules every proof follows.

Tier **D** is a booted device or emulator, **I** an instrumented or widget test, **A** the shipped artifact (merged manifest, signed entitlements, bundle), **S** a static trace. **No booted device means `SKIPPED`, never PASS**, and a host-only unit test proves no lifecycle, permission, link, push or background fix. Use a release or profile build. Run both platforms the product ships to; one is `PARTIAL`. **[K]** marks a command not re-checked: read the installed version first. Settled questions: [`../precedents/mobile.md`](../precedents/mobile.md).

## Process-death restore

The only Android trigger that kills the process the way the OS does is a **system kill of a
backgrounded app**. `adb shell am kill` only kills a process that is safe to kill, so it is a no-op
on a foreground app; `am force-stop`, Maestro `stopApp` and Android Studio Stop enter the stopped
state and discard saved state by design; "Don't keep activities" keeps singletons alive;
`ActivityScenario.recreate()` keeps the ViewModel. Those three are extra variants, never the test.

```yaml
# Maestro (killApp = am kill on Android)
appId: com.example.app
---
- launchApp
- tapOn: { id: "note_input" }
- inputText: "draft-123"
- pressKey: Home
- killApp
- launchApp: { stopApp: false }
- assertVisible: "draft-123"
```

Shell form: `adb shell input keyevent KEYCODE_HOME`, `adb shell am kill <pkg>`, then
`adb shell ps -A | grep <pkg>` must print nothing (otherwise `SKIPPED (kill did not land)`), then
relaunch from Recents. Instrumented: UiAutomator `device.pressHome()` +
`executeShellCommand("am kill <pkg>")`; Compose `StateRestorationTester` proves `rememberSaveable`
only. Flutter: `tester.restartAndRestore()` (I), then the device run. iOS: background, stop the
process from Xcode, relaunch from the home screen; `terminate()` + `launch()` is a cold start.
React Native has no JS restoration: the oracle is no crash on restore plus every promised draft
reloaded from storage.

## Scheduler trigger

Declaration first (A): the merged manifest carries the service's `foregroundServiceType` and its
`FOREGROUND_SERVICE_<TYPE>` permission; the BG identifiers in `BGTaskSchedulerPermittedIdentifiers`
equal the registered ones (`comm -3` set-difference with constants resolved). Behaviour (D):
`adb shell cmd jobscheduler run -f <pkg> <jobId>`; WorkManager `TestDriver.setAllConstraintsMet`
(I); `adb shell dumpsys alarm` / `dumpsys power` for alarms and wake locks; Doze with
`adb shell dumpsys deviceidle force-idle`; iOS LLDB
`_simulateLaunchForTaskWithIdentifier:` / `_simulateExpirationForTaskWithIdentifier:` on a device
(debug builds only; private API, never shipped); Expo `triggerTaskWorkerForTestingAsync()` (dev
builds).

## Permission-denied flow

Maestro `launchApp: { permissions: { all: deny } }` and `setPermissions` mid-flow; Detox
`launchApp({ permissions })` (iOS only); `adb shell pm revoke <pkg> <perm>` (the OS kills the
process; the relaunch must re-check), `adb shell pm clear-permission-flags <pkg> <perm> user-set
user-fixed`, and `dumpsys package <pkg>` showing `USER_FIXED` for permanently denied; iOS
`xcrun simctl privacy booted revoke <service> <bundle>` [K]. Pass: the feature degrades in place,
the permanently-denied state shows a Settings path, nothing crashes or loops.

## Network never answers

A test server that accepts the connection and never responds: MSW with `delay('infinite')`,
OkHttp `MockWebServer` with a no-response socket policy [K name per version], a `URLProtocol`
stub that never calls back, a Dart `MockClient` returning a never-completing future. Assert the call
fails within the configured timeout (fake clock where the client allows it) and the error state with
a retry renders: not the loader.

## Link, push and OTA matrices

Links: `adb shell am start -W -a android.intent.action.VIEW -d "<url>" <pkg>` after a force-stop
(a true cold start is right here) and backgrounded; `xcrun simctl openurl booted "<url>"`; Maestro
`openLink`; Detox `launchApp({ newInstance: true, url })`. Push: FCM HTTP v1 send to the device token,
`xcrun simctl push booted <bundle> payload.apns`, Detox `sendUserNotification`; after logout, a send
to the old token shows nothing and the server receives `UNREGISTERED` (404). OTA: build binary B1,
add a native module and a JS call, publish with the same runtime version → under the `fingerprint`
policy the update is not offered; publish a tampered or wrongly signed update → rejected; publish one
that throws at first render → rolled back on next launch.

## Class variants

### V152. State lost on process death: process-death restore

- **Proof**: After background + system kill + relaunch from Recents, the screen, its typed input and its flow position are restored; the restore path does not crash
- config change (rotation, dark mode, font scale, locale, fold or resize, multi-window); Android 16 ignores orientation locks at sw600dp+ (`targetSdk` 36)
- Don't keep activities; **background + `am kill` (mandatory)**; permission revoked while backgrounded
- the state of screen N−1, not only the top; a dialog or sheet open at kill time; cursor and focus; scroll position; an in-flight request at kill time (resumes or re-issues idempotently); saved-state size (`TransactionTooLargeException`)
- pass: input, position and selection restored on both platforms; no crash on restore

### V153. Background work: scheduler trigger

- **Proof**: The declared job, service or BG task runs when the OS triggers it, stops within its budget, and is declared where the OS requires
- Doze; App Standby buckets; battery saver; no-network constraint; reboot; app update [K]; force-stop (jobs and alarms cancelled: must be re-scheduled on next launch)
- Android 15 `dataSync` budget reached → `onTimeout`; `BOOT_COMPLETED` start; exact-alarm permission revoked or not restored from backup
- iOS Low Power Mode; app swiped away (BG tasks wait for relaunch); a second `register` of the same id
- pass: the work runs, stops inside its budget, and never crashes the process

### V154. Permissions: permission-denied flow

- **Proof**: Deny, deny twice and revoke-while-backgrounded each degrade in place and reach a Settings path; nothing crashes or loops
- first request; deny once; deny twice (permanent on Android 11+); "Only this time"; revoke in Settings while running; auto-reset after disuse; partial photos (Android 14, iOS limited); approximate location; upgrade from an older `targetSdk`; restore to a new device
- pass: no crash, no loop, a Settings path when permanently denied, a re-check on every use

### V155. Network timeouts: network never answers

- **Proof**: A request held forever fails within the client timeout and the screen renders its error state
- connect never completes; headers never arrive; body stalls mid-stream; DNS hangs; a retry wrapper around the stalled call
- pass: fails within the timeout on every path; the error state and retry render; a write is not silently dropped

### V156. Deep links: link matrix

- {cold, warm, hot} × {logged out, logged in, expired} × {valid, malformed, `javascript:`, foreign host} × {verified https, custom scheme}; a link received during splash or init
- pass: no crash; authed targets go through sign-in and then to the target; malformed input reaches a safe fallback

### V157. Push: push matrix

- **Proof**: Each app state × payload kind is shown, routed on tap, and never delivered to a logged-out account
- {foreground, background, terminated, killed by the system} × {notification, notification + data, data-only} × {before permission, denied, granted later} × token rotation (reinstall, restore, `deleteToken`) × account switch
- pass: shown and routed in every state the product promises; nothing shown for a logged-out account; the server prunes `UNREGISTERED` tokens

### V158. OTA: OTA compatibility

- **Proof**: An update that needs native code absent from the binary is not offered; a tampered update is rejected; a crash at first render rolls back
- same runtime with a new native call; a tampered or unsigned update; a throw at first render; a throw after the recovery window; `NEVER` policy; rollback to the embedded bundle
- pass: incompatible updates are not offered, tampered ones are rejected, early crashes roll back
