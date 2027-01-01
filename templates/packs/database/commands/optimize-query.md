---
description: "Makes one slow query, or the endpoint that runs it, faster: measures it, names the costly plan step, fixes that, covers its sibling queries, shows before and after. The whole database is /db-audit; slow code that is not a query is /perf-audit."
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task]
---

# /optimize-query <endpoint|sql>

`--plan` ([`plan-flag.md`](../../../snippets/plan-flag.md)): steps 1 and 2 only; the fix it would make goes to `.claude/plans/`.

## 1. Measure

An endpoint: follow it to the final SQL through the ORM's query log, and count the statements for one request. Record engine and version, the table's size, indexes and write rate, and the target ("fast enough" needs a number).

`EXPLAIN (ANALYZE, BUFFERS)` on Postgres, `EXPLAIN ANALYZE` on MySQL 8 (no `FORMAT`), against data shaped like production. It **runs** the statement: never on production, and a write goes inside a transaction you roll back. No such copy: use a captured plan; with neither, stop and say what is needed. A result from a near-empty table is `unvalidated`.

## 2. Name the cause

One of four, in this order: too many statements, no limit, too much per row, no usable index (make the predicate usable before adding one). A cache, a bigger pool or `Promise.all` is not a fix. Copying data into another table or a materialised view is the last resort: it needs an ADR and a decision card ([`decide-before-change.md`](../../../snippets/decide-before-change.md)).

**Siblings.** From the 20 costliest statements, or by searching the code, list those with the same table, filter and sort. One fix covers them all: `siblings_found = siblings_covered_by_fix`, or halt and name the rest.

## 3. An index must earn its place

**First, is the copy like production here?** Count on both, read-only: the rows the index would keep, out of the rows the query walks
without it, for the largest tenant. A share several times apart makes the gain the copy's own (17% there, 68% live: an index built,
reviewed and thrown away). Then dispatch `query-optimizer` with those counts, the SQL, plan, sizes and existing indexes. Its verdict:

- `WORTH IT`: write the migration through `/add-migration`, **not applied**.
- `NOT WORTH IT`: report that and stop. It is a valid result.
- `UNJUSTIFIED`: an input could not be measured. Name it; claim no gain.

An index whose columns already lead an existing one is refused: extend that one, or change the shape.

## 4. Change and prove

Code fixes are applied; a cap on a public list is asked first ([`ask-policy.md`](../../../snippets/ask-policy.md)). Then:

- The same rows, in the same order, on normal, empty and boundary input. Joins that multiply rows and `UNION ALL` are where this breaks.
- The plan changed as intended. A rewrite with the same plan is churn: drop it.
- The statement count does not grow between 2 and 20 rows; the time is measured on the same data.

## 5. Output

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
