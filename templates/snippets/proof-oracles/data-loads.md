# Proof oracles: data engineering, loads and derived data

Read [`../proof-oracles.md`](../proof-oracles.md) first: the rules every proof follows.

Run the project's own model, loader or query on a **scratch target**: duckdb from committed seeds, a throwaway container, a rolled-back transaction. Never a shared or production target. Family **R** is a replay, **L** late and edge data, **C** writes during a read, **M** a planted bad row a data test must catch, **T** a tool exit, **S** a static fact with both ends, **D** dry-run bytes.

- dbt: `--profiles-dir "$OUT"` with a duckdb profile, `DBT_SEND_ANONYMOUS_USAGE_STATS=False`. Airflow: `AIRFLOW_HOME="$OUT/airflow"`.
- Seed the edge: a tie at the watermark, a late row, an update after the window, a delete, a NULL key, an empty batch, a DST day.
- Compare `count(*)`, distinct keys and a row checksum exactly.
- On a per-byte warehouse state the dry-run bytes first; above the user's bound, `NOT-RUN (bound)`.

Settled questions: [`../precedents/data-engineering.md`](../precedents/data-engineering.md).

## Harnesses

- **The graph** (every dbt row): `python3 -I -B .claude/skills/incremental-load-scan/scripts/model-graph.py
  <root> --out="$RUN/graph" --configs --tests --edges` (exit 0 built, 2 blocked, 4 no dbt project;
  `--self-test` covers the parser). Re-check a fix with the same command: the candidate row is gone, or
  its effective value's source changed.
- **Offline dbt** (V540–V547, V553, V555–V557, V569): `dbt-duckdb`, `dbt seed`, `dbt build --target scratch`.
  An incremental replay runs the model twice with `--vars` naming the batch; a dbt unit test overrides
  `is_incremental` and mocks `this`. No dbt: run the compiled SQL from `target/`, or the model with
  `ref()` replaced, in `python3 -c 'import duckdb'`. No duckdb: `NOT-RUN`.
- **Containers** (V547, V548, V552, V558, V560, V561, V563–V565): a throwaway Postgres or MySQL
  (`--rm`, a name the run owns, a port on 127.0.0.1) with the project's migrations, the job or query run
  from its own module; MySQL TB-3 runs once before and once after `mysql_tzinfo_to_sql`. The report says
  a container was started and that it was removed.
- **Airflow** (V549–V551): `DagBag` in pytest; `task.execute(context)` with a context for a past
  interval; `airflow dags test <id> <date>` only where the metadata DB is the run's own SQLite.

## Class variants

### V540. Replay twice (`incremental-load-scan` §2, §7, §10; `orchestration-scan` §5)

- the same batch twice; the same range backfilled twice; killed between the delete and the insert, then rerun; an Airflow task twice for one interval; a NULL in each key column
- pass: count and checksum unchanged, no NULL-key duplicate (an append-only event table deduplicated downstream is the control, `precedents/data-engineering.md` § 1)

### V541. Late row (`incremental-load-scan` §1, §3, §9)

- inside the lookback; outside it (documented as missed); a DST fall-back local 01:30 row; a row whose load stamp is newer than its event stamp; the empty target bootstrapping once
- pass: present after the next run (a `>` with a lookback and a merge is the control, § 2)

### V542. Tie row (`incremental-load-scan` §1)

- **Proof**: a row carrying the watermark's exact timestamp, committed after the run, is present after the next
- second-precision clocks; a batch insert whose rows straddle the run boundary
- pass: both loaded once

### V543. Delete reaches the target (`incremental-load-scan` §4, §10)

- a hard delete; delete then re-insert of the same key; a CDC delete with and without tombstone; a PK-less table under the default replica identity; a connector restart mid-snapshot; an unchanged TOASTed column
- pass: absent or flagged, no duplicate, the TOASTed value kept (a source that never deletes is the control, § 16)

### V544. Shuffle (`incremental-load-scan` §5; `grain-probe` §4)

- **Proof**: ten seeded input orders give one dedup output checksum; a composite key joined with no separator collides on a crafted pair (`'ab'||'1'` and `'a'||'b1'`)
- tied order keys with different payloads
- pass: one checksum; no collision (full-row duplicates are the control, § 15)

### V545. Added column (`incremental-load-scan` §6)

- an added column; a removed one; a type widening
- pass: carried or failed per the declared policy, never silently dropped

### V546. Partition scope (`incremental-load-scan` §7)

- **Proof**: write two partitions, overwrite one: the other's checksum is unchanged, and no reader sees an empty table
- static overwrite with `partitionBy`; `insert_overwrite` with and without `partitions`; truncate-and-reload under a reader
- pass: as the proof (Delta `replaceWhere` is the control, § 28)

### V547. Rollup replay (`derived-data-scan` §1)

- the job twice; killed mid-batch and rerun; two workers at once; a consumer redelivery
- pass: rollup = recompute (a whole-day replacement or a guarded increment is the control, § 20, § 22)

### V548. Change after the window (`derived-data-scan` §2)

- a refund at D+3; a status change at D+10; an edited amount; a delete
- pass: rollup(D) restated, or the snapshot labelled point-in-time where it is read (a closed-period snapshot is the control, § 38)

### V549. Interval replay (`orchestration-scan` §1, §2, §7, §8; `incremental-load-scan` §8)

- **Proof**: the task run for a past interval reads only that interval, whatever the wall clock; the rendered `data_interval_end > data_interval_start`; `DagBag(include_examples=False).import_errors == {}` on the locked Airflow
- two reserializations of the DAG give the same hash; AF3 DagBag import; a cron schedule rendering `data_interval_*`
- pass: as the proof (a `datetime.now()` in a log line is the control, § 13)

### V550. Overlap and range backfill (`orchestration-scan` §3, §9; `incremental-load-scan` §8)

- two runs at once on one partition; a range backfill twice; a Dagster single-run backfill over three partitions
- pass: no duplicate, every partition written once

### V551. Upstream gate (`orchestration-scan` §4, §6)

- the load fails; the sensor's upstream never lands; the sensor's poke holds a slot
- pass: publish skipped; the sensor times out and alerts (a cleanup task with `all_done` is the control)

### V552. DST and midnight corpus (`derived-data-scan` §7–§10; `contract-diff` §6)

- **Proof**: the real bucket SQL in a scratch DB with session zone UTC: Berlin 2026-03-29 / 2026-10-25, New York 2026-03-08 / 2026-11-01, a Riyadh control, a row at local midnight, 2026-06-01T22:30Z (→ Berlin and Riyadh 2026-06-02, New York 2026-06-01)
- naive and aware columns; one and two `AT TIME ZONE`; `BETWEEN` against half-open windows; MySQL `CONVERT_TZ` before and after zone tables; numeric offsets on a DST zone; Kolkata (+05:30) and Kathmandu (+05:45)
- pass: every row in exactly one declared local day; 23/25 hourly buckets on DST days (the double conversion on a UTC-holding naive column is the control, § 27)

### V563. Refresh under reads (`derived-data-scan` §5)

- a plain refresh on a request path; `CONCURRENTLY` without a qualifying unique index; `now()` in the definition
- pass: no blocked reader, the refresh succeeds (an off-hours refresh of a small view is the control, § 25)

### V564. Recompute equality (`derived-data-scan` §3, §4, §6; `data-test-scan` §6)

- **Proof**: derived against a recompute from source over a golden history
- a late change; a delete; a column the trigger does not cover; `TRUNCATE` or a bulk path; a tenant-zone day read from UTC-day facts
- pass: zero diff, or the reconcile marks the day stale and fails (a full recompute is the control, § 22)
