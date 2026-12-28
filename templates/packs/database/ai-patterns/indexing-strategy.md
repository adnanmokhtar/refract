---
name: indexing-strategy
description: "Decides whether an index is worth its write cost: the share of database time the query takes, the rows it would recover, the HOT updates it ends. Also foreign keys by engine."
kind: ai-pattern
pack: database
---

# Pattern: Indexing Strategy

> **Rule:** an index ships with the query it serves (`<path:line>`), the plan that shows the need, and a verdict on its cost. With an input missing it is `UNJUSTIFIED`, never a win.

## Is this index worth adding?

1. **Read share.** The query's part of all database time (`pg_stat_statements.total_exec_time`, or `events_statements_summary_by_digest.SUM_TIMER_WAIT`, over the sum) is the most an index can win. At 0.2% of the total, **stop**: the writes pay for ever.
2. **Recoverable.** Rows read against rows kept in the plan step it would replace. Nearly all kept: the time is in the sort, join or width, and an index changes nothing. Plan counters are per loop: multiply by `loops`.
3. **Write cost.** How often the table is written, and whether updates touch the column: on Postgres an update that changes no indexed column adds no index entry (HOT), but index that column and **every** index on the table gets a new entry on every such update. And whether the index fits in memory beside the others.

```
Index: <name> on <table>(<cols>)
  Read share:  <pct>% of total time, <calls>/<window>
  Recoverable: <R> read → <N> returned, step <step>
  Write cost:  <writes>/<window>; updates touch it: <yes/no>; HOT lost: <yes/no>; size <bytes> of <pool>
  Verdict:     WORTH IT | NOT WORTH IT, <side that loses> | UNJUSTIFIED, <missing input>
```

No fixed ratio decides. Nor does a rule of thumb about distinct values: measure `pg_stats.n_distinct`.

## Which shape

Equality columns first, then the range or the sort; usable from the left, so a two-column index is waste when a longer one starts the same way. Postgres 18 may skip a few-valued first column: prove it with a plan. A partial index serves only a query that implies its predicate, and a parameter in a generic plan does not. MySQL has neither partial nor `INCLUDE` indexes.

## Foreign keys — the engines differ, and the advice inverts

- **Postgres** makes no index on the referencing column. Without one, each delete of a parent scans the child.
- **InnoDB** makes one, and may drop it later if another index starts with that column. So "missing FK index" is usually false there: read `SHOW INDEX`. An index that does not start with the column cannot replace it, and dropping the single-column one then breaks the constraint. `sys.schema_redundant_indexes` does not know this.
- **Frameworks:** Django, Rails `references` and EF Core add one.

## Dropping one

"Never used" is only a candidate: watch a full business cycle, on every node, and never drop one that backs a unique rule or a foreign key. Check: `index-coverage-scan`.
