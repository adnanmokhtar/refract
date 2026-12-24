---
description: "Use when a mobile app is too large or starts slowly: measures the release build, finds the heaviest code, native libraries and assets, looks for every case of the same waste, and reports before and after. Not for one slow screen (/mobile-audit --classes=perf) or server latency."
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task]
---

# /optimize-bundle

Measure the **release** build, name the kind of waste, find every case of it, propose, and measure again. A size nobody measured is written `not measured`.

## Published limits

Everything else is the project's own budget.

| Limit | Value | Page |
|---|---|---|
| Play, warning on mobile data (does not block) | above 200 MB | [Play app size limits](https://support.google.com/googleplay/android-developer/answer/9859372) |
| Play, base module | 500 MB | same |
| Play, old APK format | 100 MB | same |
| Apple, whole app uncompressed | 4 GB | [Apple maximum build file sizes](https://developer.apple.com/help/app-store-connect/reference/maximum-build-file-sizes) |
| Apple, all `__TEXT` sections, built for iOS 9 or later | 500 MB | same |
| Android, start-up called excessive | cold 5 s, warm 2 s, hot 1.5 s | [vitals launch time](https://developer.android.com/topic/performance/vitals/launch-time) |

16 KB pages are a rebuild rule, not a size: `store-compliance-scan` § The dated store gates, G16.

## 1. Agree the target

Platforms; the project's size and start-up budget with the device it is measured on; what must not be touched. No budget: measure first, then propose one.

## 2. Measure

Run `app-size-scan`; its Measure table has the tool for each stack. Record the download size, the JS or Dart code, native code, assets. Check first that the release settings are on (shrinking, resource shrinking, Hermes or the release mode): a switched-off shrinker is the cheapest find.

Start-up belongs to `@device-performance-auditor`, on a named device. A smaller app is not a faster start until measured.

## 3. Find the waste

For each of the heaviest items name its **kind**, then search the whole repository for that kind and count: a whole library for one function, one library in two versions, code for a feature that is gone, a picture larger than any screen shows, an uncompressed image or font, native code for processors nobody ships to, a development tool in the release.

One case found usually means more. A proposal that fixes one of N is not finished.

Before proposing to swap or remove: read every call site. Is the replacement equal for each (time zones, locales, names built at run time)? Never drop a language, screen or feature without the user's word.

## 4. Report

Write `ai/runtime/bundle-audit-<date>.md`. Every number comes from the build.

```
## Bundle audit — <platform> — <date>
Build: <artifact, version, release settings on or off>
### Current state         app <MB> · JS/Dart <MB> · native <MB> · assets <MB> · cold start <ms, device, runs | not measured>
### Heaviest              | Item | Kind | Size | Share | Places | Used for |
### Proposals             | # | Change | Places | Saving, measured or estimated | Effort | What could break |
### Left alone            <item, why>
```

Order by saving against effort. Say which savings are estimates.

## 5. When the user picks some

One change at a time. Build the release again, measure the same way, open every feature that used what was removed. A regression: undo that change, not the batch. Changes above 100 KB go in their own pull request. Then:

```
## /optimize-bundle — audit complete
Audit report: ai/runtime/bundle-audit-<date>.md
size: <now> → <target | after>   cold start: <now> → <target | after>
Proposals: <count>, applied <n>   Next: <row numbers>
```

A smaller JS bundle also makes an OTA update smaller (`ota-updates`).
