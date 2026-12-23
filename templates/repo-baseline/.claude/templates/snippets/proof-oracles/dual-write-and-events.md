# Proof oracles: distributed, dual writes, outbox and event contracts

Read [`../proof-oracles.md`](../proof-oracles.md) first: the rules every proof follows.

Drive the failure (a duplicate, a kill between two writes, a paused holder, a stepped clock) against the **real broker or store in a container**, at the versions the repo pins. A faked queue or a stubbed client proves nothing. Tier **C** is a container, **T** a tool exit, **S** a static fact with both ends, **L** a live read-only read under `--live`.

- Name the [`../broker-semantics.md`](../broker-semantics.md) row a default rests on. A managed broker's setting that is not in the repo is `UNREAD`.
- Fake timers are fine for client backoff and clock skew, never for Redis TTL, BullMQ locks, SQS visibility or `AckWait`: set those to 1 to 2 s and wait.
- One clean delivery still gives exactly one effect. A fix that turns a duplicate into a loss (`attempts: 1`, at-most-once ack, `removeOnFail: true`) fails, unless a written decision covers it.
- Never the user's brokers or cloud. Any call that may run `kubectl` or `helm` first sets `KUBECONFIG` to an empty scratch file; SQS and SNS run on LocalStack.

Settled questions: [`../precedents/distributed.md`](../precedents/distributed.md).

## Container harness

One harness shape covers most slots: start the broker and the store, put Toxiproxy between the
service and each when a fault needs injecting, drive the failure, count the effects in the store.
The container images and client versions are the ones the repo pins (gate 3).

```ts
// vitest + testcontainers (Node); the same shape exists for Java, Go, .NET and Python
import { GenericContainer, Network } from "testcontainers";
const net = await new Network().start();
const redis = await new GenericContainer("redis:7-alpine").withNetwork(net).withExposedPorts(6379).start();
const pg = await new GenericContainer("postgres:16").withNetwork(net)
  .withEnvironment({ POSTGRES_PASSWORD: "x" }).withExposedPorts(5432).start();
// V292: deliver the same logical message twice, then twice behind a barrier
await handler(msg); await handler(msg);
await Promise.all([handler(msg2), handler(msg2)]);
expect(await countEffects(pg, msg.businessId)).toBe(1);
expect(await countEffects(pg, msg2.businessId)).toBe(1);
```

- **Kill points** (V291, V300, V303, V308): a spy that throws, or `process.kill(process.pid, "SIGKILL")` in a child process, placed exactly between the two writes; the restart runs the real relay or consumer.

## Class variants

### V300. Dual write: kill between commit and publish (`dual-write-scan` §1–§2; inside a transaction → § Data V8)

- commit → publish (a crash between; the broker down); publish → commit (a rollback after publish)
- after-commit helpers, Celery `delay_on_commit`, Rails after-commit enqueue, Laravel `afterCommit`, Sidekiq `after_commit`, keep the loss window (OX5); `@nestjs/cqrs` `EventBus.publish` after `save` (OX6); MassTransit publish after the last `SaveChangesAsync` (NT2, [K?]); Spring `ChainedKafkaTransactionManager` (KA10); Solid Queue on a separate database (RB4)
- pass: the event is delivered exactly once after restart; no event for a rolled-back row

### V301. Outbox relay and gap-blind cursor: relay kill and gap (`dual-write-scan` §3, §6; claim without `SKIP LOCKED` → § Data)

- the relay killed between send and mark (a duplicate the consumer's reserve must absorb); mark before the publish is confirmed; parallel publish (`Promise.all(rows.map(publish))`); a relay read with no `ORDER BY`; an outbox with no relay or no pruning; a relay leader lease whose `extend()` result is dropped
- `WHERE id > $last` over a sequence written by concurrent transactions; a time-ordered id (UUIDv7, ULID, Snowflake) minted on several hosts compared to a floor with no lag and no rescan
- pass: 1 effect per event; per-aggregate order kept; with tx A holding sequence 10 uncommitted while B commits 11, event 10 is delivered after A commits

### V302. CDC consumer gaps: snapshot replay and tombstone (`dual-write-scan` §5)

- a tombstone (`value == null`) reaching a consumer with no null branch (OX3); the initial snapshot re-emitting rows as reads (OX2); a connector restart replay; an UPDATE on an outbox row with `table.op.invalid.behavior=warn` (OX1); the key overridden away from `aggregateid`
- pass: consumer state unchanged by replays; tombstones handled; per-aggregate order kept

### V303. Inbox absent or not atomic with the effect: crash between reserve and effect (`dual-write-scan` §4)

- the reserve written after the effect; a Redis `SET NX` reserve with the effect in SQL; `SELECT exists` then `INSERT`; a claims ledger in its own transaction beside the effect with no reserve on the effect table (`precedents/distributed.md` § 2); a reserve "released" after a partially applied effect; inbox retention shorter than the redelivery window (broker retention + DLQ retention + the replay window)
- pass: a crash after the reserve and before the effect, then redelivery → the effect exactly once; a crash after the effect and before the ack → no second effect; the concurrent variant of V292 also passes

### V323. Breaking schema change: compatibility tool exit (`event-contract-scan` §1; HTTP API drift → backend)

- a field removed, renamed or retyped; a required field added; a proto tag reused; an enum symbol added for closed readers (SZ2); `BACKWARD` (latest only) where `_TRANSITIVE` is needed (SZ3); a TS-only event type changed
- tools: `buf breaking --against '.git#branch=<base>'` at WIRE_JSON minimum (SZ1), with `,subdir=<module>` when the module is not the repo root: without it an additive change exits 100 (SZ8); `asyncapi diff base head -t breaking` with metrics off, reading the `unclassified` payload changes too (SZ4, SZ10); `json-schema-diff` both directions, enum/const/pattern read by hand (SZ5, SZ9); `oasdiff breaking --fail-on WARN` on webhook payloads (SZ7, SZ11); the `avsc` resolver both ways or Avro `SchemaCompatibility` offline (SZ12); TS: compile the old consumer against the new type; `--contract-base=<dir>` where the repo has no base branch
- pass: the tool exits non-zero **at its breaking code** on base → head before the fix and 0 after, having parsed both sides (an exit that is not the tool's breaking code is NOT-RUN, never a pass: SZ8–SZ11); a fix that passes `--no-error` or sets the registry to `NONE` fails the variant

### V324. Unvalidated payload, intolerant reader, semantic change, name drift: tolerant-reader fixtures and the replay-old-events corpus (`event-contract-scan` §2–§5)

- `JSON.parse(msg.value…)` / `json.loads(body)` used as a typed event with no schema parse; `assertNever(evt.type)` or a throw on an unknown type in a consumer; zod `.strict()`, pydantic `extra="forbid"`, STJ `UnmappedMemberHandling.Disallow`, plain `new ObjectMapper()` on the consumer side (SZ6)
- a unit change with the same type (minor ↔ major units, s ↔ ms); a topic literal spelled differently across files; an event produced but never consumed, or subscribed but never produced
- pass: the malformed fixture is parked, not a crash loop; the extra-field and unknown-type fixtures are acked or parked by policy without a throw; the replay-old-events corpus deserialises with 0 failures and the same meaning

### V325. Append without expected version; no stream uniqueness: concurrent decide-append (`event-contract-scan` §6–§7)

- KurrentDB `appendToStream(s, events)` after a read-decide with the default `streamState: ANY` (EV1), `StreamState.Any` (EV2); Marten `Append` after `AggregateStreamAsync` instead of `FetchForWriting` (EV3); a custom event table without UNIQUE(stream, version); a Prisma `model *Event` without `@@unique`
- pass: two deciders released together by a barrier → one append succeeds and one gets `WrongExpectedVersion` (or a unique violation at the SQL layer)

### V326. Projection not idempotent; side effects on replay: projection redelivery (`event-contract-scan` §8–§9; per-replica daemon → V40)

- `SET n = n + 1` with the checkpoint saved separately; the checkpoint saved before the projection write; side effects in `apply` / `when`; a snapshot with no version column (events ordered by `ORDER BY created_at` across streams are `coordination-scan` §9's single owner, V318: not a V326 variant)
- pass: redelivery, or a crash between the projection write and the checkpoint, leaves the read model unchanged; a full replay sends nothing

### V327. Eventual consistency assumed in a flow: write, then read through the flow (`event-contract-scan` §10; replica read-your-writes → database `connection-config-scan` §8)

- a command handler returns and the UI immediately redirects to a list read from an asynchronously fed projection, with no version or position wait; the same in a route loader
- pass: write → redirect → read returns the new value, or the read waits on the returned position
