---
name: incremental-load-scan
description: "Finds why a warehouse table has duplicate, missing or stale rows: incremental loads in dbt, Spark, SQL, Python or CDC that lose late rows, double a batch or never carry a delete. Not for schedules (orchestration-scan)."
kind: skill
pack: data-engineering
allowed-tools: [Read, Grep, Glob, Bash]
---

# incremental-load-scan

A load is right when the same batch can run twice and nothing changes, a late row still arrives, and a delete reaches the copy. For each load: what happens to a row that is late, tied, changed, deleted or has no key?

## Run it

`bash <this skill's folder>/scripts/incremental-load-scan.sh <root>` (`RUN=<folder outside the repository>` keeps its tables, `DIRS="a b"` narrows) prints places to read, never findings: an empty group was searched, `NOT-RUN` was not. About 40 files or fewer, or no shell: read every file whole instead and mark classes `checked (manual)`. Go through **each** load in turn: every model, job, connector and scheduled writer. A correct merge in one says nothing about the next.

**The effective setting first.** A key or policy may stand in the model, its YAML, `dbt_project.yml`, or be a default. `scripts/model-graph.py` prints each value and where it came from, without dbt: quote both. Defaults and version gates: [`references/defaults.md`](references/defaults.md).

## Classes

One step lower for a staging or scratch table; a lost row in money or a regulatory report stays high. (`IN-n` = §n.)

- **§1 Watermark drops rows** (high for `>` with no lookback, medium for `>=` with none): ties and late rows. How late can a row be: replication lag, a mobile client, a partner's file? Safe: a sequence that only grows and is read after commit; a lookback **with** a merge.
- **§2 The same row lands twice** (high). `append` ignores the key; a NULL key never matches; a declared primary key proves nothing outside Postgres; `INSERT … SELECT` or `to_sql(append)` that a retry repeats. Safe: append-only events that a later step dedupes; replacing the whole partition.
- **§3 The wrong clock** (medium). Load time instead of the source's time; one side with no zone; the watermark saved **before** the write commits; `now()` bounding the window. Save `max(read rows)` after the commit.
- **§4 Deletes never arrive** (high). A snapshot with no hard-delete setting, a `MERGE` with no delete branch, a soft-delete flag no model filters. Does the source ever delete: an admin, a purge, an erasure? Never: refuted. Personal data kept this way is also `pii-copy-scan` §2.
- **§5 Dedup picks a different winner each run** (medium). `row_number()` ordered by one column that can tie; `dropDuplicates` on part of the row. Safe: identical in every column.
- **§6 New columns vanish** (medium). `on_schema_change` unset ignores them without a word; `sync_all_columns` drops without a word; Spark with no `mergeSchema`. Plain tables and views rebuild: refuted.
- **§7 Overwrite wipes too much** (high). Spark `overwrite` in its default mode deletes every partition. `TRUNCATE` then `INSERT` shows readers an empty table.
- **§8 Backfill doubles or loses history** (high). The same range again into an append target; `--full-refresh` when the source no longer keeps the old rows (`full_refresh: false` there); a backfill writing the live table while the schedule runs. Fix the load, then `/backfill-plan`.
- **§9 Microbatch set up wrong** (high). `event_time`, `begin` or `batch_size` missing; **a parent with no `event_time` is read in full for every batch**; no `unique_key` on Postgres, no `partition_by` on BigQuery or Spark; a lookback shorter than the lateness.
- **§10 Change capture lands wrong** (high). Deletes dropped by the connector; a table with no primary key, which sends no updates or deletes; the placeholder for an unchanged large column written over the real value; an insert-only sink, so a restarted snapshot adds the table again. Fix: an upsert sink keyed by primary key and source position.

Proof by class: [`proof-oracles.md`](../../../../snippets/proof-oracles.md) § Data engineering, on duckdb, a throwaway container or a target the user names, never on shared or production data. What clears a hit: [`precedents/data-engineering.md`](../../../../snippets/precedents/data-engineering.md).

To another skill: consumers and outboxes in app code (`messaging-scan`, `dual-write-scan`), rollups in app code (`derived-data-scan`), the cost of a merge (`warehouse-scan-audit` §2).

## Report

One line per place, opening with its full `path:line`: class, the row or run that goes wrong, who reads the result, fix, proof; `[report-with-fix]` when the code shows both ends or a proof ran, else `[report-flagged]`. Then **every** class: `checked (k hits → m findings)`, `checked (manual)`, `N/A (<why>)` or `blocked (<why>)`. A high row is refuted by someone who did not find it ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)), or marked `self-verified`.
