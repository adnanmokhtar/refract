---
name: data-retention-pii
description: "Where personal data lives in the schema: labels, retention that a job enforces, erasing or scrubbing without breaking a foreign key, soft delete, backups and column encryption."
kind: ai-pattern
pack: database
---

# Pattern: Data Retention + PII

> **Rule:** every personal column is labelled, has a declared end date that a real job enforces, and can be erased without breaking a foreign key.

The storage side only; the law and the flow through code are the security pack's `data-privacy-reviewer`. **Never invent a period or a regulation**: write `<TBD — no declared policy>` and name who decides.

## 1. Label

One way per project, for example `COMMENT ON COLUMN users.email IS 'pii:email; retention:account_closed+30d; purge:purge_users';`. Look inside JSON, free text and uploaded files too. Location, money, health and government ids are high sensitivity.

## 2. Expire

The period hangs on an event (`account_closed + 30d`). A large append-only table drops a time partition (`table-partitioning.md`); the rest get a scheduled delete in batches on an indexed date; MongoDB a TTL index. A policy with no job that runs is not a policy: find the schedule, not just the script.

## 3. Erase or scrub

Erase when nothing needs the row. Scrub when it must stay (an invoice, a ledger): blank the personal columns and set `anonymized_at`. A hash of an email is still personal: it can be matched.

**Walk every foreign key out from the person** and choose for each: cascade, scrub, or set null. One `RESTRICT` with no answer makes the erasure fail on the day it is asked for. Then the places with no key: JSON, logs, search indexes, caches, files, warehouse copies.

## 4. What is easily forgotten

- Soft delete is not erasure: the purge must also take soft-deleted rows past their date.
- Backups hold erased people until they expire. State that period, and erase again after a restore.
- Replicas follow; an export or a warehouse does not.

## 5. Encrypt

Disk encryption does not protect a column from someone who can query it. High-sensitivity columns are encrypted by the application with a managed key; store the key's version beside the value, or rotation makes old rows unreadable. An encrypted column cannot be searched: plan a keyed hash.

Check: `schema-integrity-scan` §10. Without the security pack it prints `flow: not assessed (owner pack security not installed)`.
