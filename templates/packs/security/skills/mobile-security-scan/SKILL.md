---
name: mobile-security-scan
description: "Use when asked to check an Android, iOS, React Native, Expo or Flutter app for security: stored tokens, network trust, exported components, deep links, web views, release flags, secrets shipped in the app."
kind: skill
pack: security
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: mobile-security-scan

The fault: the app is in the attacker's hands. What the binary holds, the storage keeps, the manifest exports or a web view bridges can be reached by **another app, someone on the network, whoever holds the APK or IPA, a page the app loads, or someone with the device or its backup.**

## Run

1. **Small target (about 60 files or fewer): read every file whole and put each class below to it.** Larger: run `bash <this skill's base directory>/scripts/mobile-security-scan.sh <root>`; group **N** feeds class **§N**, and `NOT-RUN` was not searched. No Bash: search for the words each class names, and mark it `checked (manual)`.
2. Open the file for the stack found: [`react-native`](references/react-native.md) (Expo too), [`flutter`](references/flutter.md), [`android`](references/android.md), [`ios`](references/ios.md). Read versions from the build and lock files first.
3. Only the **release** build counts: not code behind `__DEV__`, `kDebugMode`, `BuildConfig.DEBUG`, `#if DEBUG` or in `src/debug/`. The merged manifest is the truth: libraries add components. With only source manifests, §3, §4 and §6 rows stay `[report-flagged]`.
4. A storage or HTTP wrapper hides the key: list its callers once. One wrapper is one finding.

Say each row whole: *who* uses *what at file:line* in a release build to gain *what*, because *which control* is missing.

**Severity by profile.** **L1**, a defect for every app: logs, backup, secrets in the package, storage outside the app's folder, plain HTTP, certificate checks, links, intents, web views. **L2**, Hardening unless the project says it follows MASVS L2: a token in the app's private plain storage, no pinning, no screenshot guard. **Resilience** (root checks, obfuscation) is never a finding when absent. Settled verdicts: [`precedents/mobile.md`](../../../../snippets/precedents/mobile.md) § 42 to 48.

## Classes

### 1. Storage, clipboard, screens
CWE-312/922. A credential in external or world-readable storage, iCloud key-value sync, an App Group or a file in the backup: high. In private plain storage (AsyncStorage, shared preferences, UserDefaults, a box with no key): L2. A key for the encrypted store that is itself a literal → §7. A keychain class readable while locked, or one that moves to a new device. A one-time code or card number copied with no sensitive flag.

### 2. Transport and trust
CWE-319/295. Code that accepts any certificate or host, or continues past a TLS error: critical. Plain HTTP carrying a credential: high. A global switch opened (Android config, iOS `NSAllowsArbitraryLoads`) or user certificates trusted: medium. Local hosts and debug overrides are fine.

### 3. Exported components
CWE-926/927 · high. An exported activity, service, receiver or provider with no `signature` permission that writes login state, returns data or opens files. A received Intent started again. A mutable `PendingIntent` on an implicit Intent. A file provider over the root. The launcher activity is fine.

### 4. Links
CWE-939 · high when the link carries a sign-in token, reset, OAuth code or payment result on a custom scheme or an https link with no `autoVerify`: another app can claim it. PKCE makes an OAuth code Hardening. A link that opens a signed-in screen, or feeds a web view, with no check.

### 5. Web views
CWE-749. A page the attacker controls can call a native bridge: critical when it gives a token or a payment. File or universal access with outside content: high. Debugging on in release: medium. The handler must check the origin (`nativeEvent.url`, `frameInfo.securityOrigin`).

### 6. Release build, backup, logs
CWE-489/530/532 · high. Debuggable or signed with the debug key; backup on with a credential in the backed-up files and no rules for **both** cloud and device transfer; a credential or a full request body in the device log with no strip in release. `get-task-allow` in the store build: medium.

### 7. Shipped secrets and crypto
CWE-798/321/327/338. A **server** secret in the app (`sk_live_`, an AWS pair, a signing key, a database URL, a Gemini key), by any route: `EXPO_PUBLIC_`, `--dart-define`, `buildConfigField`, a `.env` asset: critical. A literal cipher key, ECB or a fixed IV; a code or token from `Math.random` or `Random()`: high. Firebase ids, `pk_live_`, an OAuth client id are not secrets.

### 8. Pinning and resilience
Inventory. A finding only when a pin set has expired (then pinning is absent), has no backup pin, or an L2 app has none on its login host. Never above medium.

## Fix shape

```xml
<receiver android:name=".TokenReceiver" android:exported="false" />
```

## Proof

Only on the owner's own debug build, an emulator or a test device, with canary values: [`exploit-payloads.md`](../../../../snippets/exploit-payloads.md) § Mobile: M1 components, M2 links, M3 web view, M4 backup, M5 storage and logs, M6 network, M7 bundle, M8 release build. No device: `SKIPPED`, and the row stays Unconfirmed with its command.

## Not here

Committed keystores and rotation → `secret-scan-method`. XSS inside the page → `xss-scan`. Server TLS and logs → `sast-scan`, `data-exposure-scan`. With the mobile pack: a link that crashes the app → `mobile-lifecycle-scan` §5; leftovers after logout or reinstall → `offline-sync-scan` §5; store rules → `store-compliance-scan`. Without it: the crash is low, a missing first-run keychain wipe is medium in §1.

## Output

```
mobile-security-scan — lanes: flutter, android (merged release manifest); others absent · posture: L1
1. lib/net/http_client.dart:4   [report-with-fix]  critical
   §2 — badCertificateCallback returns true, not behind kDebugMode; a network attacker reads every request.
   Fix: delete the callback. Proof M6. MASWE-0027 · CWE-295
Class coverage: §1 checked (6 hits → 0, 1 Hardening) · §7 checked, 7e blocked (no release build) · … all eight
```

No mobile app: print `no mobile tree: every class N/A`. Coverage is `checked`, `checked (manual)`, `N/A (<reason>)` or `blocked (<reason>)`. A critical or high row is confirmed only by a second reader using [`finding-verification.md`](../../../../snippets/finding-verification.md); standalone, do that pass yourself and tag it `self-verified`.
