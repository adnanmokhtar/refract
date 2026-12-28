---
name: derived-data-scan
description: "Finds why a dashboard total differs from its orders: rollups, counters, triggers, materialized views and day buckets in an app's own SQL that drift, double or use the wrong time zone. Not for dbt models (data-test-scan)."
kind: skill
pack: data-engineering
allowed-tools: [Read, Grep, Glob, Bash]
---

# derived-data-scan

A derived table promises to equal its source. For each: who writes it, what if that runs twice or dies halfway, which source changes does it never hear of, and which day does a row at 23:30 belong to?

## Run it

`bash <this skill's folder>/scripts/derived-data-scan.sh <root>` (`RUN=<folder outside the repository>` keeps its tables, `DIRS="a b"` narrows; needs the `incremental-load-scan` folder beside it) prints places to read, never findings: an empty group was searched, `NOT-RUN` was not. About 40 files or fewer, or no shell: read every file whole instead and mark classes `checked (manual)`. By hand: list **every** rollup, counter, snapshot, view and trigger with its writer, source columns, readers and zone; go one by one.

## Classes

One step lower for an internal counter; money stays high. §1 to §6 are `MV-1` to `MV-6`, §7 to §10 `TB-1` to `TB-4`.

- **§1 Adding twice** (high). `total = total + x` that a retry, a redelivery or a cron repeats. Safe: in the source write's own transaction, or behind a unique processed-event key in the same transaction. Fix: replace the whole period.
- **§2 Late changes missed** (high). The last N days are recomputed by **creation** date, so a refund, edit or delete on day N+3 never reaches day 1. Fix: a dirty marker per period, written on insert, update and delete. A closed day's snapshot shown as today's truth. Safe: labelled "as of".
- **§3 No check, or one that only logs** (medium). It must rebuild or fail. Safe: whole-period replacement.
- **§4 The trigger does not hear everything** (medium). Set the columns the summary reads, joins included, beside the trigger's `update of` list. `TRUNCATE`, `COPY` and bulk paths skip row triggers or the app's hooks.
- **§5 Materialized view** (medium; Postgres). Never refreshed in the repository: ask, it may be `pg_cron`. `CONCURRENTLY` needs a unique index on plain columns covering every row, and fails as the first refresh after `WITH NO DATA`. `now()` inside is frozen at the refresh.
- **§6 UTC days for a local reader** (medium). Which zone is right is a business question.
- **§7 `AT TIME ZONE` the wrong way** (high). On a column **without** a zone, one conversion says "this value is local" and shifts the wrong way: UTC in a naive column needs two, `(ts at time zone 'UTC') at time zone tz`; `timestamptz` needs one. `date_trunc` with two arguments uses the session's zone; Django `Trunc` and groupdate the app's.
- **§8 `BETWEEN` on times** (medium). Safe on `date` columns.
- **§9 `CONVERT_TZ` gives NULL** (high; MySQL) when the zone tables are not loaded (`mysql_tzinfo_to_sql`, or the managed service): every row falls in one NULL bucket.
- **§10 Fixed offsets and daylight saving** (medium); a day series made in UTC for local days. Safe: a documented zone with no daylight saving.

Bucket words of each engine and ORM: [`references/engines.md`](references/engines.md). Proof by class: [`proof-oracles.md`](../../../../snippets/proof-oracles.md) § Data engineering, on duckdb, a throwaway container or a target the user names, never on shared or production data. What clears a hit: [`precedents/data-engineering.md`](../../../../snippets/precedents/data-engineering.md).

To another skill: a report's definition or zone choice (`report-scan`), a cron's overlap (`job-lifecycle-scan`), a consumer's dedup (`messaging-scan`).

## Report

One line per place, opening with its full `path:line`: class, the row or run that goes wrong, who reads the result, fix, proof; `[report-with-fix]` when the code shows both ends or a proof ran, else `[report-flagged]`. Then **every** class: `checked (k hits → m findings)`, `checked (manual)`, `N/A (<why>)` or `blocked (<why>)`. A high row is refuted by someone who did not find it ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)), or marked `self-verified`.
