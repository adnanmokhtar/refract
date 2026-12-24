---
description: Use when one query, or the endpoint that runs it, is slow and must be made faster. Measures it, names the plan step that costs, fixes that (a rewrite, a batch, a limit, or an index that earns its write cost), covers its sibling queries, and shows before and after. Not for the whole database (/db-audit) or slow code that is not a query (/perf-audit).
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task]
---

# /optimize-query <endpoint|sql>

Wrong ask? A new endpoint → `/add-endpoint`; a schema change → `/add-migration`; wrong results → `/fix-bug`.

`--plan` ([`plan-flag.md`](../../../snippets/plan-flag.md)): steps 1 to 3 only; the fix it would make goes to `.claude/plans/`.

## 1. Get the real query

An endpoint: follow it to the final SQL through the ORM's query log. Count the statements for one request. Record the engine and version, the table's size and indexes, how often it is written, and the target ("fast enough" needs a number).

## 2. Baseline

`EXPLAIN (ANALYZE, BUFFERS)` on Postgres, `EXPLAIN ANALYZE` on MySQL 8 (no `FORMAT`), against data shaped like production. It **runs** the statement: never on production, and a write goes inside a transaction you roll back. No such copy: use a captured plan; with neither, stop and say what is needed. A result from a near-empty table is `unvalidated`.

Name the one step that costs, with rows read against rows returned.

## 3. Which of the four is it?

| Cause | Sign | Fix |
|---|---|---|
| Too many statements | the count grows with the rows | one batched or joined read, at the call site |
| No limit | rows returned grow with the table | a capped page, keyset when deep |
| Too much per row | wide or unused columns, work done in code | select the columns; push filter and sum into SQL |
| No usable index | many read, few kept; or a sort | first make the predicate usable (no function on the column); then an index, § 4 |

Nearly every slow query is one of these. A cache, a bigger pool or `Promise.all` is not a fix. Copying data into another table or a materialised view is the last resort: it needs an ADR and a decision card ([`decide-before-change.md`](../../../snippets/decide-before-change.md)).

**Siblings.** From the 20 costliest statements (`pg_stat_statements`; `events_statements_summary_by_digest`), or by searching the code, list those with the same table, filter and sort. One fix covers them all: `siblings_found = siblings_covered_by_fix`, or halt and name the rest.

## 4. An index must earn its place

Dispatch `query-optimizer` with the SQL, plan, sizes and existing indexes. The verdict (`ai/patterns/indexing-strategy.md` § Is this index worth adding?) compares three measured things: this query's share of all database time; rows read against returned in the step the index replaces; the write rate, and whether updates touch the column.

- `WORTH IT`: write the migration through `/add-migration`, **not applied**.
- `NOT WORTH IT`: report that and stop. It is a valid result.
- `UNJUSTIFIED`: an input could not be measured. Name it; claim no gain.

An index whose columns already lead an existing one is refused: extend that one, or change the shape.

## 5. Change and prove

Code fixes (batch, limit, columns, predicate) are applied; a cap on a public list is asked first ([`ask-policy.md`](../../../snippets/ask-policy.md)). Then:

- The same rows come back, in the same order, on normal, empty and boundary input. Joins that multiply rows and `UNION ALL` are where this breaks.
- The plan changed as intended. A rewrite with the same plan is churn: drop it.
- The statement count does not grow between 2 and 20 rows.
- The time is measured on the same data, before and after.

## 6. Output

```
Query: <sql or endpoint>   Table: orders ~<rows>   Engine: <version>   Measured on: <where>
Before: <plan step>, <time>, rows <read> → <returned>, <n> statements
Cause: <one of the four>, at <path:line>
Siblings: 3 found, 3 covered
Index verdict: read share <pct>% · recoverable <R> → <N> · writes <n>/<window>, touches the column: no → WORTH IT
Fix: <what changed>; migration <path> (NOT applied)
After: <plan step>, <time>, <n> statements
```

No number without its run. One line in `ai/status.md`. Next: `/migration-review` for the migration, `/learn-from-task`.
