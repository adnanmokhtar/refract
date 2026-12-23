---
name: native-bridge-audit
description: "Use when asked why a native module, TurboModule, Expo module or Flutter channel hangs, crashes on one platform or breaks after an upgrade, or to check bridge code before release: calls nobody answers, errors that never return, blocking sync methods, listeners left alive, removed React Native APIs."
kind: skill
pack: mobile
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: native-bridge-audit

JavaScript or Dart and native code share no type system at the boundary. A finding quotes **both sides** with their `file:line` (or says which side is missing), for **each platform the app ships**. One platform read is `PARTIAL`, never "clean".

React Native 0.82 and later run only the New Architecture; `newArchEnabled=false` is ignored. So "migrate to it" is noise there, and a legacy module still runs, untyped. A codegen module that does not match fails the build: not a finding.

## Run it

`bash scripts/native-bridge-audit.sh <root>` from this skill's folder. Group `0` versions, `1` to `7` the classes; `2a` and `2b` are calls minus answers, per root and platform. A module may live in `node_modules` or a plugin: read its native folder before you call it unanswered. Names built at run time need reading. Without Bash: list every `NativeModules.x.y`, spec method and `invokeMethod('…')`, then find its answer in the Kotlin or Java **and** the Swift or ObjC side.

## Classes

1. **Legacy surface** (0.82 and later). `NativeModules.X`, `ReactContextBaseJavaModule` with no spec, `requireNativeComponent`, a dead flag that makes the team think the old mode is on. `NativeModules.X?.` turns a crash into silence, which is worse on a payment. Medium; high for an unmaintained package on a main flow. Fix: a `Native*.ts` spec with `TurboModuleRegistry.getEnforcing`.
2. **Called, not answered.** A method one platform lacks, a channel name spelled two ways, an argument or key read under another name, an event nobody emits. Safe: guarded by platform with a fallback; Pigeon. High.
3. **An error that never returns.** A `catch` that logs and neither resolves nor rejects, an early return, a Flutter handler with no final `notImplemented`, a promise settled twice. High: the screen waits for ever.
4. **Blocking work.** `isBlockingSynchronousMethod`, a sync spec method or a main-queue module that touches disk, network, Keychain or a database; views touched off the UI thread. Safe: returns a constant or a cached value. High at start or on input, else medium.
5. **Alive after teardown.** A listener, sensor, receiver, executor or timer with no `invalidate()`; `onCancel` that removes nothing; an `Activity` held. Medium; high when it holds an `Activity` or calls a dead context.
6. **Removed APIs**, by the locked version. `InteractionManager` (no delay from 0.80, gone in 0.87; use `requestIdleCallback`); deep imports from `react-native/Libraries/` (closed in 0.87); `addUIBlock`, `RCTEnableTurboModule`, `onCatalystInstanceDestroy` (deprecated); `AppState.removeEventListener` (gone). High where it breaks the build, medium one version ahead.
7. **WebView bridges** (`addJavascriptInterface`, `onMessage` with no origin check, `WKScriptMessageHandler`, `JavaScriptChannel`): `mobile-security-scan`. Without the security pack: report here, tagged `security-class (owner pack not installed)`.

## Prove it

*Bridge contract test* in [`mobile-platform-and-store.md`](../../../../snippets/proof-oracles/mobile-platform-and-store.md): the methods called equal the methods each platform answers; each failure path rejects in time; a sync method passes the main-thread tripwire. §1 and §6: the build on the locked version. No runtime for a platform: `unconfirmed`, never a pass. Settled cases: [`precedents/mobile.md`](../../../../snippets/precedents/mobile.md) § 3, § 50, § 51, § 89 to § 93. A high row is read again by someone else ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)).

Neighbours: general thread cost `mobile-perf-scan` §4; a permission behind the bridge `mobile-lifecycle-scan` §3; whether a bridge should exist `@mobile-architect`.

## Output

Run by name, it also writes `ai/audits/bridge-audit-<module|all>-<date>.md`.

```
<call file:line> ↔ <native file:line | absent on ios>  high  §2 contract  <what the user sees, on which platform>. Gate: <version>. Fix: <change>. Proof: <test | unconfirmed: test>
Platforms read: android, ios · §1 1 found · §2 none · … · not run: <why>
```
