# Precedents: Distributed systems (delivery, ordering, dual write, retries, locks, workflows, events, clocks)

The verifier opens this for a candidate in a distributed class ([`refute-before-report.md`](../refute-before-report.md) § 4).
Proofs: [`proof-oracles.md`](../proof-oracles.md) § Distributed. A verdict that rests on a broker, library or SDK default names its
row in [`broker-semantics.md`](../broker-semantics.md) at the installed version, never from memory. A match clears the candidate
unless the **Flips** evidence is shown with a `file:line`, a config value or a run. Numbers are stable.

## The claim, restated

> Under **[redelivery / a crash between X and Y / a paused holder / clock skew / a deploy with open executions]**, **[file:line]**
> performs **[the effect]** without **[a reserve / an outbox / fencing / a version gate]**, which causes **[the duplicate, loss,
> stale write or replay break]**, proven by **[the oracle]**.

Refute "what the snippet is" first: polling or a reconnect loop is not a retry, a cache key is not a lock. Read across files: base
processor, default job options, the outbox port, the lock helper, broker config, and 20 lines below the hit.
Proof is a real broker or store in a container, a tool's exit, or a static fact with both ends cited. A managed broker with no
parameter group in the repo is `UNREAD`: Unconfirmed, with the setting to read.

## Delivery and acknowledgement

1. **Auto-commit with a fully awaited handler is at-least-once.** Flips: work handed to an executor, a buffer or an un-awaited promise; the offset is stored when the message is handed over (librdkafka default).
2. **A naturally idempotent effect needs no inbox:** upsert by business key, `WHERE status = 'pending'`, SET not INCREMENT, an effect table that carries the event id. Flips: the key is a delivery id that changes on redelivery, or the guard reads then writes.
3. **An in-memory dedupe set is never a reserve.**
4. **"Exactly-once" settings clear producer duplicates only,** never an external effect. SQS FIFO dedupes for 5 minutes, JetStream for 2, BullMQ at admission.
5. **A DLQ set in another repo or a broker policy is a control once read.** Unread: Unconfirmed, name the file.
6. **At-most-once by written decision** (telemetry, presence) is not a fault. Flips: it moves money or sends a message and nobody watches the failed set.
7. **A bounded nack is not a requeue loop** (an attempt counter; `reject` on a quorum queue with a delivery limit). Flips: `basic.nack` on RabbitMQ 4.3 or later relying on that limit; a classic queue.

## Ordering

8. **Ordering matters only where a per-key rule needs it.** Flips: the handler overwrites state from the payload with no version check.
9. **Per-key serialisation is the control:** partition key, `MessageGroupId`, single active consumer, a version guard on the write.

## Dual write and outbox

10. **Commit then publish of an advisory event** with a reconciler is fine. Flips: another service relies on the fact.
11. **A framework outbox is the control** (a database queue only on the same connection). After-commit enqueue clears the phantom message but **not** the loss window.
12. **A relay may publish twice.** The fault is marking before the publish is confirmed, a consumer with no reserve, or a gap-blind cursor.
13. **`WHERE id > $last` is safe with one serial writer** or a log-ordered source, or a lag longer than the longest transaction plus a rescan. A sequence, `now()` or UUIDv7 is minted before commit. Flips: concurrent writers and a cursor that takes the newest value. Also flips: the mark is read in one statement and the rows in a second under READ COMMITTED, so a row is taken twice (cleared by one statement, a snapshot, or a sum bounded by the mark).

## Retries and deadlines

14. **One retrying layer per call chain is the design.** A missing breaker alone is Hardening. Flips: two layers retry the same call.
15. **Read the library's default at its version:** tenacity bare retries forever with no wait; axios-retry has no delay; go-retryablehttp and the .NET standard handler retry POST; Temporal activities have no attempt limit; the AWS SDK's standard mode already jitters.
16. **Polling, spin locks and periodic runs are not retries.**
17. **Retrying a POST is safe when the server stores the client's key.** Verify the server half.
18. **Background work with no deadline** is fine when lateness is harmless. Flips: an OTP, a hold, a quote.

## Locks, leases, leaders, schedulers

19. **An efficiency lock needs no fencing** (a push, a cache warm). Flips: the protected code mails, charges or inserts with no unique key.
20. **A lock held by the transaction that writes is its own fence.** ShedLock, Quartz clustered and `onOneServer` run once per fleet; a lease shorter than the work is still a fault.
21. **A library's release is owner-checked,** and so is one atomic compare-and-delete. `GET`, compare, `DEL` in two trips: LOW, MEDIUM when the holder can pause between them. Flips: a bare `DEL` of the key elsewhere.
22. **A Kubernetes Lease does not guarantee one leader.** Leader work needs fencing, idempotence, or exit on loss. This never clears.
23. **A scheduler loaded only by a single-replica worker** is clear. Flips: an autoscaler or a second Deployment loads it.
24. **A migration runner that locks clears a migration at boot:** [`performance.md`](performance.md) § 77.

## Workflows and sagas

25. **Temporal TypeScript `Date.now()`, `Math.random()`, `setTimeout` are deterministic,** and so is Python `asyncio.sleep`. Flips: the module is in `ignoreModules`.
26. **The pivot step and the retriable steps after it need no compensation.** One database needs a transaction, not a saga.
27. **Temporal Java `Saga` compensates in reverse by default;** stopping at the first failed compensation is a choice.

## Contracts and event sourcing

28. **Additive optional changes are compatible** (an Avro default, a new protobuf number; a JSON field only for tolerant readers).
29. **`streamState: ANY` is right for facts with no rule.** Flips: a decision was made from loaded state.
30. **Marten, Axon JPA and Python `eventsourcing` own the uniqueness constraint.**

## Clocks

31. **Wall-clock time is fine for display, audit and one store's TTL.** Flips: ordering across hosts, or a duration that guards a lease.

## Scope and evidence

32. **One replica makes cross-replica rows latent,** never delivery or dual-write rows.
33. **A mocked broker proves nothing about delivery** (`Queue::fake()`, eager Celery). `@EmbeddedKafka` serves ordering and poison only.
34. **A comment that claims a guarantee is a pointer, not evidence.** Read the config, the schema or the callee.
35. **A schedule with no zone in a UTC process is not a DST fault.** Flips: `TZ` or the JVM zone is a DST zone.
36. **A deadline that aborts the work** (`AbortSignal`, cancelled context) stops a retry running beside the original. Flips: `Promise.race` with no abort.

## Do not dismiss with

"We use exactly-once" (§ 4) · "we dedupe on the message id" (which id?) · "we enqueue after commit" (§ 11) · "the lock has a TTL" (longer than the work, and is
`extend()` checked?) · "attempts are bounded" (count the layers) · "one replica" (§ 32) · "the handler returns, so sqs-consumer deletes it" (not from version 14).
