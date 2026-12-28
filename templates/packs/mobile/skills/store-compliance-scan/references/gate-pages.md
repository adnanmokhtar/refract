# Pages behind the store gates (G1 to G4, G6, G7, G15, G16 read 2026-12-28; the rest 2026-10-05)

| Gate | Page |
|---|---|
| G1 | developer.android.com/google/play/requirements/target-sdk |
| G2, G3, G4, G6 | developer.apple.com/news/upcoming-requirements |
| G4 | developer.apple.com/documentation/bundleresources/describing-use-of-required-reason-api |
| G5 | developer.apple.com/support/third-party-SDK-requirements |
| G7 | developer.apple.com/support/offering-account-deletion-in-your-app |
| G8 | support.google.com/googleplay/android-developer/answer/13327111 |
| G9 | developer.apple.com/app-store/review/guidelines |
| G10 | support.google.com/googleplay/android-developer/answer/10787469 |
| G11 | support.google.com/googleplay/android-developer/answer/14115180 |
| G12 | support.google.com/googleplay/android-developer/answer/6048248 |
| G13 | support.google.com/googleplay/android-developer/answer/10158779 |
| G14 | support.google.com/googleplay/android-developer/answer/13392821 |
| G15 | developer.android.com/google/play/billing/deprecation-faq |
| G16 | developer.android.com/guide/practices/page-sizes |
| G17, G18 | Android Developers blog, 2026-08-26 |

Not read again: Android developer verification for apps installed outside Play in Brazil, Indonesia, Singapore and Thailand from 2026-09-30. Report it as VERIFY.

Where declarations live:

| Stack | Declared in | Read as shipped |
|---|---|---|
| Expo | `app.json` or `app.config.*`: `ios.infoPlist`, `ios.privacyManifests`, `android.permissions`, `blockedPermissions`, `expo-build-properties` | the prebuild output, then the build |
| React Native | `ios/<App>/Info.plist`, `PrivacyInfo.xcprivacy`, `android/app/src/main/AndroidManifest.xml`, `android/build.gradle` | `android/app/build/intermediates/merged_manifests/release/`, the archive |
| Flutter | `ios/Runner/`, `android/app/build.gradle(.kts)` | `build/app/intermediates/merged_manifests/release/`: the only place `flutter.targetSdkVersion` is a number |
| Android | the manifest, Gradle files, `libs.versions.toml` | `build/intermediates/merged_manifests/<variant>/`. Lint: `ExpiredTargetSdkVersion`, `Aligned16KB`, `QueryAllPackagesPermission`, `PhotoAndVideoPolicy`, `ForegroundServicesPolicy`, `BackgroundLocationPolicy` |
| iOS | `Info.plist` or `INFOPLIST_KEY_*`, `PrivacyInfo.xcprivacy`, `Podfile`, `Package.swift`, CI and Fastlane | the built `Info.plist`, the Organizer's privacy report |

Required-reason API codes (Apple, `NSPrivacyAccessedAPIType`):

| Category | Codes |
|---|---|
| UserDefaults | CA92.1, 1C8F.1, C56D.1, AC6B.1 |
| FileTimestamp | DDA9.1, C617.1 (files inside the app's container), 3B52.1, 0A2A.1 |
| SystemBootTime | 35F9.1, 8FFB.1, 3D61.1 |
| DiskSpace | 85F4.1, E174.1 (check before writing), 7D9E.1, B728.1 |
| ActiveKeyboards | 3EC4.1, 54BD.1 |
