---
name: mobile-lifecycle-scan
description: "Use when asked why a mobile app loses input, crashes on a link, stops working in the background, misses a push or hangs on a bad network, or to check a screen, service, permission, HTTP client, link, push or OTA change before release. React Native, Expo, Flutter, Android, iOS."
kind: skill
pack: mobile
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: mobile-lifecycle-scan

The app does not own its process. The system kills it in the background, takes permissions back, opens it from a link or a push when it is not running, runs background work when it likes, and may load new JavaScript under an old binary. Each class is a gap between what the code assumes and what the system does.

A candidate is a finding when it ships; the version makes it true (merged `targetSdk`, React Native, Expo SDK, Flutter, iOS target); the **effective** config agrees (merged manifest, signed entitlements, prebuild output: libraries add services and permissions); nothing already handles it; and the event really happens to users.

In an Expo project with `android/` and `ios/` ignored by git, the fix goes to `app.json`, `app.config.*` or a config plugin.

## Run it

`bash scripts/mobile-lifecycle-scan.sh <root>` from this skill's folder. Group `0` versions, `1` to `7` the classes. A row tagged `1a` to `7d` means "used here, its partner is missing". Read the shared HTTP client before its call sites.

Without Bash: read every manifest, plist and app config, the client, push and link modules, each task or service, and every screen with input, and put each class's questions to it. Do it **per app and per platform**: the second one is where the gap is.

## Classes

### 1. State lost when the process dies
Typed text, a checkout step or a filter held only in `remember`, `@State`, a `ViewModel` with no `SavedStateHandle`, or a component's `useState`; a Flutter app with no `restorationScopeId`; a restored screen that needs a singleton which is now null. Also work that outlives its owner: `setState` after an `await` with no `mounted` check, `collect` with no `repeatOnLifecycle`, `GlobalScope`. React Native on Android needs `RNScreensFragmentFactory` in `MainActivity`. Safe: `rememberSaveable`, `@SceneStorage`, a saved draft; a scroll offset or a cache re-read. High for typed input, checkout or a crash on return; else medium.

### 2. Background work the system stops
- A foreground service with no type (crashes at target 34), a `dataSync` or `mediaProcessing` one with no `onTimeout` (killed at target 35), one started from `BOOT_COMPLETED`.
- An exact alarm with no `canScheduleExactAlarms()`; a wake lock with no timeout.
- An iOS task id missing from `BGTaskSchedulerPermittedIdentifiers`, or registered twice or late.
- `expo-background-fetch` (deprecated); `defineTask` inside a component; a Flutter entry point with no `@pragma('vm:entry-point')`.
- `setInterval` used as a scheduler. Safe: WorkManager, `expo-background-task`, `BGTaskScheduler`.
High; medium when only the battery pays.

### 3. Permissions
A protected API with no purpose string (iOS kills the app); a request at launch, before the user sees why; no way out after a permanent refusal (`BLOCKED`, `canAskAgain`, `isPermanentlyDenied` never read, no link to Settings); a grant cached in storage; `POST_NOTIFICATIONS` never declared or asked at target 33; full photo access with no partial choice at target 34. Safe: asked on the action, re-checked at each use, the string supplied by a build setting or plugin. High for a crash or a dead end on a main feature; else medium.

### 4. Network with no end
`axios.create` with no `timeout`, `fetch` with no `signal`, `Dio` or `http` with none, a zero timeout. Defaults that never end: axios, `fetch`, dio, Dart `http`, React Native's Android client. OkHttp's own builder (10 s) and `URLSession` (60 s) do end. Then: does the failure reach the screen, or does it spin for ever? One client is one finding. Medium; high on checkout, sign-in and sync.

### 5. Links that crash or arrive too early
A parameter parsed with a call that throws (`!!`, `int.parse`, `JSON.parse`, `decodeURIComponent`) before any check; `redirectSystemPath` that can throw; a link followed before the session is restored; a signed-out user sent to a private screen. Safe: parse or fall back to not found; a guard that keeps the target until sign-in. High. `5d` (an https filter with no `autoVerify`, a custom scheme for sign-in) belongs to `mobile-security-scan`; without the security pack report it tagged `security-class (owner pack not installed)`.

### 6. Push
- Token refresh not handled; the token still registered after logout, so the next person gets the last one's messages (high).
- A tap that opened a closed app is lost: `onNotificationOpenedApp` without `getInitialNotification`.
- A background handler that is a closure, or set inside a component: it never runs in release.
- No Android channel; no `willPresent` on iOS; `aps-environment = development` in the release entitlements.
- The server keeps dead tokens. Safe: the token sent at every launch.

### 7. OTA updates
No `runtimeVersion`, or one that does not change with native code; self-hosted updates that are not signed (critical); `checkAutomatically: NEVER` with no early check of its own; a long `fallbackToCacheTimeout`; CodePush (the service closed on 2025-03-31).

## Prove it

Shapes: [`mobile-lifecycle.md`](../../../../snippets/proof-oracles/mobile-lifecycle.md). Settled cases: [`precedents/mobile.md`](../../../../snippets/precedents/mobile.md) § 9 to § 31, § 50 to § 57. `device-harness` runs the device.

- Process death is: Home, `am kill`, **`ps` shows nothing**, reopen from Recents. Force-stop, `recreate()`, "Don't keep activities" and `terminate()` are other tests.
- Timeout: a test server that never answers; the call must fail in time and the screen must say so.
- Link and push: cold and warm, signed in and out, valid and broken.
- No device: the row stays `unconfirmed` with the steps. Never a pass. A high finding is read again by someone else ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)).

Neighbours: listener leaks `mobile-perf-scan` §7; queued writes and data left after logout `offline-sync-scan`; back gesture and insets `platform-conventions-audit`; store declarations `store-compliance-scan`; the drawn error state `ui-state-scan` (ui-ux).

## Output

```
<file:line>  high  §1 state lost  <what is held where, the event, what the user loses>. Gate: <version line>. Fix: <change>. Proof: <result | unconfirmed: steps>
§1 1 found · §2 none · … · §7 N/A (no OTA) · not run: <why>
```
