---
description: "Add an event handler. Idempotent / retryable / observable / DLQ-aware. Output: handler + tests + DLQ + monitoring."
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task]
---

# /add-event-handler

One event in, its effect once, whatever the broker does. Two or more steps that must undo each other: `/add-saga`. An answer the caller waits for: an endpoint.

## 1. Read

- At least two handlers beside it: how they register, validate, reserve, retry, dead-letter, log and name metrics. Copy that. A different shape needs an ADR. No handler in this service yet: take another service's, an ADR, or the project's `askPolicy` (`.claude/templates/snippets/ask-policy.md`).
- The producer and the event's schema and versions; `ai/architecture.md`; how long the effect may take; how late it may be.
- Can the effect run twice safely? If it is a call to another system, does that system take an idempotency key?

## 2. Write the five parts

All five, or stop.

1. **Subscribe** with the broker's own client, a limit on tries, growing waits, and a dead-letter queue.
2. **Validate** the body with the project's schema tool. Malformed goes to the dead letter. An unknown version is skipped with an alert.
3. **Reserve.** Insert the event's **stable** id (a business id, or the id the publisher set) in the **effect's own store and transaction**; no row inserted means it was done: ack and return `skipped`. Never the broker's delivery or job id: `broker-semantics.md` rows ID1 to ID9. Keep these rows as long as broker retention, dead-letter retention and the replay window together.
4. **Effect**, in that transaction. A call outside cannot share it: send a key made from the stable id, and record the answer on the reserve row.
5. **Finish.** Commit, then ack. An error that can pass rolls back reserve and effect together and is thrown again. A permanent one goes to the dead letter. Count each outcome; one span per message; log ids, never personal data.

**Stop** if no such reserve can be cited at `path:line`. These are not one: a read, then a separate insert; a Redis `SET NX` beside a database effect; an id saved after the effect; a lock alone; a reservation "released" after an effect that may have happened.

## 3. Prove

Against the real broker in a container; a mocked one proves nothing. Each oracle: search its number in [`proof-oracles.md`](../../../snippets/proof-oracles.md).

1. One delivery, one effect, ack.
2. A failure that passes, then redelivery: one effect.
3. A message that always fails: a bounded number of tries, then the dead letter, and the others go on (`V293`).
4. An unknown version: skipped, alert, no effect.
5. **Two copies at once**, both past the reserve before either commits: one effect (`V292`). Twice in a row does not test this.
6. **Killed between commit and ack**, and between reserve and effect: one effect after redelivery (`V303`; `chaos-test` can do it).

Each line cites the test and its real result. A harness that does not exist is `UNVERIFIED (<what is missing>)`, never a pass. Then the standards gate ([`standards-gate.md`](../../../snippets/standards-gate.md), `backend-api` and `data`): API-7, RES-3, RES-4, RES-6, OBS-1, OBS-5, QG-1.

## 4. Record

Add its row to `ai/patterns/event-handlers.md` (create it for the first one), the flow to `ai/architecture.md` when it matters, its counters to the dashboard, and an alert on permanent failures and dead-letter depth.

## Output

```
## /add-event-handler complete
Handler: <name> · <topic or queue> → <effect>
Reserve: <path:line>, key <stable id, ID row>, same transaction as the effect
Retry: <tries, wait> · Dead letter: <queue>, alert <rule>
Files: <list>
Tested:
- one delivery                    <test file::name>   PASS
- fails, comes back               …                   PASS
- always fails, bounded (V293)    …                   PASS
- unknown version                 …                   PASS
- two at once (V292)              …                   PASS | UNVERIFIED (<harness>)
- killed in the gap (V303)        …                   PASS | UNVERIFIED (<harness>)
Verdict: COMPLETE (production-grade) | INCOMPLETE: <the unverified lines and what each needs>
```

A failed line, or one with no test, is RED: stop and print that line, not this block. `@resilience-reviewer` reads the handler before merge.
