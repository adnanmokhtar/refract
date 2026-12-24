# dbt / warehouse

- **Aggregates:** `models/**/*.sql`
- **Zone-aware bucket (safe):** `convert_timezone(...)` before `date_trunc`
- **Fan-out guard (safe):** `unique` / `dbt_utils.unique_combination_of_columns` tests on the grain in `models/**/*.yml` (read statically; this skill never runs `dbt`)
