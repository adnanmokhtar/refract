---
name: release-pipeline
description: "Pattern: from a tag to people's phones. Separate dev, beta and production apps, signing keys held by CI, crash symbols uploaded with the build, beta first, a small share first, and a written reason to stop."
kind: ai-pattern
pack: mobile
---

# Pattern: Release pipeline

> **Hard rule.** CI builds every release from a tag, signs it with keys the repository never holds, and uploads the crash symbols in the same job. It goes to testers first, then to a small share, with a stop rule written before it starts. An installed version cannot be taken back.

**Use it** from the first CI build on. **Not** for whether the store accepts the content (`@app-store-reviewer`), JavaScript updates (`ota-updates`) or servers (devops pack).

**Cite:** the job and the tag, where the keys are, the symbol upload line, the stop rule, and for any store date its row in `store-compliance-scan`.

> **Project-specific block** (Phase 4.6 fills it from `.claude/_extracted-codebase.md § Mobile` and the CI config)
>
> - **Release workflow**: `<file path>`
> - **App ids**: `<dev / beta / prod>`
> - **Keys are in**: `<secret store>`
> - **Testers**: `<TestFlight groups / Play tracks>`
> - **Symbol upload**: `<file:line>`
> - **Rollout steps and stop rule**: `<…>`
> - **Store account**: `<organization / personal, created when>`

## Three apps, not one with a flag

Dev, beta and production have different **ids**, so they sit side by side and never share push tokens, keychain, database or links. One app that switches servers at run time ends with a test push on a customer's phone.

## Keys

- **Android:** Play App Signing holds the signing key; yours is only the upload key, and Google can replace it if lost ([Play](https://support.google.com/googleplay/android-developer/answer/9842756)).
- **Apple:** certificates, profiles and an App Store Connect API key, all in CI's secret store.
- One found in the repository: replace it now, then remove it. The template `debug.keystore` is not one.
- Fewer people can release than can merge.

## The job

```yaml
on: { push: { tags: ['v*'] } }
concurrency: { group: mobile-release, cancel-in-progress: false }
jobs:
  android:
    steps:
      - run: ./gradlew bundleRelease -PversionCode=${{ github.run_number }}   # one source for the number
      - run: ./scripts/upload-mapping.sh app/build/outputs/mapping/release/mapping.txt   # fails the job
      - run: bundle exec fastlane supply --track internal --aab app/build/outputs/bundle/release/app-release.aab
```

**Symbols belong to the build.** Without the dSYM files or `mapping.txt` a crash reads `a.b.a` ([Android](https://developer.android.com/studio/build/shrink-code), [Crashlytics](https://firebase.google.com/docs/crashlytics/get-deobfuscated-reports)). A failed upload fails the job. Keep them as long as anyone may still run that version.

## Store dates

They are kept once, in `store-compliance-scan` § The dated store gates. Put those that apply on the release calendar. One more, visible in no file: a **personal Play account created after 2023-11-13** needs a closed test with 12 testers for 14 days in a row before production ([Play](https://support.google.com/googleplay/android-developer/answer/14151465)). Find out in week one.

## Testers first

Also for one line. TestFlight: 100 internal, 10,000 external testers, 90 days per build, and the first build for external testers is reviewed ([Apple](https://developer.apple.com/help/app-store-connect/test-a-beta-version/testflight-overview)). They find what only real phones show: upgrading over the old version, push, links, permission dialogs.

## A small share first

- You choose the steps; Play raises nothing by itself ([Play](https://support.google.com/googleplay/android-developer/answer/6346149)). Write yours above.
- **Stop rule:** which number, which limit, over how long, who decides.
- Watch the **new version alone**; the average hides it.
- Stopping gives it to nobody new. Those who have it keep it: plan the next version at once.

## Which way to fix

Server, then a switch, then an OTA update, then the store: take the first that can carry the change. Native code, a permission or an SDK needs the store.

## Mistakes

- A build from someone's laptop. A key committed "for now". Version numbers typed in two places.
- Straight to production, to everyone. "We will watch it" as the stop rule, or a limit invented during the incident.
- A store date found on the day of submission.

**Next to it:** `permissions` (declarations), `mobile-api-contract` (switches, versions), `/optimize-bundle` (size), `device-harness`.
