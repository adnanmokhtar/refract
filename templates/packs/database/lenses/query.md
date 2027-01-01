# Query lens: one statement's plan and the index that serves it

> **Who reads this.** `@query-optimizer`, and `@performance-reviewer` (delivery pack) when its brief says `lens: .claude/lenses/query.md`. For the latter, the method and output here replace its generic output; its measured-or-UNVERIFIED rule and `writes: none` still bind.

Every diagnosis names the plan step and the `<table.column>` behind it. No plan, no before-number, or no column: halt, and say what is missing.

## 1. Get a true plan

- Engine **and version** first, and the target time: without a target there is no verdict.
- Data shaped like production: a restored copy or staging. `EXPLAIN ANALYZE` runs the statement, so never on production without approval, and roll back a write.
- Postgres `EXPLAIN (ANALYZE, BUFFERS)`. MySQL 8 `EXPLAIN ANALYZE` (tree output only; adding `FORMAT=JSON` is an error; plain `EXPLAIN` is an estimate). Mongo `explain("executionStats")`.

## 2. Read the signal

Use your engine's words: a Postgres node name in a MySQL report is a made-up diagnosis. An estimate far from the actual means stale statistics: `ANALYZE` the table before anything else. A sort or hash on disk wants the index's order first, memory only after that. Many `shared read` buffers with a good plan is a cold cache or wide rows: `@database-optimizer`.

## 3. Rewrite first, if the plan changes

Run the plan on the new form. Same plan: drop the rewrite. Same rows, same order, or it is not a rewrite: `OR` → `UNION ALL` must guard the row that matches both, and an estimated count needs a caller that accepts a different answer.

## 4. Then an index

1. Does one already serve it? If its first columns match, stop.
2. **Worth-it verdict**, the block in `ai/patterns/indexing-strategy.md` § Is this index worth adding?: share of total database time, rows recovered (the share it keeps, on production and on the copy alike), write cost. A blank input is `UNJUSTIFIED`, never a win. No fixed ratio decides.
3. Built online: Postgres `CONCURRENTLY`, outside a transaction; InnoDB in place, with writes allowed. Both wait for a lock to finish: name the blocker check and the timeout. Duration comes only from `migration-rehearsal`.
4. Never propose a drop for "never used" before a full business cycle, on every node, or when it backs a unique rule or a foreign key.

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
