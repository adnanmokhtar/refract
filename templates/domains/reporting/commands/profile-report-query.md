---
description: "Profiles or checks a report, dashboard, export or analytics query that is slow, shows a wrong total, or may show another customer's data: reads the path, the real query plan on a safe database, and compares the total. Read-only."
allowed-tools: [Read, Grep, Glob, Bash]
---

# /profile-report-query <report name | path:line>

Three answers for one report: who can see it, is it right, is it fast.

## Safety

- Read-only. `EXPLAIN ANALYZE` **runs** the query: only on a replica, a warehouse, or a development copy, with a statement timeout set in the session, and only for a `SELECT`. On the production primary plain `EXPLAIN` at most, and only if you were given that access.
- Use a test tenant's id. Do not print customers' rows.

Put `.claude/lenses/reporting-review.md` to the whole path: route, permission, filters, builder, connection, worker, columns, formatting, storage, download route, summary table and what refreshes it, screen. Print the final SQL as the builder makes it, for the usual filters and with none.

**Who can see it.** The line where tenant and row permission enter the query, and where their values come from. Missing, or from the request: report it first, as a blocker. Follow it through joins, subqueries, summary tables, cache keys, job keys and the download route.

**Is it right**
- Joins that multiply rows before a sum: compare `count(*)` with `count(distinct id)`.
- Refunds, cancelled, deleted and test rows: in or out, and does the label say so?
- Currencies added; ratios averaged; empty groups missing; null as zero; the last day cut.
- The same figure elsewhere: same rule?
- On a development copy, work out one small tenant and period a second way from the base rows. Print both numbers.

**Is it fast**: run with the largest tenant and the widest range allowed. In the plan: a full scan where a range was meant, and the index it lacks (tenant, date, id); estimated and real rows far apart; a sort or hash on disk; a loop repeated thousands of times; a function around the date column; rows read against rows returned. Then: which connection, what timeout, how often is it run, are all rows collected in the application?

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

Never print a plan or count you did not get from the database. No database: do the reading, say GO-UNVERIFIED at best. A line per finding, worst first. An index is proposed, not created: it goes through the project's migrations.
