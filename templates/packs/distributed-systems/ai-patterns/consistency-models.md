---
name: consistency-models
description: "How fresh each read must be when it crosses a replica, a cache or a service, and which setting makes it so. For choosing a store or a read path, or when a saved change seems to be gone."
kind: ai-pattern
pack: distributed-systems
---

# Pattern: Consistency Models

> **Hard rule:** every read that crosses a replica, a cache or a service says how old its answer may be, and which setting makes that true. "Strong" across services with no coordinator, "exactly-once delivery", and reading your own write from a lagging replica are not options.

## Pick the weakest that still prevents a real mistake, per read

| Level | For |
|---|---|
| Linearizable | locks, uniqueness, a balance that may not go below zero |
| Causal | comments, shared editing: never a reply before its post |
| Read your own writes | profile, settings, the page after a form |
| Eventual | counters, feeds, search |

- Most stores set this per query, so read the setting, not the product page. DynamoDB reads are eventual unless `ConsistentRead`; Cassandra needs `R + W > N`; a Postgres primary is current and its async replicas are behind; Redis can lose an acknowledged write when it fails over.
- **Delivery:** "exactly once" is at least once plus an effect that is safe twice (`idempotency.md`).
- **Read your own write:** send a person who wrote within the measured replica lag to the primary, show what the command returned, or wait for the view to reach that version. Do not redirect to a list that is not updated yet.

## Wrong

A write, then a read from a replica, a cache or a projection as if it were current (`event-contract-scan` § 10). An eventual read that decides stock, money or access. A level claimed with no setting to point at. A delay nobody measures.

See also `distributed-lock.md`, `saga.md`, `cqrs.md`.
