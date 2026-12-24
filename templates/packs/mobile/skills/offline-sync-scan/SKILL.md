---
name: offline-sync-scan
description: "Use when asked whether a mobile app loses, repeats or reorders writes made offline, or shows one person's data to the next, or to check an outbox, queue, retry, optimistic write, saved cache or logout before release. React Native, Expo, Flutter, Android, iOS."
kind: skill
pack: mobile
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: offline-sync-scan

The screen says "Saved" long before the server has the write. In between, the system kills the process, the answer is lost after the server saved it, the first row in the queue fails for ever, a refetch covers the change, or another person signs in.

A candidate is a finding when the app **makes a promise** (a toast, a closed sheet, a row marked sent), it ships, the library's behaviour at the locked version is as claimed, nothing already covers it (a write-through wrapper, a server that removes duplicates **as read in its code**), and the event happens.

## Run it

`bash scripts/offline-sync-scan.sh <root>` from this skill's folder. Group `0` versions and stores, `1` to `6` the classes. A comment can satisfy a check: read the evidence line. A queue class with no store in its own file may hand over to a repository: follow one call each way.

Without Bash: read every queue, sync, mutation, store, API client and logout file, and put each class's questions to it. List every entity a person can write; ask all six about each.

## Classes

### 1. The queue does not survive
An array, `List` or `ArrayDeque` is the only copy; "Saved" is shown before the database write is awaited (`_box.put` with no `await`); nothing drains the queue once its screen is closed; TanStack Query persistence with no `resumePausedMutations()` or no `setMutationDefaults` (only state is saved, not the function); Realm Device Sync (its server closed on 2025-09-30). Safe: written to disk first, then acknowledged; a drain on start, on reconnect or by the platform scheduler. High.

### 2. The same write twice
A POST or PATCH that is retried or replayed with no idempotency key; a key made on the send line, so each try has a new one; a `retryCondition` that lets POST through; retries with no growing delay. Safe: a key made when queued and stored with the row; an id in the body the server really checks; GET, full PUT, DELETE; axios-retry's default condition. High; critical for payments and orders.

### 3. Order and poison
A loop that skips the failed row and goes on (create fails, its update is sent); `Promise.all` or `Future.wait` over the queue; no limit on tries, so the first row blocks all; a row dropped with no word to the user; a child that points at a temporary id; a saved store whose `version` rises with no `migrate` (zustand throws the old state away). Safe: strict order per entity, independent rows declared so, a final "failed" state the user sees. High.

### 4. Conflicts
An optimistic write with no way back on error; no `cancelQueries` before it, so a refetch covers it; a full-object PUT with no version or `If-Match`; the device's clock deciding which copy wins. Ask whether two devices can write this record: if not, no conflict machinery is needed. High; low when the server merges.

### 5. The last person's data
Take every store the app uses (query cache, saved store, database, files, preferences, Keychain, scheduled work, outbox). Does logout clear **each**? What happens to rows still queued: sent under the old session, dropped with notice, or replayed as the next person? Keychain items outlive an uninstall: is it wiped at first launch? Critical when another person's data shows; else high.

### 6. Trusting the network flag
`isConnected` or `connectivity_plus` stops a send; `null` at cold start read as offline; the whole cache refetched on reconnect. Safe: the flag only draws a banner; the request itself decides. Medium; high when the skipped send is the only drain.

## Prove it

Shapes: [`mobile-offline.md`](../../../../snippets/proof-oracles/mobile-offline.md). Settled cases: [`precedents/mobile.md`](../../../../snippets/precedents/mobile.md) § 9, § 12, § 73 to § 79. `device-harness` runs the device.

- §1, §3: airplane mode (`adb shell svc wifi disable && adb shell svc data disable`), submit, Home, `am kill`, `ps` shows nothing, reopen, network on. **Count on the server**: 0 before the fix, 1 after. Never force-stop.
- §2: a proxy saves the first POST and drops the answer: the server count must stay 1.
- §4: the server answers 409 or 500: the screen goes back and says so. §5: A signs out, B signs in, look at screen and files.
- No run: `unproven`, never "durable". Server duplicates not read: say `server dedupe: unconfirmed`. Never invent a retry count or a TTL.
- A high finding is read again by `@offline-sync-auditor` ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)).

Neighbours: timeouts, push tokens and background scheduling `mobile-lifecycle-scan`; where a token is stored `mobile-security-scan` (security); the drawn offline state `ui-state-scan` (ui-ux).

## Output

```
<file:line>  high  §1 queue  <what the user was told, where the write is, the event, what is lost>. Fix: <change>. Proof: <counts | unconfirmed: steps>
§1 1 found · §2 none · … · not run: <why>
```
