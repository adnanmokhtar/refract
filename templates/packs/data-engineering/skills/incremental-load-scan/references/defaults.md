# Defaults and fixes by tool

Read from the tools' own documentation on 2026-10-19. Read the project's pinned version before you use a line.

| Setting | When unset | § |
|---|---|---|
| dbt `materialized` | `view` | |
| dbt `incremental_strategy` | the adapter decides; read its docs, never guess | 2 |
| dbt `unique_key` | none: every row returned is inserted | 2 |
| dbt `on_schema_change` | `ignore`: new columns are not added, removed ones fail the run | 6 |
| dbt snapshot `hard_deletes` (1.9 and later) | `ignore`; up to 1.8 the flag is `invalidate_hard_deletes` | 4 |
| dbt microbatch (1.9 and later) | `event_time`, `begin`, `batch_size` required; `lookback` 1; all times UTC; Postgres merges and needs `unique_key`; BigQuery and Spark replace partitions and need `partition_by` | 9 |
| Constraints | all enforced on Postgres only. Snowflake, BigQuery, Redshift: `not_null` only. Databricks: `not_null` and `check`. The rest is a label | 2 |
| Spark `partitionOverwriteMode` | `STATIC`: an overwrite deletes every matching partition. Hive serde tables are always dynamic | 7 |
| Spark `mergeSchema` | `false` | 6 |
| Debezium on Postgres | a delete is an event and a tombstone; no primary key with the default replica identity: no updates or deletes sent; an unchanged TOAST column arrives as `unavailable.value.placeholder`; 3.2 replaced `drop.tombstones` and `delete.handling.mode` | 10 |

| Tool | How it is found | The fix in its own words |
|---|---|---|
| dbt | `dbt_project.yml` | `unique_key` with merge or delete+insert; `qualify row_number() over (… order by ts, id)`; `on_schema_change`; `hard_deletes` |
| SQLMesh | `MODEL (` | `INCREMENTAL_BY_TIME_RANGE` with `time_column` and `lookback`; `INCREMENTAL_BY_UNIQUE_KEY` with `unique_key` |
| Spark, Databricks | `SparkSession`, `.write.mode(`, notebooks | `partitionOverwriteMode=dynamic`, `replaceWhere`, `MERGE` with a delete branch |
| SQL or Python jobs | `INSERT … SELECT`, `COPY`, `to_sql(` | `ON CONFLICT DO UPDATE`, `MERGE`; the watermark saved in the same transaction |
| Writers inside an app | a schedule marker and a write in one file | the same as SQL jobs |
| Change capture | connector JSON, `_fivetran_deleted`, `_ab_cdc_deleted_at` | an upsert sink; staging filters the delete flag |

`model-graph.py` writes `models.tsv`, `edges.tsv`, `tests.tsv`, `sources.tsv`, `snapshots.tsv`, `incremental.tsv`, `candidates.tsv` and `graph.json` under `--out` (outside the project). Exit 0 built, 2 blocked, 4 no dbt project. `data-test-scan`, `lineage-trace`, `contract-diff`, `warehouse-scan-audit` and `grain-probe` read the same tables.
