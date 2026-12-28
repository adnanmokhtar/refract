# Data engineering pack: stack

Two kinds of project use it.

- **A warehouse or lake:** dbt or SQLMesh, Spark or SQL jobs, Airflow, Dagster or Prefect, connectors, a dashboard tool.
- **An ordinary app with derived data:** rollups, triggers, materialized views, exports and dumps over Postgres or MySQL. `derived-data-scan`, `extract-scan` and `pii-copy-scan` read these; the warehouse classes print `N/A` with the reason.

**Without its tool, each part says so.** No history or dry run: `warehouse-scan-audit` gives no bytes. No dashboard files: `lineage-trace` is headed `PARTIAL`. No base branch or two snapshots: `contract-diff` says `N/A`. No python3 or ripgrep: `NOT-RUN`, and the files are read by hand.

Examples use dbt and Postgres words; the project's own names come from `_extracted-codebase.md` and `_extracted-idioms.md`. Contracts live in `ai/data/contracts/`; each model's grain, freshness, failure rule and owner in `ai/data/quality-contract.md`.

**What goes stale:** defaults by version, in `skills/incremental-load-scan/references/defaults.md` and `skills/orchestration-scan/references/versions.md`, each with the date it was read.

**Who owns what.** This pack owns the copy: is it equal to its source, and would anyone notice. **business** owns the number and its zone, **database** the app's tables, **distributed-systems** messages and consumers, **backend** app cron jobs, **security** who may read or export, **finops** the bill, **observability** where an alert goes. An owner that is not installed: the site is listed and tagged, never graded here.
