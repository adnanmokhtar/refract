---
description: Implement a saga (orchestration / choreography) for a multi-step distributed transaction with compensations. Outputs the state machine + compensations + idempotency + retry + observability.
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task]
---

# /add-saga

For a business action that crosses two or more services and must end either done or undone. One service and one database: a transaction. Nothing to undo: `/add-event-handler`.

## 1. Read and agree

- Two sagas beside it, or the engine's existing workflows: copy how they name steps, pair undos, key, retry, time out and log. A different shape needs an ADR; with none to copy, the project's `askPolicy` (`.claude/templates/snippets/ask-policy.md`) says who picks.
- **The runtime exists:** the engine's worker config, the state machine, or the broker plus a table for saga state. If not, it is a new moving part: a decision card ([`decide-before-change.md`](../../../snippets/decide-before-change.md) § 1), picked before any saga code. One that costs money every month is always asked.
- `ai/architecture.md`, `ai/decisions/`, `ai/patterns/saga.md`.

Then the table, in order. A step missing a cell stops the work:

| Step | Effect | Undo, or why it cannot be undone | Key | Timeout | Errors that may be tried again |
|---|---|---|---|---|---|

- **Orchestration** (one coordinator) for three steps or more, or any real undo logic. **Choreography** (services react to events) for two or three simple steps.
- What cannot be undone (a mail, a shipment that left) comes after the last step that can fail.

## 2. Write

- **Register the undo before the call.** A timeout does not mean nothing happened. So: register `releaseStock(orderId)`, then call `reserveStock(orderId)`. An undo is harmless when its step never landed. Only a step refused before any effect may register after.
- On failure run the registered undos in **reverse**, let one failing undo not stop the others, then throw the original error: a saga that undid itself has failed.
- Each step **and each undo** has its own reserve on `(sagaId, step)`: a unique row in the effect's transaction, or `UPDATE … WHERE status = 'pending'`. A call outside carries a key made from the saga id. Reading the state and then acting is not a reserve.
- Workflow code makes no input or output and reads no clock, random or environment, by the rules of **this** engine; effects live in activities with a timeout and bounded tries.
- **Choreography:** state in a table; each consumer safe twice. After a call that timed out, publish nothing until the provider's state is read by its key; never "failed" for a charge that may have landed.
- The trace id goes through every step. A stuck saga raises an alert. The user is told when it failed.

## 3. Prove

1. All steps succeed.
2. Each step fails in turn: undos in reverse, none for steps that never ran (`V322`).
3. Worker killed after a step's effect and before it is recorded: the effect once (`V303`).
4. An undo delivered twice: once (`V322`).
5. Each step times out: stop and undo.
6. **The effect lands, then the call fails:** that step's undo runs exactly once with the rest; after a clean refusal it does nothing (`V322`).
7. Coordinator and worker cut apart: no step lost or doubled. Choreography: a repeated or reordered event moves the saga once (`V292`).
8. The trace shows every step, and the runbook's way to free a stuck saga was tried.

`V321`'s test clock drives timeouts on an engine. A mocked broker proves nothing. Each line cites a test and its real result; without the harness it is `UNVERIFIED (<what is missing>)`, never a pass. Then the standards gate ([`standards-gate.md`](../../../snippets/standards-gate.md), `backend-api` and `data`): API-7 per step and undo, RES-2, RES-3, RES-4, RES-6, DATA-6, DATA-7, OBS-1.

## 4. Record

`ai/patterns/saga-<feature>.md` (the table), `ai/decisions/<NNNN>-saga-<feature>.md` (which kind and why), `ai/runbooks/saga-recovery.md` (how a person frees a stuck one).

## Output

```
## /add-saga complete
Saga: <name> · orchestration | choreography · on <engine or broker>
Steps: <n> · undos: <n> · cannot be undone: <step, why>
Reserves: <step: path:line>, <undo: path:line>
Files: <list>
Tested:
- <each of the eight lines>   <test file::name>   PASS | UNVERIFIED (<harness>)
Verdict: COMPLETE (production-grade) | INCOMPLETE: <the unverified lines and what each needs>
```

A failed line, or one with no test, is RED: stop and print that line, not this block. `@workflow-orchestrator` (an engine) or `@resilience-reviewer` (events) reads it before merge.
