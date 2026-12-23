---
name: derived-data-scan
description: "Use when asked why a dashboard total differs from its orders, or to review rollups, counters, materialized views and day buckets in an app's SQL. Finds drift and time zone faults. Not for dbt models (data-test-scan)."
kind: skill
pack: data-engineering
allowed-tools: [Read, Grep, Glob, Bash]
---

# derived-data-scan

A derived table is a promise that it equals its source. For each one ask: who writes it, what happens if that runs twice or dies halfway, which source changes does it never hear of, and which day does a row at 23:30 belong to?

## Run it

`bash <this skill's folder>/scripts/derived-data-scan.sh <root>`. Each `== §…` line opens a group of places to read, not findings. Nothing under it: searched and empty. `NOT-RUN`: not searched. It needs the `incremental-load-scan` folder beside it (shared script and dbt reader). `RUN=<folder outside the repository>` keeps the tables, `DIRS="a b"` narrows the search.

**About 40 files or fewer, or no shell:** read every file whole, put each class to it, mark it `checked (manual)`. List **every** rollup, counter, snapshot, view and trigger, with its writer, its source columns, its readers and its zone. Then go one by one.

## Classes

One step lower for an internal counter; money stays high. §1 to §6 are `MV-1` to `MV-6`, §7 to §10 are `TB-1` to `TB-4`.

**§1 Adding twice** (high). `total = total + x` in a cron, a queue job with retries, an event handler or a consumer. A replay counts again. Safe: in the same transaction as the source write; a processed-event key, unique, in the same transaction. → recompute and replace the whole period, in one transaction. V547

**§2 Late changes missed** (high). The job recomputes the last N days by **creation** date; a refund, edit or delete on day N+3 never reaches day 1. Or a snapshot of a closed day is shown as today's truth. Safe: labelled "as of". → a marker per dirty period, written on insert, update and delete. V548

**§3 No check, or one that only logs** (medium). Nothing compares the table with its source, or the mismatch goes to a warning nobody reads. Safe: whole-period replacement. → the check marks the period stale and rebuilds it, or fails. V564

**§4 The trigger does not hear everything** (medium). Write the columns the summary reads beside the trigger's `update of` list, joins included. A column missing, no `delete` or `insert` trigger, or `TRUNCATE`, `COPY`, bulk deletes and purges that skip row triggers. → every column and path, and a test that holds the two lists equal. V564

**§5 Materialized view** (medium; Postgres only). Never refreshed in the repository (ask: it may be `pg_cron`); a refresh that blocks readers; `CONCURRENTLY` with no unique index on plain columns covering every row, which fails; the first refresh after `WITH NO DATA` cannot be concurrent; `now()` inside, frozen at the refresh. V563

**§6 UTC days for a local reader** (medium). Totals stored per UTC day, read as the tenant's days. Safe: smaller buckets kept beside them; one documented zone. Which zone is right is a business question. V564

**§7 `AT TIME ZONE` the wrong way** (high). On a column **without** a zone, one conversion says "this value is local" and shifts the wrong way. Read the column's type and what the app writes in it. UTC in a naive column needs two: `(ts at time zone 'UTC') at time zone tz`. On `timestamptz` one is right. `date_trunc` with two arguments uses the session's zone; Django `Trunc` and groupdate use the app's. V552

**§8 `BETWEEN` on times** (medium). The first moment of the next day is counted twice, or `23:59:59` drops the last second. Safe on `date` columns. → `>= start and < end`. V552

**§9 `CONVERT_TZ` gives NULL** (high; MySQL). A named zone needs the zone tables loaded (`mysql_tzinfo_to_sql`, or the managed service does it). Not loaded: every row falls in one NULL bucket. V552

**§10 Fixed offsets and daylight saving** (medium). `+01` for Berlin, `+ interval '3 hours'`, a day series made in UTC for local days. Safe: a documented zone with no daylight saving. → the zone's name; the series built in local time. V552

## Prove it

Run the job twice, and kill it halfway and run again: the table equals a full recompute (V547). Date a refund after the window (V548). Change a source column the trigger does not list (V564). Refresh while readers read (V563). Put rows at local midnight, at 22:30 UTC and on the two daylight-saving days through the real query (V552). Recipes: [`proof-oracles.md`](../../../../snippets/proof-oracles.md) § Data engineering. Only on a scratch target (duckdb, a throwaway container) or one the user names, never on shared or production data. What clears a hit: [`precedents/data-engineering.md`](../../../../snippets/precedents/data-engineering.md).

The adapters and their own bucket words: [`references/engines.md`](references/engines.md). To another skill: a report's definition or zone choice (`report-scan`), a cron's overlap (`job-lifecycle-scan`), a consumer's dedup (`messaging-scan`).

## Report

One line per place, opening with its full `path:line`: class, the row or run that goes wrong, who reads the result, the fix, the proof. `[report-with-fix]` when the code shows both ends or a proof ran, `[report-flagged]` when not. Then one coverage line for **every** class: `checked (k hits → m findings)`, `checked (manual)`, `N/A (<why>)` or `blocked (<why>)`. A high row is refuted by someone who did not find it ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)), or marked `self-verified`.
