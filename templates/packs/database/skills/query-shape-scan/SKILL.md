---
name: query-shape-scan
description: "Finds statements whose cost grows with the table: lists with no limit, deep OFFSET, wide rows, filters no index can serve, work done in code, long IN lists, unstable paging. For list, search or export audits. Not a query per row (n-plus-one-scan)."
kind: skill
pack: database
allowed-tools: [Read, Grep, Glob, Bash]
---

# query-shape-scan

**Growth decides, not syntax.** First put each table in a group: append-only (orders, messages, ledger), grows per tenant, or bounded lookup (countries, settings). A hit on a bounded lookup is hardening.

Find out once where caps live: a base repository, a paginator default, an interceptor, a DTO maximum. A hit is cleared only when a cap was read and it reaches this path.

## Run it

```bash
bash <this skill's folder>/scripts/query-shape-scan.sh <root>
```

Its lines are places to read, never findings; a group at 0 was searched, `NOT-RUN` was not. About 40 files or fewer, or no shell: read every file whole instead and mark each class `checked (manual)`.

ORM, driver and engine facts: the one sheet for the stack found (`mikro-orm.md`, `django.md`, `engines.md` and so on) in the `n-plus-one-scan` skill's references folder.

## Classes

- **§1 No limit** (high): no cap, or one taken raw from the request (`?limit=1000000`). Also a filter that can be `undefined` and vanish, so every row returns (Prisma, TypeORM 0.3); another tenant's rows make it critical and a security row. Exports, jobs and GraphQL `first:` count. Safe: a unique-key lookup, a stream. A new cap on a public endpoint changes its contract: propose it.
- **§2 Deep OFFSET** (medium, high when the page number is unbounded on a large table). Safe: a capped depth.
- **§3 Over-fetch** (medium): a wide column (json, text, bytes) loaded and not used; rows loaded only to be counted; a wide parent repeated on each joined child.
- **§4 A predicate no index can serve** (high on a hot path, else medium): a function or cast on the column, a leading `%`, `OR` across columns, `NOT IN (subquery)`, which also returns nothing when the subquery holds a NULL. A trigram index needs three characters or more. **Under row-level security `ILIKE` is not leakproof, so the application role never uses the trigram index:** `EXPLAIN` as that role. An index a later migration dropped is no control.
- **§5 Filter, sort, sum or page in code** (high).
- **§6 Count used wrongly** (medium): compared with zero, or an exact total for every page of a large table.
- **§7 IN list with no cap** (medium, high from a request). Postgres takes 65,535 bind values at most; one array parameter is one.
- **§8 Unstable page order** (medium): the sort key is not unique, or the cursor lacks the id. Safe: a job that deletes or marks what it reads.

Which index a filter needs is `index-coverage-scan`'s.

## Proof

A plan on 100 rows proves nothing either way: use production-sized, analysed data, or `[report-flagged]` with the probe. `EXPLAIN ANALYZE` runs the statement: a write goes in `BEGIN … ROLLBACK`, and never on production without the user's explicit go. Recipes: [`proof-oracles.md`](../../../../snippets/proof-oracles.md). What clears a hit: [`precedents/performance.md`](../../../../snippets/precedents/performance.md).

## Report

One line per place, opening with its own `path:line`: the class, what is missing, who meets it, the fix in this project's own primitive, and the proof, `[report-with-fix]` when it ran, else `[report-flagged]` with the check that settles it. Then the `Verification:` line and buckets of [`refute-before-report.md`](../../../../snippets/refute-before-report.md) § 5, and for **every** class one of `checked (k hits → m findings)`, `checked (manual)`, `N/A (<why>)`, `blocked (<why>)`, `Live, unreviewed (k groups / n hits)`. Over about 100 hits: rank by who reaches them, read the top 30 groups, list the rest as unreviewed.
