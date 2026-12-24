---
name: push-notifications
description: "Pattern: push on the client. Asking for it, sending the token to the server and taking it back at logout, Android channels and iOS categories, showing it while the app is open, and the three ways a tap arrives. deep-linking opens the screen."
kind: ai-pattern
pack: mobile
---

# Pattern: Push notifications

> **Hard rule.** Ask at a moment that makes sense, never at launch. Send the token to the server with user and device, again whenever it changes, and remove it at logout and when the provider says it is dead. Every Android notification has a channel. Handle a tap when the app was open, in the background and closed. The tap goes to `deep-linking`.

**Use it** for anything sent through APNs, FCM or Expo. **Not** for reminders the phone makes itself (they still need a channel).

**Cite:** the request and what triggers it, the token's upload, both removals, the channel, the foreground handler.

> **Project-specific block** (Phase 4.6 fills it from `.claude/_extracted-codebase.md § Mobile`)
>
> - **Provider**: `<APNs / FCM / Expo / OneSignal>`
> - **Token upload and endpoint**: `<file, POST /devices>`
> - **Removal**: `<logout handler, dead-token job>`
> - **Channels / categories**: `<lists>`
> - **While the app is open**: `<file path>`

## Asking

- **Android 13 and later:** declare `POST_NOTIFICATIONS` and ask. A refusal blocks every channel. An app that targets 32 or lower does not choose the moment: the system asks at the first channel, and one refusal is final until reinstall or a higher target ([Android](https://developer.android.com/develop/ui/views/notifications/notification-permission)).
- **iOS:** one dialog. `provisional` delivers quietly with no dialog, then ask for more.
- First say what the user gets ("Know when your order ships"), after the action that makes it useful. Refused: carry on, and offer the Settings screen.

## The token

```ts
export async function syncPushToken(user: User) {            // at every launch, and on refresh
  const token = await messaging.getToken();
  await api.devices.upsert({ userId: user.id, deviceId, token, platform });   // replaces this device's row
}
export async function signOut() {
  await api.devices.remove(deviceId).catch(outbox.keep);     // the next person must not get these
  await messaging.deleteToken();
  await clearSession();
}
```

The server deletes a token when the provider reports it dead: APNs `410 Unregistered`, FCM v1 `UNREGISTERED` (the old `NotRegistered` belongs to an API that is gone), Expo `DeviceNotRegistered`.

## Showing

- **Android channels** exist before the first notification; without one it is dropped. The user owns their importance afterwards, so split them well: orders, chat, offers.
- **iOS categories** add buttons. **While the app is open** iOS shows nothing unless `willPresent` asks for it.
- The count on the icon comes from the server and is cleared when read. The server respects quiet hours and choices.

## A tap arrives three ways

| The app was | It arrives in |
|---|---|
| Closed | `getInitialNotification`, launch options, intent extras: read once at start |
| In the background | `onNotificationOpenedApp`, `didReceive response` |
| Open | the message handler: decide whether to show it |

A background handler is a top-level function registered at start (`index.js`, `@pragma('vm:entry-point')`); inside a component it never runs in release.

## Silent pushes

A hint to fetch, never a promise: nobody publishes a delivery rate. Little work, and check again when the app opens. "Success" from the provider means it reached the provider.

## Test

{open, background, closed, killed by the system} × {notification, data only}; sign out and send to the old token; sign in as someone else; refuse, then allow in Settings. Release build: check `aps-environment`.

Whole-repository check: `mobile-lifecycle-scan` § 6. **Next to it:** `deep-linking`, `permissions`, `app-lifecycle`, `offline-sync`; the sending side is `webhook-flow` in the backend pack.
