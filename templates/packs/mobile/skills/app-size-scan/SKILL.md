---
name: app-size-scan
description: "Finds what makes a mobile app large to download: shrinking off, emulator ABIs, unused or huge assets, whole-library imports, debug symbols, unused packages. React Native, Expo, Flutter, Android, iOS. Not for slow start-up (mobile-perf-scan)."
kind: skill
pack: mobile
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: app-size-scan

A finding names the config or code line, the release artifact it makes bigger, and the size **before and after on the same kind of artifact**, or the command that would measure it. Never state a saving that was not measured, use a debug build, or compare a universal APK with a bundle.

`bash scripts/app-size-scan.sh <root>` from this skill's folder: group `0` versions, `1` to `7` the classes. A Gradle convention plugin or `buildSrc` can turn shrinking on for every module, a picture can be loaded by a built name, and a native package can be used with no import: read before you accuse. Without Bash: read every Gradle file, `Podfile`, app config, package list and release lane, and list the asset folders with their sizes.

## Classes

1. **Shrinking off** in an application module: `minifyEnabled false`, React Native's `enableProguardInReleaseBuilds = false`, no release block, `proguard-android.txt` (gone in the Gradle plugin 9.0). Safe: a library module; `optimization { enable = true }` (plugin 9.3 and later). High. Proof also needs the release smoke test with shrinking on.
2. **Native code.** `x86`, `x86_64` in what users install, a universal APK, `useLegacyPackaging true`. Safe: a bundle for Play; Chromebooks in scope. Medium.
3. **Assets.** Used nowhere; larger than display size × screen scale; `@3x` files outside an iOS asset catalog. Medium by measured bytes.
4. **Bundle content.** `moment`, all of `lodash`, a full icon set for a few glyphs. Medium.
5. **Engine and symbols.** Hermes off (high); `flutter build` with no `--split-debug-info`; Release with `DEAD_CODE_STRIPPING = NO` or `STRIP_INSTALLED_PRODUCT = NO`. Do the split symbols reach the crash tracker? Medium.
6. **Packages nothing imports.** Safe: autolinked, a peer, a Babel, Metro or config plugin. Low until measured.
7. **An APK uploaded to Play.** Medium. A bundle is the format.

## Measure

| Stack | Artifact | What is inside |
|---|---|---|
| Expo | `eas build`, `npx --no expo export` | `EXPO_ATLAS=true npx --no expo export`, then `npx --no expo-atlas .expo/atlas.jsonl` |
| React Native | the release bundle (measure the Hermes `.hbc`) | `npx --no react-native-bundle-visualizer`, `npx --no source-map-explorer <bundle> <bundle>.map` |
| Flutter | `flutter build appbundle`, `ipa` | `--analyze-size` (an APK needs `--target-platform`), DevTools App Size |
| Android | `./gradlew :app:bundleRelease` | Android Studio's Analyze APK; `bundletool get-size total --apks=<app>.apks` for one device |
| iOS | Archive, `.ipa` | the App Thinning Size Report from an export with `thinning`. `xcrun altool` gives no size |
| Assets | the files | `cwebp`, `pngquant`; `ffprobe` for video |

`/optimize-bundle` uses this table and applies the cuts. Shape: *Release-artifact size delta* in [`mobile-platform-and-store.md`](../../../../snippets/proof-oracles/mobile-platform-and-store.md). Settled cases: [`precedents/mobile.md`](../../../../snippets/precedents/mobile.md) § 3, § 35, § 41, § 53, § 94 to § 97. The build cannot run here: `unconfirmed` with the commands, no estimate. A high row needs a second reader ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)). 16 KB alignment is `store-compliance-scan` §7.

## Output

```
<file:line>  high  §1 shrinking  <artifact, what is shipped for nothing>. Fix: <change>. Size: <before> → <after> (<artifact>) | unconfirmed: <commands>
§1 1 found · §2 none · … · not run: <why>
```
