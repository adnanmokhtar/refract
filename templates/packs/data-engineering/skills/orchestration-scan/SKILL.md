---
name: orchestration-scan
description: "Use when asked to review an Airflow, Dagster or Prefect pipeline, or why a run read the wrong day, ran twice or published after a failure. Not for the load itself (incremental-load-scan) or app cron jobs."
kind: skill
pack: data-engineering
allowed-tools: [Read, Grep, Glob, Bash]
---

# orchestration-scan

A run for a day must read that day whenever it runs, may run twice without harm, and must not publish when its input failed. The faults hide in defaults, so read the version pin first: [`references/versions.md`](references/versions.md).

## Run it

`bash <this skill's folder>/scripts/orchestration-scan.sh <root>`. Each `== §…` line opens a group of places to read, not findings. Nothing under it: searched and empty. `NOT-RUN`: not searched. It needs the `incremental-load-scan` folder beside it (shared script and dbt reader). `RUN=<folder outside the repository>` keeps the tables, `DIRS="a b"` narrows the search.

**About 40 files or fewer, or no shell:** read every file whole, put each class to it, mark it `checked (manual)`. Fill one row for **every** task: window, parse, overlap, trigger rule, retries, wait, timeout. Each value is the effective one and where it came from: the task, `default_args`, the DAG, `airflow.cfg`, or the version's default.

## Classes

One step lower when the DAG only notifies or cleans up. (`OR-n` = §n.)

**§1 The clock picks the data** (high). `datetime.now()` or `today()` selects rows, names a partition or builds a path, so a rerun of last March reads today. Safe: used only in a log line or a temp name. → the injected interval (`data_interval_start`, `data_interval_end`, `context.partition_key`). V549

**§2 Work while the file is parsed** (high). A variable, database, network or secrets call at module level or in the `with DAG` body runs every time the scheduler reads the file. A `start_date` or DAG argument taken from the clock changes the DAG on each parse. → read inside the task or by template; a fixed `start_date`. V549

**§3 Two runs write the same place** (medium). `max_active_runs` above 1 or unset while runs share a table or partition. `catchup` not written down: Airflow 2 fills all history, Airflow 3 leaves gaps. → make the write safe to repeat, scope it to the interval, state `catchup`. V550

**§4 Publishes after a failure** (high). `all_done`, `always` or `one_success` on a task that sends, swaps, exports or says "ready". Safe: cleanup and alert tasks. → `all_success` on the publish. V551

**§5 A retry repeats the effect** (high). Retries around an insert with no conflict rule, an append, a POST with no key, a message. Read the write itself (`incremental-load-scan` §2) and cite it both ways. In Prefect 3 a cached task runs again when results are not kept. → make the write safe, then retry. V540

**§6 Waits for ever, or does not wait** (medium). A sensor with no `timeout`, or in `poke` mode holding a slot. A DAG that starts "one hour later" and hopes the other is done. → `timeout` with `reschedule` or a deferrable sensor; a sensor or an asset trigger. V551

**§7 Removed in Airflow 3** (high on 3, low on 2). `execution_date`, `schedule_interval`, SubDAGs, `DummyOperator`, `days_ago`, `airflow.datasets`, metadata database sessions in tasks. `ruff check --select AIR --no-cache` finds them when it is installed. V549

**§8 An empty window on Airflow 3** (high). A cron string now makes start and end the same moment. A query between the two reads nothing, and the run is green. Safe: `CronDataIntervalTimetable`, or `create_cron_data_intervals` turned on. → name the timetable. V549

**§9 Dagster** (high). `BackfillPolicy.single_run()` hands over a range while the asset reads one `partition_key`: one partition is written, the rest are marked done. A check on a critical asset without `blocking=True` lets bad data flow on. V550, V553

## Prove it

Run a task for one past interval on two different days: the output is the same (V549). Run two overlapping runs on one partition: nothing doubled (V550). Fail the upstream: the publish is skipped (V551). Fail after the write, retry, count the effects: one (V540). Use `AIRFLOW_HOME` in a scratch folder with examples off. Never trigger, clear or unpause a real DAG. Recipes: [`proof-oracles.md`](../../../../snippets/proof-oracles.md) § Data engineering. Only on a scratch target (duckdb, a throwaway container) or one the user names, never on shared or production data. What clears a hit: [`precedents/data-engineering.md`](../../../../snippets/precedents/data-engineering.md).

To another skill: cron jobs in an application (`job-lifecycle-scan`), CI pipelines (devops pack). No version pin: §7, §8 and every default are `[report-flagged]`.

## Report

One line per place, opening with its full `path:line`: class, the row or run that goes wrong, who reads the result, the fix, the proof. `[report-with-fix]` when the code shows both ends or a proof ran, `[report-flagged]` when not. Then one coverage line for **every** class: `checked (k hits → m findings)`, `checked (manual)`, `N/A (<why>)` or `blocked (<why>)`. A high row is refuted by someone who did not find it ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)), or marked `self-verified`.
