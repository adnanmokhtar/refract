---
name: incremental-load-scan
description: "Use when asked why a warehouse table has duplicate, missing or stale rows, or to review an incremental load (dbt, Spark, SQL, CDC). Finds rows lost, doubled or never deleted. Not for schedules (orchestration-scan)."
kind: skill
pack: data-engineering
allowed-tools: [Read, Grep, Glob, Bash]
---

# incremental-load-scan

A load is right when the same batch can run twice and nothing changes, a late row still arrives, and a delete reaches the copy. For each load ask: which rows does this run read, which rows does it replace, and what happens to a row that is late, tied, changed, deleted or has no key?

## Run it

`bash <this skill's folder>/scripts/incremental-load-scan.sh <root>`. Each `== §…` line opens a group of places to read, not findings. Nothing under it: searched and empty. `NOT-RUN`: not searched. `RUN=<folder outside the repository>` keeps the tables, `DIRS="a b"` narrows the search.

**About 40 files or fewer, or no shell:** read every file whole, put each class to it, mark it `checked (manual)`. Go through **each** load in turn: every model, job, connector and scheduled writer. A correct merge in one says nothing about the next.

## Read the effective setting first

A key or a policy may stand in the model, its YAML, `dbt_project.yml`, or be a default. `model-graph.py` (in `scripts/`, reads the project without dbt) prints each value and where it came from: quote both. Read the tool's version from its pin. Defaults and version gates: [`references/defaults.md`](references/defaults.md).

## Classes

One step lower for a staging or scratch table. A lost row in money or a regulatory report stays high. (`IN-n` = §n.)

**§1 Watermark drops rows** (high for `>` with no lookback, medium for `>=` with none). `where updated_at > max(updated_at)`: a row with the same stamp, or one that arrives late, is never read. How late can a row be: replication lag, a mobile client, a partner's file? Safe: a sequence that only grows and is read after commit; a lookback **with** a merge on the key. → `>=` with a lookback, and the merge. V541, V542

**§2 The same row lands twice** (high). No merge key; `append`, which ignores the key; a key that is not the grain; a key that can be NULL (NULL never matches); `INSERT … SELECT` or `to_sql(append)` that a retry repeats. A declared primary key proves nothing outside Postgres. Safe: append-only events that a later step dedupes; replacing the whole partition. → the grain as `unique_key` with a `not_null` and `unique` test, `ON CONFLICT DO UPDATE`, or delete and insert in one transaction. V540

**§3 The wrong clock** (medium). The filter uses the load time, not the event or update time. One side has no zone and the other is UTC. The watermark is saved **before** the write commits, so a crash loses that window. `now()` bounds the window, so a rerun reads other rows. → filter on the source's time; save `max(read rows)` after the commit. V541

**§4 Deletes never arrive** (high). A snapshot with no hard-delete setting, a `MERGE` with no delete branch, a soft-delete flag that no model filters. Does the source ever delete: an admin, a purge, an erasure? Never: refuted. Personal data kept this way is also `pii-copy-scan` §2. → `hard_deletes: invalidate`, `when matched and op = 'd' then delete`, or filter the flag in staging. V543

**§5 Dedup picks a different winner each run** (medium). `row_number()` ordered by one column that can tie; `dropDuplicates` on part of the row. Safe: the duplicates are identical in every column. → a full order: time, then sequence, then id. V544

**§6 New columns vanish** (medium). An incremental with `on_schema_change` unset ignores a new source column without a word. `sync_all_columns` drops columns without a word. Spark reads several schema versions with no `mergeSchema`. Plain tables and views rebuild: refuted. → `append_new_columns` or `fail`, set by folder. V545

**§7 Overwrite wipes too much** (high). Spark `overwrite` in its default mode deletes every partition. `TRUNCATE` then `INSERT` shows readers an empty table. → dynamic partition overwrite, Delta `replaceWhere`, or build beside and swap. V546

**§8 Backfill doubles or loses history** (high). The same range run again into an append target; `--full-refresh` when the source no longer keeps the old rows; a backfill writing the live table while the schedule runs. → fix the load first, then `/backfill-plan`; `full_refresh: false` where history cannot be rebuilt. V549, V550

**§9 Microbatch set up wrong** (high). `event_time`, `begin` or `batch_size` missing; a parent with no `event_time` is read in full for every batch; no `unique_key` on Postgres, no `partition_by` on BigQuery or Spark; a lookback shorter than the lateness. V541

**§10 Change capture lands wrong** (high). Deletes dropped by the connector; a table with no primary key, which sends no updates or deletes; the placeholder for an unchanged large column written over the real value; a sink that only inserts, so a restarted snapshot adds the table again. → an upsert sink keyed by primary key and source position. V540, V543

## Prove it

Run the same batch twice: count and checksum stay the same (V540). Insert a row with the watermark's own stamp, and one older but inside the lookback: both are there after the next run (V541, V542). Delete a source row: it is gone or marked (V543). Overwrite one partition: the other's checksum stays (V546). Recipes: [`proof-oracles.md`](../../../../snippets/proof-oracles.md) § Data engineering. Only on a scratch target (duckdb, a throwaway container) or one the user names, never on shared or production data. What clears a hit: [`precedents/data-engineering.md`](../../../../snippets/precedents/data-engineering.md).

To another skill: consumers and outboxes in app code (`messaging-scan`, `dual-write-scan`), counters and rollups in app code (`derived-data-scan`), the cost of a merge (`warehouse-scan-audit` §2).

## Report

One line per place, opening with its full `path:line`: class, the row or run that goes wrong, who reads the result, the fix, the proof. `[report-with-fix]` when the code shows both ends or a proof ran, `[report-flagged]` when not. Then one coverage line for **every** class: `checked (k hits → m findings)`, `checked (manual)`, `N/A (<why>)` or `blocked (<why>)`. A high row is refuted by someone who did not find it ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)), or marked `self-verified`.
