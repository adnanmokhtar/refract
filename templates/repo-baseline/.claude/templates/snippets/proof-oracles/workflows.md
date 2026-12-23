# Proof oracles: distributed, durable workflows and sagas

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

- **Temporal** (V320, V321): `Worker.runReplayHistories`, `WorkflowReplayer`, `Replayer`; `TestWorkflowEnvironment.createTimeSkipping()` (TS) or the SDK's equivalent; histories fetched from a dev server (`temporal server start-dev`) or committed under `test/histories/`.

## Class variants

### V320. Workflow non-determinism and unversioned change: replay recorded histories (`workflow-scan` §1–§2)

- the per-SDK token lists: TS Node or I/O imports in the bundle, `process.env`, `crypto.randomUUID`, activity value-imports, branching on `unsafe.isReplaying`: never `Date.now()` / `Math.random()` in TS (WK1, `precedents/distributed.md` § 25); Go via `workflowcheck` (WK2); Java (WK3); Python with the sandbox off (WK4); .NET (WK5); Durable JS / Python orchestrators that are not generators, DURABLE0001–0011 (WK8); Inngest or Restate time, random or reads outside `step.run` / `ctx.run` (WK10)
- a workflow file changed with no `patched()` / `deprecatePatch` / `GetVersion` / `getVersion` / `workflow.patched` and no worker-versioning change; workflows with no replay test in CI; a DURABLE0011 loop without ContinueAsNew
- pass: `workflowcheck -show-pos ./...` and the DURABLE analyzers exit 0; replaying the previous release's committed histories raises no non-determinism error

### V321. Activity configuration: time-skipping environment (`workflow-scan` §3)

- the default unlimited retry on a non-idempotent activity, no non-retryable error types (WK6); a long activity with no heartbeat, or `heartbeatTimeout` with no `heartbeat()` call ([K?] on the dev server); an unbounded loop without continue-as-new against the history limit (WK7); payloads over 2 MB; signal-then-poll where an Update belongs; Step Functions `TimeoutSeconds` absent (WK9; infrastructure when in IaC)
- pass: under the time-skipping environment the non-idempotent activity runs at most its stated attempts, heartbeats arrive within the timeout, and the loop continues-as-new before the limit

### V322. Saga compensation: step-k failure matrix, clean and ambiguous (`workflow-scan` §4–§6; isolation → § Data V5)

- a side-effecting step with no compensation (not the pivot, `precedents/distributed.md` § 26); Eventuate `.invokeParticipant(..)` without `.withCompensation`; compensations run in forward order (`push` + `for…of`); a swallowed compensation error; a Go `defer ExecuteActivity(ctx, …)` without `NewDisconnectedContext` (WK11); a compensation registered after a limited-retry activity returns (the ambiguous failure: a timeout after the effect)
- a non-idempotent compensation with no `(sagaId, step)` reserve; an irreversible step before a fallible one; no persisted saga state for a choreographed saga; NestJS `@Saga()` holding compensation in memory (OX6)
- pass: for each step k, clean and ambiguous, C(k-1)…C1 run exactly once each in reverse; replaying the failure path changes nothing; the final status is FAILED or COMPENSATED with the original error surfaced
