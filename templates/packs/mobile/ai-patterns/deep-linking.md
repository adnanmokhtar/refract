---
name: deep-linking
description: "Pattern: opening the app from a link, a verified web link, a push tap or a QR code, through one parser that checks the values, the session and the record before any screen opens."
kind: ai-pattern
pack: mobile
---

# Pattern: Deep linking

> **Hard rule.** Every entry (scheme, web link, push payload) goes to ONE function that returns a screen and checked values, then to one place that waits for the navigator and the session. No handler opens a screen itself. Values from a link are untrusted input.

**Cite per route:** the parser entry, the platform declaration, the session check.

> **Project-specific block** (Phase 4.6 fills it from `.claude/_extracted-codebase.md § Mobile`)
>
> - **Scheme and domains**: `<app:// , https://…>`
> - **iOS associated domains / Android verified links**: `<lists>`
> - **Parser and waiting place**: `<file paths>`
> - **Push handler**: `<file path>`
> - **Routes**: `<list>`

## Three ways in

| Way | Declared in | Good for |
|---|---|---|
| Custom scheme | `CFBundleURLTypes`; an intent filter; Expo `scheme` | links inside your own app. Any app can claim it: never for sign-in |
| Verified web link | `applinks:` and `/.well-known/apple-app-site-association`; `autoVerify="true"` and `/.well-known/assetlinks.json` with the **release** certificate's fingerprint | everything you share |
| Push tap | the payload's route and ids | `push-notifications` hands it here |

Pages: [Apple](https://developer.apple.com/documentation/xcode/supporting-associated-domains), [Android](https://developer.android.com/training/app-links/verify-android-applinks). Flutter: `app_links` (`uni_links` is discontinued) or the router's own. When the association file and the app's list differ, links open in the browser: check again after each release.

## One path

```ts
export function parseEntry(raw: string | PushData): Target {
  const r = EntrySchema.safeParse(toParts(raw));            // never JSON.parse / parseInt that can throw
  return r.success ? r.data : { screen: 'Home', notice: 'link.unknown' };
}

export async function open(target: Target) {
  await navigatorReady;                                      // cold start: the tap comes first
  if (needsSession(target) && !(await session.restored())) {
    pending.save(target);                                    // kept through sign-in, then opened
    return navigate('SignIn');
  }
  navigate(target.screen, target.params);
}
```

## Defensive patterns

- **Signed out:** keep the target, sign in, go there. Dropping it is the common fault.
- **Another account's record:** the server refuses; show "not available", not a crash.
- **Deleted record, or a refused permission:** the screen says so, with a way on.
- **Old app, new link:** a sensible screen and an offer to update.
- **A URL inside a link:** allowed only from your own list; never opened or run as it is.

## Test

Each route: cold, in the background, open × signed in, signed out, expired × good, broken, someone else's.

```
xcrun simctl openurl booted "https://example.com/orders/123"
adb shell am start -W -a android.intent.action.VIEW -d "https://example.com/orders/123"
adb shell pm get-app-links <application.id>        # verified, or it opens the browser
```

Push: Expo's push endpoint with `data`, or FCM HTTP v1 `messages:send` (the old `/fcm/send` is gone). `device-harness` opens every row. Whole-repository check: `mobile-lifecycle-scan` § 5.
