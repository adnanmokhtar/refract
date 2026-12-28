---
name: audit-logging
description: 'Pattern: Audit Logging (tamper-evident, retained, un-redacted)'
kind: ai-pattern
pack: observability
---

# Pattern: Audit Logging

> **Hard rule:** actions someone may answer for later (sign-in, role and permission changes, payments, exports, admin overrides, reading personal records) go to a **separate, append-only store**, never the debug log: who, on whom or what, the action, before and after, from where, when. It keeps the real values; reading it is restricted. The law or the contract sets how long it stays, not the disk.

Not for ordinary requests: they drown the record. The security pack owns the list of actions that must be recorded (`security-principles.md`); this pattern owns the pipeline.

- Fields: `timestamp`, `actor` (automated work names itself, `service:billing`), `subject`, `action` from a closed list, `before`, `after`, `source_ip`, `outcome`, `trace_id`. A **denied** attempt is recorded too.
- **Written in the same transaction as the change**, or through an outbox. Written after, a crash leaves a change nobody did.
- **Nobody can rewrite it:** a table where the app's role has no `UPDATE` or `DELETE`, a bucket with object lock, or a managed trail. `hash = H(previous hash + record)`, with the latest hash kept somewhere else each day. Whoever runs the store is not whoever writes to it, and not the people it records.
- **Real values, guarded reads.** `[REDACTED]` in a before or after destroys the evidence, so these records skip the logger's redaction. Passwords, tokens and full card numbers are never recorded, here either. Limit who reads, record each read, encrypt at rest.
- **How long**, usual: SOC 2 1 year or more · PCI-DSS 1 year, the last 3 months at hand · HIPAA 6 years · SOX 7 years · GDPR as long as needed, no longer. Cite the regime in the setting; confirm the figure with whoever owns compliance. The store's lifecycle rule enforces both ends: not deleted early, deleted when due.
