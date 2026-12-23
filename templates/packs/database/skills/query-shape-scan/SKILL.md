---
name: query-shape-scan
description: Use when asked to audit, review or check queries, list endpoints, search or exports before release, or what gets slow as tables grow. Finds reads with no limit, deep OFFSET, whole rows loaded for a few columns, predicates no index can serve, filtering or paging in code, counts used as existence checks, uncapped IN lists and unstable page order.
kind: skill
pack: database
allowed-tools: [Read, Grep, Glob, Bash]
---

# query-shape-scan

One statement whose cost grows with its table. It works today and fails next year without a line changing.

**Growth decides, not syntax.** Put each table a hit touches in one group first: *append-only or event* (orders, messages, ledger), *grows per tenant*, or *bounded lookup* (countries, settings). A hit on a bounded lookup is hardening.

Find out once where caps live: a base repository, a paginator default, an interceptor, a DTO maximum. A hit is cleared only when a cap is read and it reaches this path.

## Run it

```bash
bash <this skill's folder>/scripts/query-shape-scan.sh <root>
```

Each `== <class> <what>: <count>` line opens a group. Its lines are places to read, with their callers, never findings by themselves. A group of 0 was searched and is empty; `NOT-RUN` was not searched. A long group is cut at 60 lines and names the file with the rest.

**About 40 files or fewer, or no shell:** read every file whole instead, put each class's question below to it, and mark the class `checked (manual)`.

Facts for one ORM, driver or engine: open the one sheet for the stack found (`mikro-orm.md`, `prisma.md`, `django.md`, `rails.md`, `engines.md` and so on) in the references folder of the `n-plus-one-scan` skill.

## Classes

Severity assumes production reaches it on a growing table.

**§1 No limit** (high). A list read with no cap; a cap taken raw from the request (`?limit=1000000` is honoured); a filter that can be `undefined` and vanish, so every row returns (Prisma, TypeORM 0.3; another tenant's rows make it critical and a security row). Check exports, admin lists, jobs and GraphQL `first:` too. Safe: a unique-key lookup, a stream or keyset chunks in a job. A new cap on a public endpoint changes its contract: propose it, do not assume it.

**§2 Deep OFFSET** (medium, high when the page number is unbounded on a large table). The skipped rows are still computed. Fix: keyset on the sort key plus the id. Safe: a small table, a capped depth.

**§3 Over-fetch** (medium). `SELECT *` or a full entity where the consumer uses three fields and a wide column (json, text, bytes) comes along; rows loaded only to be counted; a wide parent repeated on each joined child.

**§4 A predicate no index can serve** (high on a hot path, else medium). A function or cast around the column, a leading `%`, `OR` across columns, `NOT IN (subquery)` (also returns nothing when the subquery holds a NULL). Fix: an expression or trigram index, a range in place of the cast, `NOT EXISTS`, a union. Trigram needs three characters or more. Under row-level security `ILIKE` is not leakproof, so a trigram index is not used by the application role: `EXPLAIN` as that role. An index that a later migration dropped is no control.

**§5 Filter, sort, sum or page in code** (high). Rows are fetched to be thrown away. Fix: put it in the statement.

**§6 Count used wrongly** (medium). A count compared with zero (use exists or one row); an exact total computed for every page of a large table.

**§7 IN list with no cap** (medium, high from a request). Its size comes from the request or an unbounded read. Postgres allows 65,535 bind values at most. Fix: a cap, chunks, or one array parameter.

**§8 Unstable page order** (medium). A paged read ordered by one column that is not unique: rows repeat or vanish between pages. Fix: add the id as the last key, in the cursor too. Safe: a job that deletes or marks what it reads.

One statement per loop element is `n-plus-one-scan`; which index a filter needs is `index-coverage-scan`.

## Proof

- §1, §7: seed one row more than the cap; call with no limit, `0`, `-1`, `1e9` and `abc`; the response stays within the cap and the SQL carries `LIMIT`.
- §2, §4: a plan on production-sized, analysed data. A plan on a 100-row table proves nothing either way.
- §8: rows with equal sort keys across a page boundary; walk every page; the union equals the set.
- §3, §5, §6: the captured SQL carries the column list, predicate, sum or `EXISTS`.

`EXPLAIN ANALYZE` runs the statement: wrap a write in `BEGIN … ROLLBACK`, and never run it on production without the user's explicit go. No data at hand: `[report-flagged]` with that probe. Recipes: [`proof-oracles.md`](../../../../snippets/proof-oracles.md). What clears a hit: [`precedents/performance.md`](../../../../snippets/precedents/performance.md). Standard: CWE-1049, CWE-1067, CWE-770.

## Report

One line per place, opening with its own `path:line`: the class, what is missing, who reaches it, the fix in this project's own primitive, the proof. Tag it `[report-with-fix]` (the proof ran) or `[report-flagged]` (one link is unproven: name it and the check that settles it).

Then `Verification: n candidates → f findings · u unconfirmed · h hardening · r refuted`, and one coverage line for **every** class: `checked (k hits → m findings)`, `checked (manual)`, `N/A (<why>)`, `blocked (<why>)` or `Live, unreviewed (k groups / n hits)`. "No findings" without those lines is not a result.

- A high row is refuted by someone who did not find it ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)); alone, do it as a second pass and tag it `self-verified`.
- Label every number measured or estimated. Name no table, column or index that no schema file holds.
- Over about 100 hits: dismiss a folder with one read, group by helper and table, rank by who reaches it, read the top 30 groups, list the rest as unreviewed.
