---
name: audit-trail
description: "Pattern: audit trail, append-only rows, written with the change, chained and anchored"
kind: ai-pattern
---

# Pattern: audit trail

**Use it** where someone will ask "who did this?": permissions, money, exports, admin work, deletes, regulated data. **Not** for debugging (application log), product events (analytics), or a stream you rebuild state from (`ai/patterns/event-store.md`).

```sql
CREATE TABLE audit_log (              -- owned by audit_owner, not by the app role
  chain_id uuid NOT NULL,             -- one chain per tenant, or per tenant and month
  seq bigint NOT NULL,                -- head + 1, taken under the head's lock; not a database sequence
  event_id uuid NOT NULL UNIQUE,      -- made where the event happens, so a second delivery is refused
  occurred_at timestamptz NOT NULL,
  tenant_id uuid NOT NULL, actor_id uuid NOT NULL, on_behalf_of uuid,   -- failed sign-in, user unknown: fixed "nobody" ids
  action text NOT NULL, target_type text NOT NULL, target_id text NOT NULL,
  changes jsonb, outcome text NOT NULL CHECK (outcome IN ('success', 'denied', 'error')),
  request_id text NOT NULL, source_ip inet, user_agent text,
  hash_version int NOT NULL, prev_hash bytea NOT NULL, row_hash bytea NOT NULL,
  PRIMARY KEY (chain_id, seq)
);
GRANT INSERT, SELECT ON audit_log TO app_role;
CREATE TRIGGER audit_no_change BEFORE UPDATE OR DELETE ON audit_log
  FOR EACH ROW EXECUTE FUNCTION refuse_change();
CREATE TRIGGER audit_no_truncate BEFORE TRUNCATE ON audit_log
  FOR EACH STATEMENT EXECUTE FUNCTION refuse_change();

-- append, inside the caller's transaction, tx handed in by the caller:
--   SELECT seq, row_hash FROM audit_chain_head WHERE chain_id = $1 FOR UPDATE;
--   row_hash = sha256(prev_hash || canonical(row));  INSERT the row;  UPDATE audit_chain_head
```

## The choices

- **`record(tx, event)` takes the caller's transaction.** One that opens its own is not atomic with the change. An interceptor that writes after the handler returns is too late for success, and right for a refusal.
- **The lock on the chain head** makes writers of one chain wait until commit. Keep that part last in the transaction. If it hurts, write an outbox row in the transaction and let one relay build the chain; `event_id` absorbs a second delivery.
- **Canonical form**: sorted keys, fixed number and time format, the time at the precision the column keeps. Store `hash_version`, so old rows still verify after a change of format.
- **Anchor.** Sign the head hash with a key the database cannot read, or copy it to a locked bucket or another account, every hour or day. The time between two anchors is how much an insider could rewrite unseen.
- **Changes, not whole rows**: the changed fields after cleaning, with "changed" in place of a secret.
- **Reading** needs its own permission, stays in the tenant, is paged, and writes a row.
- **Size.** Partition by month on `occurred_at`; PostgreSQL then wants that column in both unique keys. A second delivery carries the same time, so it is still refused, and the head's lock keeps `seq` single. Index `(tenant_id, target_type, target_id, occurred_at)` and `(actor_id, occurred_at)`. Dropping a partition past its retention is the one allowed removal, done by the owner role and recorded.

## What goes wrong

| Seen | What it does |
|---|---|
| `REVOKE` on a table the app role owns | the owner grants it back, or drops the trigger |
| the change commits, the audit write fails, `catch` logs a warning | a delete with no trace |
| denied attempts recorded in the rolled-back transaction | attacks leave no rows |
| de-duplication on request, action and target | the second real event is thrown away |
| `after: { apiKey }` | the log is the best thing to steal |
| `JSON.stringify(row)` hashed | false alarms after an upgrade |
| "delete older than 90 days" | evidence destroyed inside its legal time |

Rule: `.claude/rules/audit-log-discipline.md`.
