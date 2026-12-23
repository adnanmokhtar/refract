---
name: store-compliance-scan
description: "Use when asked whether the App Store or Google Play will accept an app, why a build was rejected, or to check readiness to submit: privacy manifest, purpose strings, tracking consent, account deletion, sign-in options, target SDK, 16 KB pages, data forms, in-app purchase. Dated gates; release blockers, not security."
kind: skill
pack: mobile
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: store-compliance-scan

The store reads the **built** app. A row is a finding when the app ships to that store in a release build, the effective config agrees, the gate applies on **today's date**, no exception covers it, and a probe on the artifact (or the flow on a device) shows it. Otherwise it is `unconfirmed` with the probe.

Each row has one axis, never a security severity: **HARD-BLOCK** (the upload is refused), **REJECTION** (a reviewer applies a rule), **PENALTY** (less visibility after release), **SCHEDULE** (dated, not in force: say the days left), **VERIFY** (left to judgement).

## The dated store gates

The pack's only copy, read on **2026-10-05**: quote a row "per the page as of 2026-10-05". After 90 days read the page again first. Pages: [`references/gate-pages.md`](references/gate-pages.md).

| # | Store | Gate | In force | Axis | § |
|---|---|---|---|---|---|
| G1 | Play | New apps and updates target API 36 (Wear OS, Automotive 35; TV, XR 34) | 2026-08-31, extension to 2026-11-01 | HARD-BLOCK | 6 |
| G2 | Apple | Built with Xcode 26 and an iOS 26 SDK or later | 2026-04-28 | HARD-BLOCK | 6 |
| G3 | Apple | Deployment target iOS 13 or later | 2026-09-09 | HARD-BLOCK | 6 |
| G4 | Apple | A declared reason for each required-reason API | 2024-05-01 | HARD-BLOCK | 1 |
| G5 | Apple | Listed SDKs ship their own privacy manifest, signed when binary | new apps, updates that add the SDK | REJECTION | 1 |
| G6 | Apple | New age-rating answers (not in the repo) | 2026-01-31 | HARD-BLOCK | none |
| G7 | Apple | Account deletion inside the app where accounts are created; Sign in with Apple tokens revoked (5.1.1(v)) | 2022-06-30 | REJECTION | 4 |
| G8 | Play | Deletion in the app **and** a web link in Data safety | after 2024-05-31 | REJECTION | 4 |
| G9 | Apple | Clear purpose strings (5.1.1); tracking only after consent, never as a condition (5.1.2(i)); an equivalent login beside a third-party one (4.8); purchase through the store for digital goods, US storefront may link out (3.1.1) | in force | REJECTION; VERIFY for 4.8, 3.1.1 | 2, 3, 5, 9 |
| G10 | Play | Data safety form and privacy policy, SDKs included | in force | REJECTION | 8 |
| G11 | Play | `READ_MEDIA_IMAGES`, `READ_MEDIA_VIDEO` only for core use, declared; else the photo picker | 2025-05-28 | REJECTION | 2 |
| G12 | Play | `AD_ID` declared when the advertising id is used (target 33 and later) | 2022-04-01 | VERIFY | 3 |
| G13 | Play | `QUERY_ALL_PACKAGES` only for core use, declared | in force | REJECTION | 2 |
| G14 | Play | Each foreground-service type declared in Play Console (target 34 and later) | in force | REJECTION | 2 |
| G15 | Play | Billing Library 8 or later | 2026-08-31, extension to 2026-11-01 | HARD-BLOCK | 9 |
| G16 | Play | 16 KB pages for 64-bit apps at target 35 and later | 2027-02-01 | SCHEDULE | 7 |
| G17 | Play | Limits on memory, bitmap memory, and code optimised by R8 | February 2027 | SCHEDULE, then PENALTY | other skills |
| G18 | Play | Sign-in restored on a new device (Restore Credentials) | April 2027 | SCHEDULE, then PENALTY | 4 |

Past an extension's date a row is HARD-BLOCK. Before it: HARD-BLOCK "unless the extension was granted".

## Run it

`bash scripts/store-compliance-scan.sh <root>` from this skill's folder. Group `0` versions, `1` to `9` the classes. No merged manifest: what a library adds is unknown. Without Bash: read each app config, manifest, plist, entitlements and privacy file, the dependencies, the CI release lane, and the sign-up, login, account and purchase screens, **once per app and store**.

## Classes

1. **Privacy manifest.** Swift or ObjC code that reads user defaults, file times, boot time, disk space or active keyboards with that category missing from the manifest the app ships, or no manifest at all. The reason codes are there. Expo: `ios.privacyManifests`. Each listed SDK needs its own. Safe: a model field that only shares the name.
2. **Declarations against use.** A purpose string that is empty, "TODO" or says nothing of the feature; a declared key nothing uses; a restricted permission with no core use; service types to declare. Safe: supplied by a build setting or plugin; removed with `tools:node="remove"`.
3. **Tracking.** The advertising id or an ad or attribution SDK with no consent request, or started before the answer; a request with no usage string; a manifest that says `NSPrivacyTracking` false beside a tracking SDK; a feature given only to those who allow. Android: `AD_ID` removed while code reads it.
4. **Accounts.** Accounts can be created and not deleted in the app; deletion that only deactivates or sends an email; Apple tokens never revoked (read the server, else `unconfirmed`).
5. **Login.** A third-party login as the main way in with no equivalent (name and email only, private email, no ad tracking). VERIFY: 4.8 does not demand Sign in with Apple. Safe: only the company's own accounts, education, government id.
6. **Target and build.** The value that ships is below G1, G2 or G3. Merged manifest beats `build.gradle`; `expo-build-properties` beats Expo's default; the release lane's Xcode is in CI.
7. **16 KB pages.** Native code (its own, or React Native, Flutter, an SDK) with the Android Gradle plugin under 8.5.1, an NDK under r28 with no page-size flag, or a ready-made `.so` not aligned. Kotlin only: fine.
8. **Data forms.** An SDK that collects while the manifest's collected types are empty, or the form says otherwise. The forms are outside the repo: list the SDKs for `@app-store-reviewer`.
9. **Payments.** A web checkout for something digital; one-time purchases or subscriptions with no Restore; the Billing Library below G15, also inside a plugin. Safe: physical goods and services (3.1.5).

## Prove it

```
aapt2 dump badging app.apk | rg "targetSdkVersion|uses-permission"
zipalign -c -P 16 -v 4 app.apk                       # "Verification successful"
plutil -p Payload/App.app/Info.plist | rg "DTXcode|DTSDKName|MinimumOSVersion"
plutil -p Payload/App.app/PrivacyInfo.xcprivacy      # and each framework's
```

On the artifact that will be uploaded (a bundle: `bundletool build-apks --mode=universal`). Flows: delete the account, deny tracking on a fresh install, restore a purchase on a second device. Shapes: [`mobile-platform-and-store.md`](../../../../snippets/proof-oracles/mobile-platform-and-store.md). Settled cases: [`precedents/mobile.md`](../../../../snippets/precedents/mobile.md) § 3, § 6, § 18, § 24, § 25, § 49, § 52, § 80 to § 83. No artifact or no tool: `unconfirmed`, never "store ready". `@app-store-reviewer` reads the live page and decides ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)).

Neighbours: a missing purpose string is also a crash (`mobile-lifecycle-scan` §3, print once with both); stored tokens and open components `mobile-security-scan` (security); size `app-size-scan`.

## Output

```
<file:line>  HARD-BLOCK  §6 target  G1, per the page as of <date>, <n> days  <the shipped value and where it was read>. Fix: <change>. Probe: <result | unconfirmed: command>
§1 1 found · §2 none · … · not run: <why>
```
