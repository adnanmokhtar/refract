---
name: permissions
description: "Pattern: asking for camera, location, photos and other protected access; the four states, the right moment, checking at every use, working without it, and declarations that match the code. Not for notifications (push-notifications)."
kind: ai-pattern
pack: mobile
---

# Pattern: Permissions

> **Hard rule.** Ask when the user does the thing that needs it, after saying why. Check again at every use. Something still works when the answer is no. What the store is told matches what the code does. Never ask at launch, never remember the answer as a flag, never declare what nothing uses.

Also for a new SDK: libraries add permissions to the merged manifest. **Cite for each permission:** what the user tapped, the explanation, the refused path, the check before use, the purpose text.

> **Project-specific block** (Phase 4.6 fills it from `.claude/_extracted-codebase.md § Mobile`)
>
> - **Permissions in use**: `<permission → feature → where it is asked>`
> - **Wrapper**: `<the one module, or "none, scattered">`
> - **Purpose texts and manifest source**: `<files or plugin>`
> - **Open-settings helper**: `<file path>`
> - **Privacy manifest and data form owner**: `<file or console>`

## Four states, not a boolean

Not asked: explain, then ask. Granted: use it, and still handle failure. Refused, may ask again: work without it, explain again at the next real need. Refused for good, or restricted: offer the Settings screen, never a dialog that cannot appear.

- iOS shows its dialog once. Android stops showing it after a second refusal ([requesting](https://developer.android.com/training/permissions/requesting)); `shouldShowRequestPermissionRationale()` tells the cases apart.
- "Only this time" ends when the app leaves the screen, and taking a permission away **kills the process**.
- An app unused for months loses its permissions ([hibernation](https://developer.android.com/topic/performance/app-hibernation)).

```ts
export type Access = 'notAsked' | 'granted' | 'refused' | 'blocked';

async function takePhoto() {
  const access = await permissions.check('camera');          // now, not at start-up
  if (access === 'granted') return camera.open();
  if (access === 'blocked') return showPicker({ settingsLink: true });
  if (!(await explain('camera.why'))) return showPicker();   // "not now" costs nothing
  return (await permissions.request('camera')) === 'granted' ? camera.open() : showPicker();
}
```

The explanation comes before the system dialog, says the same as the purpose text, and is shown once per real attempt. Check again when the app returns to the foreground: the user may be coming back from the Settings you sent them to.

## Works without it

Reachable without being refused first. Camera and photos: the system picker needs no permission, and Apple 5.1.1(iii) asks for it. Precise location: approximate, or type a place. Background location: only while open, and say so. Contacts and calendar: type it, an invite link, an event file. Bluetooth and local network: pair or enter by hand.

## Declarations

| What | Rule |
|---|---|
| iOS purpose text | names the feature and the use. "Needed for the app to work" is refused. Missing: iOS kills the app |
| Privacy manifest | reasons for the listed APIs, and one for each listed SDK, signed when binary ([Apple](https://developer.apple.com/news/?id=3d8a9yyh), [SDKs](https://developer.apple.com/support/third-party-SDK-requirements/)) |
| Play Data safety | every app, also one that collects nothing ([Play](https://support.google.com/googleplay/android-developer/answer/10787469)) |
| Android service types | the type, its permission, and the console form ([types](https://developer.android.com/develop/background-work/services/fgs/service-types)) |

A declaration with no caller is deleted; for one a library added, `tools:node="remove"`. Read the **merged** manifest. Write the reason before adding background location, exact alarms, full photo access, accessibility or usage access. Dates are in `store-compliance-scan`; whether it passes is `@app-store-reviewer`'s call.

Whole-repository check: `mobile-lifecycle-scan` § 3, `store-compliance-scan` § 2.
