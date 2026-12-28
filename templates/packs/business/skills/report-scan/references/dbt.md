# dbt

- Safe zone: `convert_timezone(...)` before `date_trunc`.
- The grain is guarded by `unique` or `dbt_utils.unique_combination_of_columns` in `models/**/*.yml`; read it, never run `dbt`.
