---
description: "Use when asked to check, profile or audit a report, dashboard, export or analytics query: slow, wrong total, or may show another customer's data. Reads the path from filter to file, then reads the real query plan on a safe database and compares the total with the source. Read-only."
allowed-tools: [Read, Grep, Glob, Bash]
---

# /profile-report-query <report name | path:line>

Three answers for one report: who can see it, is it right, is it fast.

## Safety

- Read-only. `EXPLAIN ANALYZE` **runs** the query: only on a replica, a warehouse, or a development copy, with a statement timeout set in the session, and only for a `SELECT`. On the production primary plain `EXPLAIN` at most, and only if you were given that access.
- Use a test tenant's id. Do not print customers' rows.

## 1. Read the whole path

Route, permission check, filters, query or builder, connection it runs on, worker, column list, formatting, storage, download route, cache or summary table and what refreshes it, and the screen that shows it. Put `.claude/lenses/reporting-review.md` to them. Print the final SQL as the builder makes it, for the usual filters and with none.

## 2. Who can see it

Point at the line where tenant and row permission enter the query, and where their values come from. Missing, or from the request: report it first, as a blocker. Follow it through joins, subqueries, summary tables, cache keys, job keys and the download route.

## 3. Is it right

- Joins that multiply rows before a sum. Compare `count(*)` with `count(distinct id)`.
- Refunds, cancelled, deleted and test rows: in or out, and does the label say so?
- Currencies added together; ratios averaged; empty groups missing; null treated as zero.
- Day edges and grouping in the business's zone; the last day included.
- The same figure elsewhere: same rule?
- On a development copy, work out one small tenant and period a second way from the base rows. Print both numbers.

## 4. Is it fast

Run with realistic values: the largest tenant, the widest range allowed. Read the plan for:

- a scan of the whole table where a range was meant, and the index it lacks (tenant, date, id)
- estimated and real rows far apart
- a sort or hash written to disk
- a loop repeated many thousand times
- rows read against rows returned
- `OFFSET`; a function around the date column
- all rows collected in the application

Then: which connection, what timeout, how often is it run?

## Report

```
## <report>  <path:line>: <NO-GO | GO-UNVERIFIED (n) | GO>
Connection=<primary | replica | …> timeout=<…>   Tenant filter=<path:line, value from …>
Total: report=<…>  second way=<…>  <equal | off by …>
Plan (<database>, tenant rows=<n>, range=<…>): <the lines that matter, word for word>   time=<ms>
<path:line>  <BLOCKER|HIGH|MEDIUM|LOW>  <access | wrong | slow | other>  <what someone sees>. Fix: <index or rewrite as text>
Not checked: <…> · <why>
## What to do next
```

Never print a plan or count you did not get from the database. No database: do the reading, say GO-UNVERIFIED at best. Every finding has its own line, worst first. An index is proposed, not created: it goes through the project's migrations.
