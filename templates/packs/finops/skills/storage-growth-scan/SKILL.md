---
name: storage-growth-scan
description: "Use when asked what will fill the disk, bucket or database, or why storage cost only goes up. Finds uploads and exports nothing deletes, unfinished multipart uploads, log and event tables with no retention, log and temp files with no limit."
kind: skill
pack: finops
allowed-tools: [Read, Grep, Glob, Bash]
---

# storage-growth-scan

Everything written stays until something deletes it. Pair each writer with what ends its data, by name: a rule for one folder or a job for one table covers nothing else.

## Run it

`bash <this skill's folder>/scripts/storage-growth-scan.sh <root>`. Each `== §…` line opens a group of places to read, not findings. Nothing under it: searched and empty. `NOT-RUN`: not searched. It needs the `unit-cost-probe` folder beside it (shared script). `RUN=<folder outside the repository>` keeps the tables, `DIRS="a b"` narrows the search.

**About 40 files or fewer, or no shell:** read every file whole, put each class to it, mark it `checked (manual)`. Fill two tables. Prefix: writers · record or copy · personal data · rule (its exact prefix, its days) · delete that runs. Table that only grows: insert path · the job that names it · kept by law?

## Classes

(`ST-n` = §n.)

**§1 Files with no end** (low; medium when it grows with traffic). A prefix for exports, reports, thumbnails, archives or temp uploads with no lifecycle rule on **exactly** it and no code that runs and deletes it. The prefix is often set in a wrapper: resolve each write. Safe: the product's own records (uploads, invoices, contracts: ask); a rule an operator set, recorded with how to read it back (Hardening). → an expiry on that prefix. The number of days is the owner's decision. V583

**§2 Half uploads kept** (low). `Upload`, `upload_file`, `CreateMultipartUpload` or a transfer manager splits large files; a broken one leaves parts that are billed and not listed. Every bucket such code writes to needs an abort rule. → `AbortIncompleteMultipartUpload`, 7 days. V584

**§3 A table that only grows** (medium). Events, logs, deliveries, attempts, outbox, sessions, snapshots: rows added by traffic and no job that deletes from **this** table. A class called `Retention` may clean another one: read its body, then check that it is registered and scheduled. Safe: ledgers, invoices and audit trails kept by law. → a scheduled delete in small indexed batches, or partition drops, a TTL index. V585

**§4 Local disk with no limit** (low; medium on a paid volume). A file logger with no rotation; temp files with no delete in `finally`; a cache folder that never empties; `emptyDir` with no `sizeLimit` under a writer. Safe: scratch space for a read-only root, never written with growing data. → stdout, rotation, `finally`, `sizeLimit`. V586

## Prove it

Read the rule back from MinIO or LocalStack for each prefix and each multipart bucket (V583, V584). For a table: seed one row older and one younger than the limit in a scratch database, run the job, only the old one goes, and the job is registered (V585). Write past the cap and see it rotate (V586). Recipes: [`proof-oracles.md`](../../../../snippets/proof-oracles.md) § FinOps. Everything runs offline: never a billing API, a cloud command, or a cluster (`KUBECONFIG` points at an empty file). What clears a hit: [`precedents/finops.md`](../../../../snippets/precedents/finops.md).

Personal data in a prefix or table: the growth stays here, how long it may be kept goes to security. To another skill: bucket rules with no link to the app's prefixes (`iac-cost-scan`), locks and batches of the delete job (database). Rules that raise cost, such as bucket versioning, are policy and not findings.

## Report

One line per place, opening with its full `path:line`: class, environment, the quantity with its unit (`<runs> × <replicas> × <calls>`, `GB per month, no end`), the fix, the proof. **No `$` here:** money is added only by `candidate-pricing`. Something missing opens on the line that should have it. Settled only in a provider's console: `Unconfirmed`, with that page named. Then one coverage line for **every** class: `checked (k hits → m findings)`, `checked (manual)`, `N/A (<why>)` or `blocked (<why>)`. A high row is refuted by someone who did not find it ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)), or marked `self-verified`.
