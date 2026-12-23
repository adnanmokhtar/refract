---
name: workflow-scan
description: "Use when asked to check durable workflows (Temporal, Durable Functions, Restate, Step Functions) or a saga, or why a refund ran twice or a step was never undone: replay, versioning, retries, compensation."
kind: skill
pack: distributed-systems
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: workflow-scan

A workflow engine runs the workflow code again from the top and expects the same steps. A saga undoes finished steps when a later one
fails. Find where the second run differs, and where the undo is missing, wrong or doubled. Read-only: never contact an engine that is
not a local development server.

## Run it

`bash <this skill's folder>/scripts/workflow-scan.sh [root ...]` from the repository root. `F2` lists workflow and saga files: the §1 words count
only there, the same line inside an activity is correct. `WF_BASE=<git ref>` or `CONTRACT_BASE=<directory>` turns on the changed-workflow check.
A `NOT-RUN` line means that class was not looked at.

Without Bash, or on about 40 files or fewer: read every workflow, its activities, its options constant, its worker setup and every saga whole. No engine in the project: §1 to §3
are `N/A`; §4 to §6 still apply to any code that makes two or more outside changes and undoes them by hand.

## §1 words, per engine

| Engine | Wrong in workflow code | Right there |
|---|---|---|
| Temporal TypeScript | file, network or database imports, `process.env`, `crypto.randomUUID()`, a value import of an activity | `Date.now()`, `Math.random()`, `setTimeout` (the sandbox replaces them) |
| Temporal Go | `time.Now`, `time.Sleep`, `rand`, `go`, channels, `select`, a loop over a map that starts steps | `workflow.Now`, `workflow.Sleep`, `workflow.Go`, sorted keys |
| Temporal Java | `currentTimeMillis`, `Instant.now`, `new Random`, `UUID.randomUUID`, threads, `synchronized` | the `Workflow.` versions |
| Temporal Python, sandbox off | `datetime.now`, `random`, `uuid4`, HTTP, `open` | `workflow.now()`, `workflow.random()` |
| Temporal .NET | `DateTime.UtcNow`, `Guid.NewGuid`, `Task.Run`, `Task.Delay` | the `Workflow.` versions |
| Durable Functions | the same clocks and ids, direct calls, an `async` JS or Python orchestrator | `context` members, a generator |
| Restate, DBOS, Inngest | time, random, ids and calls outside a step | the same inside the step, `ctx.date`, `ctx.rand` |

## The classes

**§1 The second run differs** (high when it changes a branch, a loop or a step's input). A shared helper the workflow imports counts too.

**§2 A changed workflow with runs still open** (high for timers, monthly loops, human waits). A step added, removed or moved with no `patched`, `GetVersion` or worker
version; no replay test in CI over recorded histories. A new workflow type has no open runs.

**§3 Step options** (high when a repeated effect is harmful). Temporal retries an activity without limit unless told otherwise: does the charge carry a key made from the
workflow and activity id? Permanent errors not marked as final; no timeout; a long step with no heartbeat, or a heartbeat timeout with no heartbeat
call; an endless loop with no continue-as-new; a Step Functions task with no `TimeoutSeconds`; a BullMQ flow parent whose failed child leaves it waiting
for ever; a Zeebe job that two workers can run at once.

**§4 A step with no undo** (high for money, stock and what a customer sees). List the steps in order. Which can be undone, which is the point of no return, which
may only be repeated until it works? A step before that point with no undo is a finding, and so is a fallible step after it that gives up. Safe: one database transaction, or a written acceptance.

**§5 The undo runs wrongly** (high). Forward order where a later step depends on an earlier one; the `catch` undoes and then reports
success; one failing undo stops the rest; on Go the undo uses the cancelled context (use `NewDisconnectedContext`); the undo is registered after a call that can
time out after its effect, so nothing undoes it.

**§6 The undo is not safe twice, or its state is lost** (high). A refund, release or cancel with no key; an undo that fails when the step never
ran; progress kept only in memory (`@Saga()` streams, an array) so a crash leaves it half done; an email or a shipment before a step that can still fail.

## Not graded here

Queue consumers that are not workflow steps: `messaging-scan`. Retry layers around a step: `retry-deadline-scan`. Locks: `coordination-scan`. Event shapes:
`event-contract-scan`. A lost update between two sagas: database `transaction-scan`. A user skipping a business step: security `logic-race-scan`. List them as routed.

## Prove it

§1, §2: record a history with the present code and replay it with the engine's replayer (in Go run `workflowcheck`, in .NET the Durable analyzers). §3: the time-skipping test
server with an activity that fails after its effect: the provider counts one. §4 to §6: for every step, fail it once before its effect and once after, and assert which undos
ran, in which order, and the final status; run each undo twice. Recipes: search `V320` to `V322` in [`proof-oracles.md`](../../../../snippets/proof-oracles.md). A test that mocks every step
proves nothing about replay. With no run: *unconfirmed* with the test named. Engine facts: [`broker-semantics.md`](../../../../snippets/broker-semantics.md); known false alarms:
[`precedents/distributed.md`](../../../../snippets/precedents/distributed.md).

## Output

One line per finding, the ordered step list for every saga finding, then one line per class, all six:

```
src/sagas/checkout.ts:44 [report-with-fix] high §5: the refund is registered at :45, after charge() at :44; a timeout after the charge leaves the money taken.
  Fix: register it first, keyed by the order id. Proof: V322, fails today.
Steps: reserve (undo: release) > charge (undo: refund) > ship (no way back) > email (repeat)
Class coverage: §1 N/A (no engine) · §4 checked (3 sagas, 0) · §6 not run (<why>)
```

`[report-with-fix]`: the file, the event and the effect are shown. `[report-flagged]`: one link is unproven, and the line names it. A high finding is
confirmed by a reader who did not find it ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)); alone, take a second pass and mark it `self-verified`.
