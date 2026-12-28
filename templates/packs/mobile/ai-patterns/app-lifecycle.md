---
name: app-lifecycle
description: "Pattern: what the phone does to an app that is not on screen; process death, which background mechanism to use, and bringing the user back where they were. What a queue sends is in offline-sync."
kind: ai-pattern
pack: mobile
---

# Pattern: App lifecycle

> **Hard rule.** Work that must outlive the screen goes to the platform's scheduler, never a timer or a waiting promise. A screen whose loss would annoy the user stores a small key that survives the process being killed. Every background task expects to be stopped, or never started.

**Not** for redraw waste on a visible screen (`render-discipline`) or what a queue sends (`offline-sync`). **Cite:** the scheduling call, its stop handler, and for restoration both the line that saves and the line that reads back.

> **Project-specific block** (Phase 4.6 fills it from `.claude/_extracted-codebase.md § Mobile`)
>
> - **Lifecycle observer**: `<file path>`
> - **Background mechanism**: `<scheduler / foreground service and type / none>`
> - **Restoration**: `<key and store, per screen>`
> - **What may be lost**: `<explicit list>`
> - **On return**: `<what is refreshed and checked>`

## What dies

A `ViewModel`, a store and a module variable die with the process. `SavedStateHandle`, `rememberSaveable`, `@SceneStorage`, a scene's `NSUserActivity` and a database do not ([Android](https://developer.android.com/topic/libraries/architecture/saving-states), [Apple](https://developer.apple.com/documentation/uikit/restoring-your-app-s-state)). Suspended, the app can do nothing more: everything is saved or scheduled by then. Both platforms may also hand back nothing (force-quit, reboot): design for a cold start.

## How long may it run?

No fixed time. Recent use, battery, network and, on Android, the manufacturer decide. What Android does publish: a `shortService` must finish within 3 minutes; a task over 10 minutes is likely to be interrupted ([background tasks](https://developer.android.com/develop/background-work/background-tasks)); in Doze the network, alarms and jobs wait for a window ([Doze](https://developer.android.com/training/monitoring-device-state/doze-standby)). Apple publishes no number: read the remaining time and implement the expiration handler. Never write a constant for it.

So every task needs a stop path, a way to go on without doing things twice, and a check on the next foreground that repairs what never ran.

## Which mechanism

| The work | Use |
|---|---|
| matters only while watched | normal async work in the screen's scope |
| must happen, may wait | WorkManager, `BGTaskScheduler`, `expo-background-task`, with constraints. The default |
| started by the user, now, must not stop | a foreground service with a declared type (Android; without one it does not start), the platform's user-visible task |
| urgent and short | expedited work, `shortService` |
| started by the server | a push as a hint, plus a check on foreground |

## Bringing the user back

1. Store **the key, not the state**: an id, a step, a query, a draft's id.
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

## Test

Leave the app, kill the process from the tools (`adb shell am kill`), reopen: `device-harness` § 7. The task switcher's swipe is the user closing the app, not process death. Then: airplane mode in the middle, battery saver, a night of idleness, a key saved by the previous version. Whole-repository check: `mobile-lifecycle-scan` § 1 and § 2.
