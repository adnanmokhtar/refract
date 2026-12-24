---
name: deep-linking
description: "Pattern: every way into the app except the icon. Links, verified web links, push taps and QR codes go through one parser that checks the values, the session and the record before it opens a screen."
kind: ai-pattern
pack: mobile
---

# Pattern: Deep linking

> **Hard rule.** Every entry (scheme, web link, push payload) goes to ONE function that returns a screen and checked values, then to one place that waits for the navigator and the session. No handler opens a screen itself. Values from a link are untrusted input.

**Use it** when anything outside the app opens a screen: push, email, SMS, share sheet, QR, NFC. **Not** for an internal tool with no such entry.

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

Pages: [Apple](https://developer.apple.com/documentation/xcode/supporting-associated-domains), [Android](https://developer.android.com/training/app-links/verify-android-applinks). Flutter: `app_links` (`uni_links` is discontinued) or the router's own.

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
- **Deleted record:** the screen says so, with a way to the list.
- **Permission refused:** the screen's own refused path.
- **Old app, new link:** a sensible screen and an offer to update.
- **A URL inside a link:** allowed only from your own list; never opened or run as it is.
- **Data on arrival** is fetched again.

## Test

Each route: cold, in the background, open × signed in, signed out, expired × good, broken, someone else's.

```
xcrun simctl openurl booted "https://example.com/orders/123"
adb shell am start -W -a android.intent.action.VIEW -d "https://example.com/orders/123"
adb shell pm get-app-links <application.id>        # verified, or it opens the browser
```

Push: Expo's push endpoint with `data`, or FCM HTTP v1 `messages:send` (the old `/fcm/send` is gone). `device-harness` opens every row.

## Mistakes

- `navigate()` in a notification handler: nothing happens on a cold start.
- Association file and app list differ: links open in the browser. Check again after each release.
- Links built by joining text; screen names repeated in the parser.

Whole-repository check: `mobile-lifecycle-scan` § 5.
