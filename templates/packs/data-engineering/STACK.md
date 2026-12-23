# Data engineering pack: stack

Two kinds of project use it.

- **A warehouse or lake:** dbt or SQLMesh models, Spark or SQL jobs, Airflow, Dagster or Prefect, connectors, a dashboard tool. Such engines mostly do not check keys and links; tests do.
- **An ordinary app with derived data:** rollups, triggers, materialized views, exports and dumps over Postgres or MySQL. `derived-data-scan`, `extract-scan` and `pii-copy-scan` read these; the warehouse classes print `N/A` with the reason.

**What each part does without its tool.** No history or dry run: `warehouse-scan-audit` reads the files and gives no bytes. No dashboard files: `lineage-trace` is headed `PARTIAL`. No base branch or no two snapshots: `contract-diff` says `N/A` for that class. `grain-probe` builds on duckdb before it touches a warehouse. No python3 or ripgrep: `NOT-RUN`, and the page is read by hand.

Examples use dbt and Postgres words. The project's own names come from `_extracted-codebase.md` and `_extracted-idioms.md`; contracts live in `ai/data/contracts/`, and grain, freshness, failure rule and owner of each model in `ai/data/quality-contract.md`.

**What goes stale:** defaults by version, in `skills/incremental-load-scan/references/defaults.md` and `skills/orchestration-scan/references/versions.md`, each with the date it was read.

**Who owns what.** This pack owns the copy: is it equal to its source, and would anyone notice. **business** owns the number and its zone, **database** the app's tables, **distributed-systems** messages and consumers, **backend** app cron jobs, **security** who may read or export, **finops** the bill, **observability** where an alert goes. The `data-pipeline` overlay corroborates. When an owner is not installed, the site is listed and tagged, never graded here.
