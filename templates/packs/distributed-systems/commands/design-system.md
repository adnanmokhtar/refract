---
description: "Produce a system design: service boundaries, data ownership, consistency, failure modes, ADRs."
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task]
---

# /design-system <feature>

A design, no code, for a feature that crosses services, adds a data store, moves who owns data, or changes how fresh data must be. Inside one service: `/add-feature`. No boundary moves: `/refactor`.

## 1. The numbers

Goal; requests per second, data per day and growth; latency and availability targets; law and cost limits. Ask for what is missing, once. A design with no numbers is a guess.

Read `CLAUDE.md`, `ai/architecture.md`, the ADRs of the services involved, `ai/business-domain.md`, and the patterns the feature needs: `ai/patterns/` `outbox`, `cqrs`, `saga`, `idempotency`, `consistency-models`, `sharding-partitioning`, `backpressure`. An earlier card for this feature in `specs/` comes first.

## 2. Size it, then decide

1. **`@capacity-planner`** with those numbers: load, storage and connections with the sums shown; what breaks first at 1, 10 and 100 times; the next step in scaling; the move of existing data. If it says the shape will not hold, correct the shape before going on.
2. **A decision card** ([`decide-before-change.md`](../../../snippets/decide-before-change.md)): leave it as it is; the simplest change inside what already runs (a bigger machine, a replica, an index, the queue you have); the distributed design. Each with its cost to build and run each month, its gain at 1, 10 and 100 times, its risks, how to undo it, and what it delays.

**Wait here for the pick**, as `askPolicy` says. Distributed is not the default answer. If the pick needs no new boundary, write the card to `specs/<YYYYMMDD>-<slug>.md` and stop.

## 3. Draw what was picked

1. **`@system-architect`:** context diagram; who owns each entity; every call between services (sync or not, transport, timeout, retry, key); what happens when each is down, slow, wrong or repeated; how fresh each read is; the combined SLO.
2. **`@resilience-reviewer`** on that table of failures. Skip it for two services with no cross-region, event-sourcing, saga or exactly-once need.
3. **`@event-sourcing-architect`**, only if an entity is event-sourced, before the ADRs: envelope, version key and erasure cannot be changed after the first event.
4. One to three ADRs, one decision each. A rollout in steps: what ships first, behind which flag, how old and new run side by side, how each step is undone.

## 4. Check

- Every entity has **one** writer. A database shared by services stops the design until its owner is an ADR.
- Every call has a timeout and says what happens when it fires. No more than three waiting calls in a row.
- No transaction across services: a saga, or other ownership.
- No screen expects its own write back from a read that is late.
- Alerts, traces and metrics are in the design.

## 5. Save

- `specs/<YYYYMMDD>-<slug>.md`: the card and the pick first, then the design.
- `ai/decisions/<NNNN>-<slug>.md`, status Proposed until the team accepts it.
- A pointer in `ai/architecture.md`, a line in `ai/status.md`, a new pattern in `ai/dynamic/learned-patterns.md`.

## Output

```
Picked: <option, by whom>
Saved:
  specs/20260424-bulk-export.md
  ai/decisions/0042-events-not-rest.md   (Proposed)
Rollout: 1. producer emits behind a flag  2. consumer writes a shadow copy and compares  3. reads move  4. old path removed
Open: <what still needs an answer, from whom>
```
