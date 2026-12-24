---
name: mobile-api-contract
description: "Pattern: changing a server API that installed apps still call. Only add, read tolerantly, know which versions are out there, a lowest supported version with a way out, switches on the server, and how a field is ever removed."
kind: ai-pattern
pack: mobile
---

# Pattern: Mobile API contract

> **Hard rule.** An installed app stays until its owner updates it. So the server only **adds**, the app ignores what it does not know, and nothing is removed before the versions still in use were **counted** and someone accepted the rest. "The app has been updated" is never a reason.

**Use it** for any endpoint a released app calls, a raised minimum version, a removed or renamed field, a switch on the server. **Not** for a web client released with its server, or calls between services.

**Cite:** which released app reads the field; for a removal, the count and its date; for a minimum version, its source and the app's update screen with the store link; the reader's setting that ignores unknown fields.

> **Project-specific block** (Phase 4.6 fills it from `.claude/_extracted-codebase.md § Mobile` and the API docs)
>
> - **Source of the contract**: `<OpenAPI / schema / generated client>`
> - **Version header**: `<name>`
> - **Lowest version from**: `<config key / endpoint>`
> - **Update screen**: `<file path>`
> - **Switches**: `<provider, flags>`
> - **Versions in use are read from**: `<where>`

## What breaks an old app

| Server change | Old apps |
|---|---|
| A new optional field, a new endpoint, a new optional parameter with a default | fine |
| **A new enum value** | break, unless the app has an "unknown" case |
| A field removed, renamed or null for the first time; a type changed | break |
| Stricter validation; another error code or shape | break: the app has no branch for it |
| Another default, page size or order | break quietly |

Rename: send both, move the apps, then remove as below.

## The app reads tolerantly

This must be in the app **before** the server needs it.

```kotlin
val json = Json { ignoreUnknownKeys = true; coerceInputValues = true }

@Serializable
data class Order(val id: String, val status: Status = Status.UNKNOWN, val note: String? = null)

@Serializable enum class Status { NEW, PAID, SHIPPED, UNKNOWN }   // UNKNOWN has a screen: "update to see this"
```

- Unknown fields ignored, once, for the whole app. New fields optional, even when the server swears they are always there.
- Each enum has an unknown case with something to show.
- Check only what you draw. Generated clients are often strict: read their settings.
- Log unknown values with the app version: the first sign of trouble.

## The app says who it is

One place adds the app version, build and platform to every request. Without it nothing below is possible. The server may shape an answer by version, rarely, and each branch says when it can go. Sending old and new fields together is simpler.

## The lowest supported version

A product decision. The app asks at launch and on return. Below it: a screen that explains **and opens the store**; without that link the app is dead. Only for a real break, a security fix or damaged data. First a message that can be closed, then the block.

## Switches on the server

Every risky feature (payment, sync, a new native part) has one, read at launch and on return. When it cannot be read, the feature is off. A switch stops the harm; the fix still ships. Each has an owner and an end.

## Removing something

1. **Count** the versions still using it, over a full release cycle, with the date.
2. **Decide**: "on this date we cut off N%". Product says it, and it is written down.
3. **Warn** in the app, then raise the lowest version.
4. **Remove** one cycle later, and watch those versions' errors.

No count: no removal.

## Mistakes

- `/v2`, `/v3`, `/v4`, none ever closed. Releasing app and server together and calling it compatible.
- Validation tightened "to be safe". A switch that is on when the server is down.
- Judging use by the last 24 hours.

**Next to it:** `offline-sync` (old waiting rows reach the new server), `ota-updates`, `release-pipeline`. General API design is the backend pack's.
