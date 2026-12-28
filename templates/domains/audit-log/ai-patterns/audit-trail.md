---
name: audit-trail
description: "Pattern: audit trail, append-only rows, written with the change, chained and anchored"
kind: ai-pattern
---

# Pattern: audit trail

For anything where someone will ask "who did this?": permissions, money, exports, admin work, deletes, regulated data.

```sql
CREATE TABLE audit_log (              -- owned by audit_owner, not by the app role
  chain_id uuid NOT NULL,             -- one chain per tenant, or per tenant and month
  seq bigint NOT NULL,                -- head + 1, under the head's lock; not a database sequence
  event_id uuid NOT NULL UNIQUE,      -- made where the event happens, so a second delivery is refused
  occurred_at timestamptz NOT NULL,
  tenant_id uuid NOT NULL, actor_id uuid NOT NULL, on_behalf_of uuid,   -- unknown user: fixed "nobody" ids
  action text NOT NULL, target_type text NOT NULL, target_id text NOT NULL,
  changes jsonb, outcome text NOT NULL CHECK (outcome IN ('success', 'denied', 'error')),
  request_id text NOT NULL, source_ip inet, user_agent text,
  hash_version int NOT NULL, prev_hash bytea NOT NULL, row_hash bytea NOT NULL,
  PRIMARY KEY (chain_id, seq)
);
```

Grant the app role `INSERT, SELECT`; triggers refuse `UPDATE` and `DELETE` per row and `TRUNCATE` per statement. Append: lock the chain's head row, `row_hash = sha256(prev_hash || canonical(row))`, insert, move the head.

- **`record(tx, event)` takes the caller's transaction.** One that opens its own is not atomic. An interceptor that writes after the handler returns is too late for a success and right for a refusal.
- **The head's lock** makes writers of one chain wait until commit: keep it last in the transaction. If it hurts, write an outbox row and let one relay build the chain.
- **Canonical form**: sorted keys, fixed number and time format, time at the column's precision. `JSON.stringify(row)` gives false alarms after an upgrade; `hash_version` keeps old rows verifiable.
- **Anchor.** Whoever can write the table can compute the chain again. Sign the head with a key the database cannot read, or copy it to a locked bucket or another account, hourly or daily: the gap is what an insider could rewrite unseen.
- **De-duplicate on `event_id`**, never on request, action and target: that throws the second real event away.
- **Changes, not whole rows**, cleaned before saving, "changed" in place of a secret. Matching on an email needs a keyed hash; a plain one is guessed in seconds.
- **Erasing a person** destroys what the id points to, or its key; the row stays.
- **Size.** Partition by month on `occurred_at`; PostgreSQL then wants that column in both unique keys, which still refuses a second delivery since it carries the same time. Dropping a partition past its written retention is the one allowed removal, by the owner role, recorded.
