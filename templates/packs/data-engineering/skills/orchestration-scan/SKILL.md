---
name: orchestration-scan
description: "Reviews Airflow, Dagster and Prefect pipelines: runs that read the wrong day, overlap, publish after a failure, wait for ever, or break on Airflow 3. Not for the load itself (incremental-load-scan) or an app's cron jobs."
kind: skill
pack: data-engineering
allowed-tools: [Read, Grep, Glob, Bash]
---

# orchestration-scan

A run for a day must read that day whenever it runs, may run twice without harm, and must not publish when its input failed. The faults hide in defaults: read the version pin and [`references/versions.md`](references/versions.md) first.

## Run it

`bash <this skill's folder>/scripts/orchestration-scan.sh <root>` (`RUN=<folder outside the repository>` keeps its tables, `DIRS="a b"` narrows; needs the `incremental-load-scan` folder beside it) prints places to read, never findings: an empty group was searched, `NOT-RUN` was not. About 40 files or fewer, or no shell: read every file whole instead and mark classes `checked (manual)`. Fill one row for **every** task: window, parse, overlap, trigger rule, retries, wait, timeout, each with its effective value and source (the task, `default_args`, the DAG, `airflow.cfg`, the version's default).

## Classes

One step lower when the DAG only notifies or cleans up. No version pin: §7, §8 and every default are `[report-flagged]`. (`OR-n` = §n.)

- **§1 The clock picks the data** (high): it selects rows, names a partition or builds a path. Safe: a log line or temp name. Fix: `data_interval_start` and `_end`, `context.partition_key`.
- **§2 Work while the file is parsed** (high). A variable, database, network or secrets call at module level or in the `with DAG` body; a `start_date` or DAG argument taken from the clock.
- **§3 Two runs write the same place** (medium). `max_active_runs` above 1 or unset on a shared table or partition. `catchup` not written down: Airflow 2 fills all history, Airflow 3 leaves gaps. Fix the write first, then the limits.
- **§4 Publishes after a failure** (high). `all_done`, `always` or `one_success` on a task that sends, swaps, exports or says "ready". Safe: cleanup and alert tasks.
- **§5 A retry repeats the effect** (high). Read the write itself (`incremental-load-scan` §2) and cite it both ways. In Prefect 3 a cached task runs again when results are not kept.
- **§6 Waits for ever, or does not wait** (medium). A sensor with no `timeout`, or in `poke` mode holding a slot. A DAG that starts "one hour later" and hopes the other is done.
- **§7 Removed in Airflow 3** (high on 3, low on 2): names in the sheet, and metadata database sessions in tasks. `ruff check --select AIR --no-cache` finds them when installed.
- **§8 An empty window on Airflow 3** (high). A cron string now makes start and end the same moment: a query between the two reads nothing, and the run is green. Safe: `CronDataIntervalTimetable`, or `create_cron_data_intervals` on.
- **§9 Dagster** (high). `BackfillPolicy.single_run()` hands over a range while the asset reads one `partition_key`: one partition is written, the rest are marked done. A check without `blocking=True` lets bad data flow on.

Proof by class: [`proof-oracles.md`](../../../../snippets/proof-oracles.md) § Data engineering, on duckdb, a throwaway container or a target the user names, never on shared or production data. What clears a hit: [`precedents/data-engineering.md`](../../../../snippets/precedents/data-engineering.md). `AIRFLOW_HOME` in a scratch folder, examples off. **Never trigger, clear or unpause a real DAG.**

To another skill: an application's cron jobs (`job-lifecycle-scan`), CI pipelines (devops pack).

## Report

One line per place, opening with its full `path:line`: class, the row or run that goes wrong, who reads the result, fix, proof; `[report-with-fix]` when the code shows both ends or a proof ran, else `[report-flagged]`. Then **every** class: `checked (k hits → m findings)`, `checked (manual)`, `N/A (<why>)` or `blocked (<why>)`. A high row is refuted by someone who did not find it ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)), or marked `self-verified`.
