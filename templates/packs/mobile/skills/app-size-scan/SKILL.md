---
name: app-size-scan
description: "Use when asked why a mobile app is large to download, or to check a dependency, asset folder, shrink or release build setting before release: shrinking off, emulator ABIs, large or unused assets, whole-library imports, debug symbols, unused packages. React Native, Expo, Flutter, Android, iOS."
kind: skill
pack: mobile
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: app-size-scan

A size fault is a finding when the config or code line, the release artifact it makes bigger, and the size **before and after on the same kind of artifact** (or the command that would measure it) are all named. Never state a saving that was not measured. Never use a debug build, or compare a universal APK with a bundle.

## Run it

`bash scripts/app-size-scan.sh <root>` from this skill's folder. Group `0` versions, `1` to `7` the classes; the 256 KB floor for pictures is a reading aid, the project's budget decides. A Gradle convention plugin or `buildSrc` can turn shrinking on for every module; a picture can be loaded by a built name; a native package can be used with no import: read before you accuse. Without Bash: read every Gradle file, `Podfile`, `gradle.properties`, app config, package list and release lane, and list the asset folders with their sizes.

## Classes

1. **Shrinking off** in an application module: `minifyEnabled false`, React Native's `enableProguardInReleaseBuilds = false`, no release block, `proguard-android.txt` (gone in the Gradle plugin 9.0). Safe: a library module; `optimization { enable = true }` (Gradle plugin 9.3 and later); a plugin that sets it. High. Proof also needs the release smoke test with shrinking on.
2. **Native code.** `x86`, `x86_64` in `abiFilters` of what users install, a universal APK, `useLegacyPackaging true`. Safe: a bundle for Play (one ABI per device); Chromebooks in scope. Medium.
3. **Assets.** Used nowhere; larger than display size × screen scale; `@3x` files outside an iOS asset catalog. Safe: the asset is the product. Medium by measured bytes.
4. **Bundle content.** `moment`, all of `lodash`, a full icon set for a few glyphs. Read the call sites before swapping. Medium.
5. **Engine and symbols.** Hermes turned off; `flutter build` with no `--split-debug-info`; Release with `DEAD_CODE_STRIPPING = NO` or `STRIP_INSTALLED_PRODUCT = NO`. Are the split symbols sent to the crash tracker? Medium; high for Hermes off.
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

`/optimize-bundle` uses this table and applies the cuts. Shape: *Release-artifact size delta* in [`mobile-platform-and-store.md`](../../../../snippets/proof-oracles/mobile-platform-and-store.md). Settled cases: [`precedents/mobile.md`](../../../../snippets/precedents/mobile.md) § 3, § 35, § 41, § 53, § 94 to § 97. The build failed or cannot run here: `unconfirmed` with the commands, no estimate. A high row is read again by someone else ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)).

Neighbours: start-up time of the same import `mobile-perf-scan` §6; 16 KB alignment and store dates `store-compliance-scan` §7.

## Output

```
<file:line>  high  §1 shrinking  <artifact, what is shipped for nothing>. Fix: <change>. Size: <before> → <after> (<artifact>) | unconfirmed: <commands>
§1 1 found · §2 none · … · not run: <why>
```
