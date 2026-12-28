---
name: index-coverage-scan
description: "Matches the indexes a schema really has with the filters, joins and sorts the code sends: missing, wrongly ordered, duplicate or unused indexes, foreign keys with none, indexes that slow writes. For a slow filter, join or sort, or an index audit."
kind: skill
pack: database
allowed-tools: [Read, Grep, Glob, Bash]
---

# index-coverage-scan

Match the indexes that exist after all migrations with the filters, joins and sorts the code sends. No class here is a blocker; the plan or the catalog decides.

InnoDB, Django, Rails `t.references` and EF Core create an index for a foreign key. Postgres and SQLite do not, nor does MikroORM on Postgres; Laravel follows the engine. Postgres 18 and MySQL 8 can sometimes skip a missing leading column when it has few values.

## Run it

```bash
bash <this skill's folder>/scripts/index-coverage-scan.sh <root>
```

Its lines are places to read, never findings; a group at 0 was searched, `NOT-RUN` was not. About 40 files or fewer, or no shell: read every file whole instead and mark each class `checked (manual)`.

Group H (`scripts/index-facts.py`): `NO-INDEX` nothing leads with the column; `PARTIAL-CANDIDATE` only a partial index does, so compare its `WHERE` with the query's; `SORT` the filter is served, the order is not; `UNKNOWN` the `WHERE` is built at run time, read the builder. H0 is `scripts/schema-map.py`, the schema after all migrations (`--entities` compares MikroORM entities). A high `not understood` count: read those tables by hand.

ORM, driver and engine facts: the one sheet for the stack found (`mikro-orm.md`, `django.md`, `engines.md` and so on) in the `n-plus-one-scan` skill's references folder.

## Classes

- **§1 Foreign key with no index leading with it** (medium; high when a parent is deleted or joined on a hot path). A composite `(tenant, x)` does not serve a delete by `x` alone. Safe: a partial index `WHERE x IS NOT NULL`.
- **§2 Filter or join with no matching index** (medium; high on a hot path with a plan). Count the filters a base repository or tenant filter adds, and the worker polls that run every few seconds. Safe: a small table, a filter that keeps most rows.
- **§3 Wrong order in a composite** (medium). A sort the index does not order reads every row of the key before `LIMIT`.
- **§4 Duplicate, left-prefix or invalid index** (low). Before proposing the drop: same method, no predicate, backs no constraint, and on InnoDB not the only index behind a foreign key.
- **§5 Unused index** (low, live only). Zero scans over 30 days or more, on every node, backing no constraint. A shorter window: `blocked`.
- **§6 Expression or partial index missing** (medium): the code always sends the predicate (`lower(email)`, `deleted_at IS NULL`) and only a plain index exists.
- **§7 Index that slows writes** (medium). An indexed column that a per-request update writes (`updated_at`, `last_*`, counters) ends Postgres's in-place update. Unproven without live figures.
- **§8 Partitions times indexes** (medium, live only, always `[report-flagged]`). A query that cannot prune locks every index of every partition.

Each add carries the verdict of `ai/patterns/indexing-strategy.md`: WORTH IT, NOT WORTH IT or UNJUSTIFIED. It goes through `/add-migration`; a drop is only proposed (`[report-with-proposal]`) and goes through `/migration-review`.

## Proof

The plan before and after, with the real predicate, on production-sized analysed data; for §4 both definitions from the catalog. No such data: `[report-flagged]` with the `EXPLAIN` to run. Recipes: [`proof-oracles.md`](../../../../snippets/proof-oracles.md). What clears a hit: [`precedents/performance.md`](../../../../snippets/precedents/performance.md). A reachable database whose `<host>/<db>` is confirmed: `references/live-lane.md`, read-only.

## Report

One line per place, opening with its own `path:line`: the class, what is missing, who meets it, the fix in this project's own primitive, and the proof, `[report-with-fix]` when it ran, else `[report-flagged]` with the check that settles it. Then the `Verification:` line and buckets of [`refute-before-report.md`](../../../../snippets/refute-before-report.md) § 5, and for **every** class one of `checked (k hits → m findings)`, `checked (manual)`, `N/A (<why>)`, `blocked (<why>)`, `Live, unreviewed (k groups / n hits)`. Over about 100 hits: rank by who reaches them, read the top 30 groups, list the rest as unreviewed.
