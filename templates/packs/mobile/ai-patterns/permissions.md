---
name: permissions
description: "Pattern: asking for camera, location, photos and other protected access. Four states, asking at the right moment, checking at every use, working without it, and the declarations that must match the code. Notification permission is in push-notifications."
kind: ai-pattern
pack: mobile
---

# Pattern: Permissions

> **Hard rule.** Ask when the user does the thing that needs it, after saying why. Check again at every use. Something still works when the answer is no. What the store is told matches what the code does. Never ask at launch, never remember the answer as a flag, never declare what nothing uses.

**Use it** for any protected access, for a new SDK (libraries add permissions to the merged manifest), and for purpose texts or data forms. **Not** for notifications alone (`push-notifications`) or roles inside the app.

**Cite for each permission:** what the user tapped, the explanation, the refused path, the check before use, the purpose text.

> **Project-specific block** (Phase 4.6 fills it from `.claude/_extracted-codebase.md § Mobile`)
>
> - **Permissions in use**: `<permission → feature → where it is asked>`
> - **Wrapper**: `<the one module, or "none, scattered">`
> - **Purpose texts and manifest source**: `<files or plugin>`
> - **Open-settings helper**: `<file path>`
> - **Privacy manifest and data form owner**: `<file or console>`

## Four states, not a boolean

| State | Do |
|---|---|
| Not asked | explain, then ask |
| Granted | use it, and still handle failure |
| Refused, may ask again | work without it; explain again at the next real need |
| Refused for good, or restricted | work without it; offer the Settings screen. Never a dialog that cannot appear |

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

## The explanation

Before the system dialog, never after it. What the user gets, tied to what they just tapped, with a "not now". It says the same as the purpose text. Once per real attempt.

## Check again

Right before the call, and when the app returns to the foreground: the user may be coming back from the Settings you sent them to. A stored "granted" is wrong the moment the app leaves the screen.

## Works without it

| Access | Instead |
|---|---|
| Camera, photos | the system picker: needs no permission, and Apple 5.1.1(iii) asks for it |
| Precise location | approximate, or type a place |
| Background location | only while open, and say so |
| Contacts, calendar | type it; an invite link; an event file |
| Microphone | text |
| Bluetooth, local network | pair or enter by hand |

The user can reach it without being refused first.

## Declarations

| What | Rule |
|---|---|
| iOS purpose text | names the feature and the use. "Needed for the app to work" is refused. Missing: iOS kills the app |
| Privacy manifest | reasons for the listed APIs, and one for each listed SDK, signed when binary ([Apple](https://developer.apple.com/news/?id=3d8a9yyh), [SDKs](https://developer.apple.com/support/third-party-SDK-requirements/)) |
| Play Data safety | every app, also one that collects nothing ([Play](https://support.google.com/googleplay/android-developer/answer/10787469)) |
| Android service types | the type, its permission, and the console form ([types](https://developer.android.com/develop/background-work/services/fgs/service-types)) |

A declaration with no caller is deleted; for one a library added, `tools:node="remove"`. Read the **merged** manifest. Write the reason before adding background location, exact alarms, full photo access, accessibility or usage access. Dates are in `store-compliance-scan`; whether it passes is `@app-store-reviewer`'s call.

## Mistakes

- Four dialogs before the first screen: refusals for good.
- `if (granted) … else toast()`: two answers for four states.
- Asking again each time the screen opens.
- Asking for the strong version first.
- After Settings, the screen still says no.

Whole-repository check: `mobile-lifecycle-scan` § 3, `store-compliance-scan` § 2.
