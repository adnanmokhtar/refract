---
name: event-sourcing
description: "A log of events as the truth: when it is worth it, what an event carries, expected versions, projections, snapshots, new shapes and erasing a person."
kind: ai-pattern
pack: distributed-systems
---

# Pattern: Event Sourcing

> **Hard rule:** the log of events is the truth, and it only grows. State comes from replaying it. A stored event is never edited or deleted; a mistake is corrected by another event.

**Use it** when the law asks for the full history, when "what was it on Tuesday" is a real question, or when many views come from the same writes. **Not** for plain records: a table and an `audit_events` table do that.

Command → aggregate, loaded from its events → new events, appended with the version that was read → store → projections. On a version clash, reload and decide again.

- **Event:** past tense, small, everything replay needs; type, version, aggregate id and version, time, actor, correlation, cause, tenant, its own id.
- **`apply` only sets state.** No clock, no calls, no mail: it happens again on every replay.
- **Table of your own:** append only, `UNIQUE (aggregate_id, version)`, and an order for readers that does not skip rows committed late.
- **Expected version** on every append that follows a decision. Several clients check nothing by default.
- **Projections** save their position with their rows, and can be rebuilt from zero; a test does it.
- **Snapshots** only when loading is measured too slow. They have a version and can all be deleted.
- **New shape:** an upcaster on read, or a new version of the type.
- **Erasing a person:** encrypt their fields with a key you can destroy. Decide it before the first event.

**Wrong:** `OrderChanged`. Asking the log questions in a request instead of a view. Sending events to other services with no contract.

Checks: `event-contract-scan` § 6 to § 9. Design and review: `@event-sourcing-architect`. Drift: `reconciliation.md`.
