---
name: cqrs
description: "Separate write model and read views fed by events: when it pays, how a projection stays right when events repeat or arrive late, and how a view is rebuilt."
kind: ai-pattern
pack: distributed-systems
---

# Pattern: CQRS (Command Query Responsibility Segregation)

> **Hard rule:** commands change the write model and return no view data; queries read views and change nothing. A view never writes back.

**Use it** when reads and writes have really different shapes: many joins, many views, far more reads. **Not** for plain create-read-update-delete, and not without somebody watching how far the views are behind.

Command → write model (rules, one transaction) → event through the outbox → projection → view → query.

- **A projection is safe twice and out of order:** in one transaction, insert the event id into its inbox (nothing inserted: stop), then update the row only where its version is lower than the event's. It sets values; it does not add, unless the position is saved in the same transaction.
- **Late by nature.** Say how late, measure it, alert on it. A person who just saved reads the command's answer or the write model.
- **Rebuild:** build `v2` beside `v1` from the log, compare, switch. Without this a bug in a projection is permanent.
- A rule that must hold is checked on the write model, never on a view.

**Wrong:** views updated inside the command's transaction: then a plain join would do. Splitting a form and its table.

Checks: `event-contract-scan` § 8 to § 10. Drift between a view and its source: `reconciliation.md`.
