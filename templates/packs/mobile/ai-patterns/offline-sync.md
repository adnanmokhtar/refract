---
name: offline-sync
description: "Pattern: reading and writing with no network. The local copy, the queue of waiting writes, one key per write, order, conflicts, and what the user is told. app-lifecycle owns when the queue may run."
kind: ai-pattern
pack: mobile
---

# Pattern: Offline sync

> **Hard rule.** A write that must work offline is on disk before the user sees "saved", carries one idempotency key for its whole life, and ends in a state the user can see. Each entity has a written conflict rule. Reads show the local copy first, then refresh.

**Use it** when the product promises offline use, or when the network is slow enough to notice. **Not** for an app that needs the network by design, or a read-only list where a cache is enough. "Blocked offline, with a clear message" is a good answer for many screens.

**Cite per entity:** the line that stores the row, the key, the conflict rule.

> **Project-specific block** (Phase 4.6 fills it from `.claude/_extracted-codebase.md § Mobile`)
>
> - **Strategy**: `<cache only | last write wins | event log | CRDT>`
> - **Storage**: `<SQLite / Room / Core Data / MMKV / …>`
> - **Queue and what drains it**: `<table, scheduler>`
> - **Conflict rule per entity**: `<…>`
> - **Retry numbers and limits chosen here**: `<…>`

## Choose

| Data | Strategy |
|---|---|
| Read only (products, articles) | cache, refresh in the background |
| One person, one device | the last write wins, sent again when online |
| One person, several devices | per field, ordered by a version **from the server** |
| Several people, one document | CRDT, or a server that decides |
| Money, health, law | online only, or queued with a key and a receipt |

## The write

```ts
async function submitOrder(draft: OrderDraft) {
  const row = { id: newId(), key: newId(), account: session.accountId, entity: 'order',
                payload: draft, payloadVersion: 3, tries: 0, state: 'waiting' };
  await db.outbox.insert(row);     // on disk first
  showSaved(row.id);               // only now
  scheduler.drain();               // also on start, on reconnect, and by the platform
}
```

- **The key is made here**, stored, and sent on every try. A key made when sending is a new one each time.
- **Order**: strict per entity, or declared independent. Only independent rows may pass a failed one. An update to a record not created yet waits for its create.
- **Failure**: wait longer each time, then a final state the user can retry or discard. One bad row never blocks the queue for ever and never disappears.
- **A refresh** does not overwrite a change that is still waiting.
- **Account**: cache keys, rows and cursors belong to one account; signing out clears them and decides about waiting rows.
- **Version**: the next release can read this payload, or drops it and says so.

This page gives no number for retries, delay or cache life: nobody publishes one. Choose from this project's traffic and write it above.

## Conflicts

Decide per entity: the server wins (preferences), the client wins (personal data), refuse an old version and merge (orders), or ask the user. Compare a version, sequence or ETag **from the server**, never two device clocks. None issued: that is a request to the backend. Data only one device can write needs no conflict machinery.

## Online?

The network flag draws a banner and starts a try. The request decides. Hotel Wi-Fi reports "online". On reconnect, ask only for what changed since the server's cursor.

## The user sees

The cached list, not a blank screen. "Working offline; changes will be sent." A mark on rows still waiting. "One change could not be sent: retry or discard."

## Test

Airplane mode in the middle; **kill the app with rows waiting**, reopen; lose the answer after the server saved, send again, count the records; two devices, one record; sign out with rows waiting, sign in as someone else.

`offline-sync-scan` finds these faults in the repository, `@offline-sync-auditor` decides durable, lossy or unproven; its labels name them. **Next to it:** `app-lifecycle`, `mobile-api-contract` (old rows reach a newer server), `push-notifications` (a push is a hint).
