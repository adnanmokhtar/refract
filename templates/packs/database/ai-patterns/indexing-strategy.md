---
name: indexing-strategy
description: "Pattern: Indexing Strategy — decide whether an index is worth its write cost before adding it, using the query's measured share of total execution time against the write path it slows."
kind: ai-pattern
pack: database
---

# Pattern: Indexing Strategy

> **Rule:** an index ships with the query it serves (`<path:line>`), the plan that shows the need, and a verdict on its cost. With an input missing it is `UNJUSTIFIED`, never a win.

How to build it: `migrations.md`. Text search: `full-text-search.md`.

## Is this index worth adding?

### Input 1: the query's share of all database time

The most an index can win back. `pg_stat_statements.total_exec_time`, or `events_statements_summary_by_digest.SUM_TIMER_WAIT`, over the sum. A query that is 0.2% of the total wins at most 0.2%, and the writes pay for ever: **stop**.

### Input 2: how much of it an index recovers

From `EXPLAIN (ANALYZE, BUFFERS)` (MySQL 8: `EXPLAIN ANALYZE`, no format): rows read against rows returned in the step it would replace. Many read and few kept: recoverable. Nearly all kept: the time is in the sort, join or width, and an index changes nothing. Plan counters are per loop on Postgres and MySQL: multiply by `loops` before comparing totals.

### Input 3 — the write cost, on the specific write path

- **How often the table is written:** `pg_stat_user_tables`; `table_io_waits_summary_by_table`.
- **Do updates touch the column?** On Postgres an update that changes no indexed column adds no index entry at all (HOT). Index that column, and **every** index on the table gets a new entry on every such update.
- **Does it fit in memory** beside the others?

```
Index: <name> on <table>(<cols>)
  Read share:  <pct>% of total time, <calls>/<window>
  Recoverable: <R> read → <N> returned, step <step>
  Write cost:  <writes>/<window>; updates touch it: <yes/no>; HOT lost: <yes/no>; size <bytes> of <pool>
  Verdict:     WORTH IT | NOT WORTH IT, <side that loses> | UNJUSTIFIED, <missing input>
```

There is no universal ratio: the answer moves with each table's reads and writes.

## Which shape

| Shape | When | Cost |
|---|---|---|
| One column | one selective filter, or a join key | one index |
| **Composite** | filters used together, or filter and sort | usable from the left only |
| Covering (`INCLUDE`, Postgres) | the whole query from the index | larger |
| Partial (Postgres) | the query always wants a slice (`deleted_at IS NULL`) | the query must imply the predicate |
| Expression | the filter is `lower(email)` and must stay | computed on each write |
| GIN, GiST, BRIN | containment, ranges, huge append-only | engine sheet |

**Order:** equality columns first, then the range or the sort. `(tenant_id, status, created_at)` serves tenant, tenant and status, and both with the sort; not status alone (Postgres 18 may skip a few-valued first column: prove it). So a new two-column index is waste when a three-column one starts the same way.

## Do not add one when

- the table sits in memory and is read whole
- the column has few distinct values and no partial predicate fits. Measure: `pg_stats.n_distinct`, or `COUNT(DISTINCT c) / COUNT(*)`
- it is insurance: no plan, no share, no index

## Foreign keys — the engines differ, and the advice inverts

- **Postgres** makes no index on the referencing column. Without one, each delete of a parent scans the child.
- **InnoDB** makes one, and may drop it later if another index starts with that column. So "missing FK index" is usually false there: read `SHOW INDEX`. An index that does not start with the column cannot replace it, and dropping the single-column one then breaks the constraint. `sys.schema_redundant_indexes` does not know this.
- **Frameworks:** Django, Rails `references` and EF Core add one.

## Detect what is already wrong

`index-coverage-scan`: missing, duplicate, invalid and unused. "Never used" is only a candidate: watch a full business cycle, on every node, and never drop one that backs a unique rule or a foreign key.
