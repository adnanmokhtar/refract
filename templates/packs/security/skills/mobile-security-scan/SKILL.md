---
name: mobile-security-scan
description: "Checks an Android, iOS, React Native, Expo or Flutter app for security: stored tokens, network trust, exported components, deep links, web views, release flags, secrets shipped in the app. Not for crashes or store rules."
kind: skill
pack: security
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: mobile-security-scan

The app is in the attacker's hands. What the binary holds, the storage keeps, the manifest exports or a web view bridges can be reached by another app, someone on the network, whoever holds the APK or IPA, a page the app loads, or someone with the device or its backup.

**Small target (about 60 files or fewer): read every file whole and put each class to it.** Larger: `bash <this skill's base directory>/scripts/mobile-security-scan.sh <root>`; group **N** feeds class **§N**. `NOT-RUN` was not searched. No Bash: search by hand and mark the class `checked (manual)`.

- Open the stack file: [`react-native`](references/react-native.md) (Expo too), [`flutter`](references/flutter.md), [`android`](references/android.md), [`ios`](references/ios.md).
- Only the **release** build counts, and the merged manifest is the truth: libraries add components. With only source manifests, §3, §4 and §6 rows stay `[report-flagged]`.
- One storage or HTTP wrapper is one finding.

**L1**, a defect for every app: logs, backup, secrets in the package, storage outside the app's folder, plain HTTP, certificate checks, links, intents, web views. **L2**, Hardening unless the project says it follows MASVS L2: a token in the app's private plain storage, no pinning, no screenshot guard. Missing root checks or obfuscation is **never** a finding. Settled verdicts: [`precedents/mobile.md`](../../../../snippets/precedents/mobile.md) § 42 to 48.

## Classes (the number is the §)

1. **Storage, clipboard, screens:** external storage, iCloud key-value sync, an App Group, a file in the backup. A keychain class readable while locked, or one that moves to a new device.
2. **Transport and trust:** code that accepts any certificate, or continues past a TLS error (critical). Local hosts and debug overrides are fine.
3. **Exported components** with no `signature` permission; a received Intent started again; a mutable `PendingIntent` on an implicit Intent; a file provider over the root. The launcher is fine.
4. **Links** that carry a sign-in token, reset or OAuth code on a custom scheme, or https with no `autoVerify`: another app can claim them. PKCE makes an OAuth code Hardening.
5. **Web views:** a page the attacker controls calls a native bridge. The handler checks the origin (`nativeEvent.url`, `frameInfo.securityOrigin`).
6. **Release build, backup, logs:** backup rules cover **both** cloud and device transfer; `get-task-allow` in the store build.
7. **Shipped secrets and crypto:** a **server** secret in the app by any route (`EXPO_PUBLIC_`, `--dart-define`, `buildConfigField`, a `.env` asset): critical. A Gemini key is one; Firebase ids, `pk_live_`, an OAuth client id are not.
8. **Pinning:** a finding only when a pin set has expired (then pinning is absent), has no backup pin, or an L2 app has none on its login host. Never above medium.

**Proof** only on the owner's own debug build, an emulator or a test device, with canary values: [`exploit-payloads.md`](../../../../snippets/exploit-payloads.md) § Mobile, M1 to M8. No device: `SKIPPED`, and the row stays Unconfirmed with its command.

Not here, with the mobile pack: a link that crashes the app → `mobile-lifecycle-scan`; leftovers after logout → `offline-sync-scan`. Without it, a missing first-run keychain wipe is medium in §1.

## Output

```
mobile-security-scan — lanes: flutter, android (merged release manifest); others absent · posture: L1
1. lib/net/http_client.dart:4   [report-with-fix]  critical
   §2 — badCertificateCallback returns true, not behind kDebugMode; a network attacker reads every request.
   Fix: delete the callback. Proof M6. MASWE-0027 · CWE-295
Class coverage: §1 checked (6 hits → 0, 1 Hardening) · §7 checked, 7e blocked (no release build) · … all eight
```

No mobile app: print `no mobile tree: every class N/A`. Each class ends `checked`, `checked (manual)`, `N/A (<reason>)` or `blocked (<reason>)`. A critical or high row needs a second reader ([`finding-verification.md`](../../../../snippets/finding-verification.md)); alone, do that pass last and tag it `self-verified`.
