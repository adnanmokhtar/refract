---
name: ota-updates
description: "Pattern: updating the JavaScript of an installed app without the store. What may go this way, tying each update to its native build, small groups first, going back, and when a user must update."
kind: ai-pattern
pack: mobile
---

# Pattern: OTA updates

> **Hard rule.** An update over the air carries JavaScript and assets only, runs only on the native build it was made for, is signed when you host it yourself, goes to a small group first, and can be undone in one step. A forced update has a way out.

**Use it** for React Native, Expo and Capacitor apps between store releases. **Not** for native apps, or for any native change.

**Cite:** that the diff is JS and assets only, the runtime version, the rollout step, the way back, where the update is applied.

> **Project-specific block** (Phase 4.6 fills it from `.claude/_extracted-codebase.md § Mobile`)
>
> - **Provider and channels**: `<EAS Update / own server / …>`
> - **Runtime version policy**: `<…>`
> - **Lowest supported version from**: `<config key / header>`
> - **Rollout steps and stop rule**: `<…>`
> - **Going back**: `<command>`

## What may go

| Change | Way |
|---|---|
| Logic, screens, styles, pictures, texts | over the air |
| A native module or its version, an SDK upgrade | store |
| A permission, entitlement, icon, splash | store |

Apple's guideline 2.5.2 covers downloaded code: it may not change what the app does ([guidelines](https://developer.apple.com/app-store/review/guidelines/)). There is no guideline 3.3.2; that is a section of the licence agreement.

## Tie it to the build

An update that calls a native module the installed app lacks crashes at launch. The runtime version must change whenever native code does:

```json
{ "expo": {
    "runtimeVersion": { "policy": "fingerprint" },
    "updates": { "url": "https://u.expo.dev/<project>", "checkAutomatically": "ON_LOAD", "fallbackToCacheTimeout": 0 } } }
```

`appVersion` works only if every native change raises the version. Changing the policy cuts installed apps off until their next store build: ask first.

## Send it

- A small share or a test channel, watch crashes **of that update**, then more. The steps are the project's own.
- Write the stop rule before starting: which number, which limit, who decides.
- **Going back** is publishing the previous update again or moving the channel. Try it once before you need it. An app that crashes at launch may never fetch the fix.

## Apply it

Download in the background, apply at the next start, or after the user taps "restart". Never replace the code under someone who is typing. No long wait at launch.

## When the user must update

The app asks the server for the lowest version it accepts. Below it: a screen that explains, with a link to the store. Only for a removed API, a security fix or damaged data. A native fix cannot be forced this way. The server side is `mobile-api-contract`.

## Providers

- **Expo / EAS Update:** channels, branches, `eas update`, `eas update:rollback`. Read the installed SDK's options (`.claude/references/expo.md`).
- **CodePush:** the hosted service closed on 2025-03-31 ([notice](https://learn.microsoft.com/en-us/appcenter/retirement)). Any `appcenter codepush` command calls nothing. The self-hosted server leaves signing, steps and going back to you.
- **Your own server:** sign the update and check the signature in the app; everything above is yours to build.

## Mistakes

- "It worked on my phone", which has the new native build.
- Everyone at once, on a Friday. A forced update with no way back.
- `checkAutomatically: NEVER` and nothing else that checks.

Whole-repository check: `mobile-lifecycle-scan` § 7. Size of the update: `/optimize-bundle`. Store questions: `@app-store-reviewer`.
