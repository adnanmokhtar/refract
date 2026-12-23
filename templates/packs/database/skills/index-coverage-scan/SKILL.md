---
name: index-coverage-scan
description: Use when asked to audit, review or check indexes or a schema before release, or why a filter, join or sort is slow, or whether an index is missing, duplicate or unused. Finds foreign keys and filters no index serves, wrong column order in composites, duplicate and unused indexes, missing partial or expression indexes, and indexes that slow writes.
kind: skill
pack: database
allowed-tools: [Read, Grep, Glob, Bash]
---

# index-coverage-scan

An access path with no index reads the whole table; an index nobody uses is paid for on every write. Both are found by matching two lists: the indexes that exist after all migrations, and the filters, joins and sorts the code sends.

Know the engine and ORM first. InnoDB, Django, Rails `t.references` and EF Core create an index for a foreign key; Postgres and SQLite do not, nor does MikroORM on Postgres. On Laravel the answer follows the engine. Postgres 18 and MySQL 8 can sometimes skip a missing leading column when it has few values.

## Pre-flight (static lane)

## Run it

```bash
bash <this skill's folder>/scripts/index-coverage-scan.sh <root>
```

Each `== <class> <what>: <count>` line opens a group. Its lines are places to read, with their callers, never findings by themselves. A group of 0 was searched and is empty; `NOT-RUN` was not searched. A long group is cut at 60 lines and names the file with the rest.

**About 40 files or fewer, or no shell:** read every file whole instead, put each class's question below to it, and mark the class `checked (manual)`.

Rows from `scripts/index-facts.py` (group H): `NO-INDEX` nothing leads with the column; `PARTIAL-CANDIDATE` only a partial index does, so compare its `WHERE` with the query's; `SORT` the filter is served, the order is not; `UNKNOWN` the `WHERE` is built at run time, read the builder. H0 is `scripts/schema-map.py`, the schema after all migrations; run it with `--entities` to compare MikroORM entities. A high `not understood` count means those tables are read by hand.
Facts for one ORM, driver or engine: open the one sheet for the stack found (`mikro-orm.md`, `prisma.md`, `django.md`, `rails.md`, `engines.md` and so on) in the references folder of the `n-plus-one-scan` skill.

## Classes

None of these is a blocker; the plan or the catalog decides.

**§1 Foreign key with no index leading with it** (medium; high when a parent is deleted or joined on a hot path). It matters when the child grows and something deletes the parent, updates its key, or joins by the column. A composite `(tenant, x)` does not serve a delete by `x` alone. Safe: a composite or a partial `WHERE x IS NOT NULL` that leads with it.

**§2 Filter or join with no matching index** (medium; high on a hot path with a plan). Count the filters a base repository or tenant filter adds. Worker polls run every few seconds: a partial index on the status they claim. Safe: a small table, a filter that keeps most rows.

**§3 Wrong order in a composite** (medium). Equality columns first, then the range or sort column. A sort the index does not order reads every row of the key before `LIMIT`.

**§4 Duplicate, left-prefix or invalid index** (low). `(a)` beside `(a, b)`. Before proposing the drop: same method, no predicate, backs no constraint, and on InnoDB not the only index behind a foreign key.

**§5 Unused index** (low, live only). Zero scans over 30 days or more, on every node, backing no constraint. A shorter window: `blocked`.

**§6 Expression or partial index missing** (medium). The code means the predicate (`lower(email)`, `deleted_at IS NULL` on every query) and only a plain index exists. A partial index serves only queries that repeat its predicate.

**§7 Index that slows writes** (medium). An indexed column that a per-request update writes (`updated_at`, `last_*`, counters) stops Postgres's in-place update. Unproven without live figures.

**§8 Partitions times indexes** (medium, live only, always `[report-flagged]`). A query that cannot prune locks every index of every partition.

## Is it worth adding?

An index is a write cost for ever. Say the reads it serves, how often, the table's write rate, and one verdict: WORTH IT, NOT WORTH IT or UNJUSTIFIED (figures missing). Method: `ai/patterns/indexing-strategy.md`. An add goes through `/add-migration` (`CREATE INDEX CONCURRENTLY` on Postgres), a drop is only proposed (`[report-with-proposal]`) and goes through `/migration-review`.

## Live lane — read-only by construction

Only when a database is reachable and its `<host>/<db>` is confirmed: `references/live-lane.md`.

## Proof

The plan before and after with the real predicate, on production-sized analysed data: before a sequential scan or a sort over many rows, after an index scan and an early stop. For §4 both definitions from the catalog. A test asserts the plan's shape, not its time. No such data: `[report-flagged]` with the `EXPLAIN` to run. Recipes: [`proof-oracles.md`](../../../../snippets/proof-oracles.md). What clears a hit: [`precedents/performance.md`](../../../../snippets/precedents/performance.md). Standard: DATA-5, CWE-1067, CWE-1089.

## Report

One line per place, opening with its own `path:line`: the class, what is missing, who reaches it, the fix in this project's own primitive, the proof. Tag it `[report-with-fix]` (the proof ran) or `[report-flagged]` (one link is unproven: name it and the check that settles it).

Then `Verification: n candidates → f findings · u unconfirmed · h hardening · r refuted`, and one coverage line for **every** class: `checked (k hits → m findings)`, `checked (manual)`, `N/A (<why>)`, `blocked (<why>)` or `Live, unreviewed (k groups / n hits)`. "No findings" without those lines is not a result.

- A high row is refuted by someone who did not find it ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)); alone, do it as a second pass and tag it `self-verified`.
- Label every number measured or estimated. Name no table, column or index that no schema file holds.
- Over about 100 hits: dismiss a folder with one read, group by helper and table, rank by who reaches it, read the top 30 groups, list the rest as unreviewed.
