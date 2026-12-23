---
name: data-retention-pii
description: "Pattern: Data Retention + PII — schema/storage mechanics of the PII lifecycle: classification, retention windows, erasure vs anonymization, column encryption, and how these survive soft-delete, FKs, and backups."
kind: ai-pattern
pack: database
---

# Pattern: Data Retention + PII

> **Rule:** every personal column is labelled, has a declared end date that a real job enforces, and can be erased without breaking a foreign key.

The storage side only. Which law applies, and where the data flows in code: the security pack's `data-privacy-reviewer`. **Never invent a period or a regulation**: write `<TBD — no declared policy>` and name who decides.

## 1. Label

One way per project: a column comment, a catalog table, or an ORM note.

```sql
COMMENT ON COLUMN users.email IS 'pii:email; retention:account_closed+30d; purge:purge_users';
```

Look for name, email, phone, government id, location, money and health data, including inside JSON, free text and uploaded files. The last four are high sensitivity.

## 2. Expire

| Way | When |
|---|---|
| Drop a time partition | large, append-only. Instant. Every unique key must contain the partition column: check first (`sharding-partitioning.md`) |
| A date column and a scheduled delete, in batches, on an index | the rest |
| TTL index | MongoDB; runs about once a minute, not exact |

The period hangs on an event (`created + 90d`, `account_closed + 30d`). A policy with no job that runs is not a policy: find the schedule, not just the script.

## 3. Erase or scrub

- **Erase** when nothing needs the row.
- **Scrub** when it must stay (an invoice, a ledger): blank the personal columns and set `anonymized_at`. A hash of an email is still personal: it can be matched.

**Walk every foreign key out from the person** and choose for each: cascade (theirs too), scrub (a record of fact), or set null. One `RESTRICT` with no answer makes erasure fail when it is asked for. Then the places with no key: JSON, logs, search indexes, caches, files, warehouse copies.

## 4. What is easily forgotten

- **Soft delete is not erasure.** The purge must also take soft-deleted rows past their date.
- **Backups** still hold erased people until they expire. State that period; after a restore, erase again.
- **Replicas** follow; an export or a warehouse does not.

## 5. Encrypt

Disk encryption protects a stolen disk, not a column from someone who can query it. High-sensitivity columns are encrypted by the application with a managed key. Store the key's version beside the value, or rotation makes old rows unreadable. An encrypted column cannot be searched: plan a keyed hash for lookups.

Detector: `schema-integrity-scan` §10. Without the security pack it prints `flow: not assessed (owner pack security not installed)`.
