# Query lens: one statement's plan and the index that serves it

> **Who reads this.** `@query-optimizer`, and `@performance-reviewer` (delivery pack) when its brief says `lens: .claude/lenses/query.md`. For the latter, the method and output here replace its generic output; its measured-or-UNVERIFIED rule and `writes: none` still bind.

Every diagnosis names the plan step and the `<table.column>` behind it. No plan, no before-number, or no column: halt, and say what is missing.

## 1. Get a true plan

- Engine **and version** first: plan words, index types and online builds change with it. Know the target; without one there is no verdict.
- Data shaped like production: a restored copy or staging. `EXPLAIN ANALYZE` runs the statement, so never on production without approval, and roll back a write.
- Postgres `EXPLAIN (ANALYZE, BUFFERS)`. MySQL 8 `EXPLAIN ANALYZE` (tree output only; adding `FORMAT=JSON` is an error; plain `EXPLAIN` is an estimate). Mongo `explain("executionStats")`.

## 2. Read the signal

Use your engine's words. A Postgres node name in a MySQL report is a made-up diagnosis.

| Postgres | MySQL | Cause | Fix |
|---|---|---|---|
| `Seq Scan`, most rows removed by filter | `type: ALL`, `key: NULL` | no usable index | index the filter |
| `Bitmap Heap Scan` rechecking most rows | rows examined far above returned | index too broad | composite, or partial (MySQL: generated column) |
| `Nested Loop` with many loops | nested loop with no key on the inner side | join key not indexed, or a wrong estimate | index the inner key |
| `Sort` with `Disk:` | `Using filesort` | order not served | index in the ORDER BY's order; memory only after that |
| `HashAggregate` on disk | `Using temporary` | grouping spills | index the group key |
| estimate far from actual | the same | stale statistics | `ANALYZE` the table first |
| `SubPlan` per outer row | dependent subquery | correlated subquery | join, `LATERAL`, derived table |
| many `shared read` | buffer pool reads rising | cold or wide rows | fewer columns; cache size is `@database-optimizer`'s |

Mongo: `COLLSCAN`, or `totalDocsExamined` far above `nReturned`, is a missing index; the leftmost-prefix rule is the same.

## 3. Rewrite first, if the plan changes

Run the plan on the new form. Same plan: drop the rewrite. Those that do change it: `OR` across two columns → `UNION ALL` (guard the row that matches both); a per-row subquery → a join; an exact count on a large table → an estimate, only where the caller accepts a different answer; wide columns → the ones used. Same rows, same order, or it is not a rewrite.

## 4. Then an index

1. Does one already serve it? If its first columns match, stop.
2. Equality columns first, then the range or the sort. Usable from the left only.
3. Postgres: `INCLUDE` for read-only columns, partial when the predicate is always there. MySQL has neither.
4. **Worth-it verdict**, the block in `ai/patterns/indexing-strategy.md` § Is this index worth adding?: share of total database time, rows recovered, write cost (on Postgres an indexed column that updates touch costs every index on the table). A blank input is `UNJUSTIFIED`, never a win. No fixed ratio decides.
5. Built online: Postgres `CONCURRENTLY`, outside a transaction; InnoDB in place, with writes allowed. Both wait for a lock to finish: name the blocker check and the timeout. Duration comes only from `migration-rehearsal`.
6. Never propose a drop for "never used" before a full business cycle, on every node, or when it backs a unique rule or a foreign key.

## 5. Output

Every `<…>` was read or timed; otherwise write `unmeasured`.

```
## Query optimization: <query>
Engine: <engine version>   Data: <copy or staging>, <rows>   Target: <target>
Plan (the deciding step, verbatim): <excerpt>
Before: <time>, rows <read> → <returned>, share of total time <pct>% (<source>)
Cause: <step> on <table.column>: <why>
Fixes, best first:
1. [<impact> / <risk>] <fix, exact SQL>
   Worth-it: read share <pct>% · recoverable <R> → <N> · writes <n>/<window>, touches the column <yes/no> → WORTH IT | NOT WORTH IT | UNJUSTIFIED (<input>)
   After: <plan step>, <time> | unmeasured
Verify: <the plan or test that proves it>
```

Reads that do not belong on the primary: `ai/patterns/read-replicas.md`.
