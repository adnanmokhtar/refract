---
name: storage-growth-scan
description: "Finds what will fill the disk, bucket or database: uploads and exports nothing deletes, unfinished multipart uploads, log and event tables with no retention, log and temp files with no limit. For storage cost that only goes up."
kind: skill
pack: finops
allowed-tools: [Read, Grep, Glob, Bash]
---

# storage-growth-scan

Everything written stays until something deletes it. Pair each writer with what ends its data, **by name**: a rule for one folder or a job for one table covers nothing else.

## Run it

`bash <this skill's folder>/scripts/storage-growth-scan.sh <root>` (`RUN=<folder outside the repository>` keeps its tables, `DIRS="a b"` narrows; needs the `unit-cost-probe` folder beside it) prints places to read, never findings: an empty group was searched, `NOT-RUN` was not. About 40 files or fewer, or no shell: read every file whole instead and mark classes `checked (manual)`. Fill two tables. Prefix: writers · record or copy · personal data · rule (its exact prefix, its days) · delete that runs. Table that only grows: insert path · the job that names it · kept by law?

## Classes

(`ST-n` = §n.)

- **§1 Files with no end** (low; medium when it grows with traffic). No lifecycle rule on **exactly** this prefix and no running code that deletes it. The prefix is often set in a wrapper: resolve each write. Safe: the product's own records (uploads, invoices, contracts: ask); a rule an operator set, recorded with how to read it back (Hardening). The number of days is the owner's decision.
- **§2 Half uploads kept** (low). `Upload`, `upload_file`, `CreateMultipartUpload` or a transfer manager splits large files; a broken one leaves parts that are billed and not listed. Every bucket such code writes to needs `AbortIncompleteMultipartUpload` (7 days).
- **§3 A table that only grows** (medium). No job deletes from **this** table: a class called `Retention` may clean another one. Read its body, then check that it is registered and scheduled. Safe: ledgers, invoices and audit trails kept by law. Fix: small indexed batches, partition drops, a TTL index.
- **§4 Local disk with no limit** (low; medium on a paid volume). A file logger with no rotation; temp files with no delete in `finally`; `emptyDir` with no `sizeLimit` under a writer. Safe: scratch space for a read-only root.

Proof by class: [`proof-oracles.md`](../../../../snippets/proof-oracles.md) § FinOps, offline: never a billing API, a cloud command, or a cluster (`KUBECONFIG` points at an empty file). What clears a hit: [`precedents/finops.md`](../../../../snippets/precedents/finops.md).

Personal data in a prefix or table: the growth stays here, how long it may be kept goes to security. To another skill: bucket rules with no link to the app's prefixes (`iac-cost-scan`), locks of the delete job (database). Rules that raise cost, such as bucket versioning, are policy, not findings.

## Report

One line per place, opening with its full `path:line` (something missing: the line that should have it): class, environment, the quantity with its unit (`<runs> × <replicas> × <calls>`, `GB per month, no end`), fix, proof. **No `$` here:** money is added only by `candidate-pricing`. Settled only in a provider's console: `Unconfirmed`, with that page named. Then **every** class: `checked (k hits → m findings)`, `checked (manual)`, `N/A (<why>)` or `blocked (<why>)`. A high row is refuted by someone who did not find it ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)), or marked `self-verified`.
