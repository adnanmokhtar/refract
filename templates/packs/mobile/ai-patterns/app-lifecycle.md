---
name: app-lifecycle
description: "Pattern: what the phone does to an app that is not on screen. Process death, which background mechanism to use, and bringing the user back where they were. offline-sync owns what is sent; this owns when the app may run."
kind: ai-pattern
pack: mobile
---

# Pattern: App lifecycle

> **Hard rule.** Work that must outlive the screen goes to the platform's scheduler, never a timer or a waiting promise. A screen whose loss would annoy the user stores a small key that survives the process being killed. Every background task expects to be stopped, or never started.

**Use it** for uploads, syncs, location, media, long forms, and anything done on return to the app. **Not** for redraw waste on a visible screen (`render-discipline`) or what a queue sends (`offline-sync`).

**Cite:** the scheduling call, its stop handler, and for restoration both the line that saves and the line that reads back.

> **Project-specific block** (Phase 4.6 fills it from `.claude/_extracted-codebase.md § Mobile`)
>
> - **Lifecycle observer**: `<file path>`
> - **Background mechanism**: `<scheduler / foreground service and type / none>`
> - **Restoration**: `<key and store, per screen>`
> - **What may be lost**: `<explicit list>`
> - **On return**: `<what is refreshed and checked>`

## The states

| State | The app can | Must already be done |
|---|---|---|
| On screen | everything | nothing |
| Inactive (a call, a sheet) | draw, no input | camera, media and timers paused |
| Background | finish quickly | long work handed to the scheduler |
| Suspended | nothing | everything saved or scheduled |
| Killed | nothing; memory is gone | the key is on disk |

A `ViewModel`, a store and a module variable die with the process. `SavedStateHandle`, `rememberSaveable`, `@SceneStorage`, a scene's `NSUserActivity` and a database do not ([Android](https://developer.android.com/topic/libraries/architecture/saving-states), [Apple](https://developer.apple.com/documentation/uikit/restoring-your-app-s-state)). Both platforms may also hand back nothing (force-quit, reboot): design for a cold start.

## How long may it run?

No fixed time. Recent use, battery, network, idleness and, on Android, the manufacturer decide. What Android does publish: a `shortService` must finish within 3 minutes; a task over 10 minutes is likely to be interrupted ([background tasks](https://developer.android.com/develop/background-work/background-tasks)); in Doze the network, alarms and jobs wait for a window ([Doze](https://developer.android.com/training/monitoring-device-state/doze-standby)). Apple publishes no number: read the remaining time and implement the expiration handler. Never write a constant for it.

So every task needs a stop path, a way to go on without doing things twice, and a check on the next foreground that repairs what never ran.

## Which mechanism

| The work | Use |
|---|---|
| matters only while watched | normal async work in the screen's scope |
| must happen, may wait | WorkManager, `BGTaskScheduler`, `expo-background-task`, with constraints. The default |
| started by the user, now, must not stop | a foreground service with a declared type (Android), the platform's user-visible task |
| urgent and short | expedited work, `shortService` |
| started by the server | a push as a hint, plus a check on foreground |

A long task is split. One observer, one scheduling entry point, one restoration rule per app.

## Bringing the user back

1. Store **the key, not the state**: an id, a step, a query, a draft's id. Not the whole view model.
2. Save when the screen leaves the foreground; save typed text as a draft while typing.
3. Load the rest again. Old data shown as new is worse than a spinner.
4. Give the saved shape a version. Unknown: drop it, never crash.
5. Say which losses are accepted.

```kotlin
class CheckoutViewModel(private val saved: SavedStateHandle, private val drafts: DraftStore) : ViewModel() {
    val draftId: String = saved["draftId"] ?: drafts.create().also { saved["draftId"] = it }
    val draft = drafts.observe(draftId)                 // text is in the database, the key in saved state
}
```

## Mistakes

- `setInterval`, `Timer.periodic` or a waiting `await` expected to run in the background.
- A task with no stop handler, or one that writes again when it starts over: two orders.
- A foreground service with no type: it does not start on current Android.
- Trusting that the background sync ran.
- Testing with the task switcher's swipe: that is the user closing the app, not process death.

## Test

Leave the app, kill the process from the tools (`adb shell am kill`), reopen: `device-harness` § 7. Then: airplane mode in the middle, battery saver, a night of idleness, a key saved by the previous version. Whole-repository check: `mobile-lifecycle-scan` § 1 and § 2.

**Next to it:** `push-notifications` (wake-up is a hint), `permissions` (service types), `native-storage` (where the key lives), `ota-updates` (applying an update at restart).
