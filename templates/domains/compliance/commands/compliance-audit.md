---
description: "Audits privacy, GDPR and personal data: fields nobody listed, data kept for ever, an export or erasure that misses tables or vendors, personal data in logs. Read-only; ends with a verdict."
allowed-tools: [Read, Write, Grep, Glob, Bash, Task]
---

# /compliance-audit [module | whole repo] [--full]

If a person asks today for their data, or to be forgotten, is the answer complete and true? It reports facts about the code. It is not legal advice, and never prints "compliant".

`--full` also runs the export and the erasure for one made-up person, on a local or test system only. It creates and deletes data, so name the host and get a person's yes first. Never production.

1. **List the personal data from the schema and code, not from the inventory**: columns, JSON fields, free text, files, search documents, cache, queue payloads, warehouse tables. Then compare with `ai/compliance/pii-inventory.yaml` (or `.md`).
2. **List who receives it**: SDK imports, outside hosts, environment names, script tags; compare with `ai/compliance/sub-processors.md`.
3. Put `.claude/lenses/compliance-review.md` to each table and each vendor.
4. **Walk one person through**: from sign-up, every place a copy is made; from the erasure, every place it reaches. The difference is the list of findings. The same for the deletion job: does it run, what does it skip?

What refutes: a logger that masks the field, a cascade that covers the table, a written legal reason to keep. In doubt it stays, as `Unconfirmed`. With the business pack, take rows on erased or over-kept financial records from `ledger-scan`.

## Report

```
## /compliance-audit: <NO-GO | GO-UNVERIFIED (<n>) | GO>   laws in scope: <as written in the project, or "not written">
<path:line | table.column | vendor>  <BLOCKER|HIGH|MEDIUM|LOW>  <what happens to whose data>
  Fix: <in the project's own way>. Verify: <test>
Unconfirmed: <path:line>  <open link> · <what settles it>
For the owner or lawyer: <period, basis or contract nobody wrote down>
| Table or store | Personal fields | Reason, end | Deleted by | In export | In erasure |
| Vendor | Gets | Listed | Country, contract | Erasure call |
## What to do next
```

Names of fields, never their values. A line per finding, worst first; **!** in the lens is a BLOCKER. A missing decision goes to the owner as a question; do not fill it in. **NO-GO**: a BLOCKER or HIGH. **GO-UNVERIFIED (n)**: only open items. **GO**: neither. Asked for a record: `ai/audits/compliance-<date>.md`.
