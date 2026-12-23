# What changes between versions

Read from the tools' own documentation on 2026-10-19.

| Tool | Where the version stands | What changes |
|---|---|---|
| Airflow | `apache-airflow` pin, `apache/airflow:<tag>`, the constraints URL | **3:** `catchup` is False by default (2: True). A cron string becomes `CronTriggerTimetable`, whose interval has no width, unless `create_cron_data_intervals` is on or `CronDataIntervalTimetable` is named. Gone: `execution_date` and the `prev_`, `next_`, `yesterday_`, `tomorrow_` names, `schedule_interval`, SubDAGs, `DummyOperator`, `days_ago`. `airflow.datasets` became assets. Tasks cannot open metadata database sessions. Imports move to `airflow.sdk`. A DAG argument that changes on each parse writes a new DAG version each time |
| Dagster 1.x | `dagster` pin | asset checks do not block unless `blocking=True`; `BackfillPolicy.single_run` gives a **range** to one run |
| Prefect | `prefect` pin | 3: caching needs kept results, which are off by default |
| dbt Cloud, dbt by cron | job JSON, a scheduler line | the schedule's own overlap; `--full-refresh` in a schedule is `incremental-load-scan` §8 |

`ruff check --select AIR` covers Airflow 3 removals (`AIR301` to `AIR303`); `--preview` adds `AIR304`, values that change on each parse.
