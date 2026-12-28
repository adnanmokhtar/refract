---
paths:
  - "**/*.sql"
  - "**/*.ipynb"
  - "**/dbt_project.yml"
  - "**/{models,snapshots,seeds,macros,analyses,dags,warehouse,analytics,etl,pipelines,spark,flows,assets}/**"
  - "**/{reports,reporting,exports,rollups}/**"
  - "**/*{rollup,Rollup,export,Export,snapshot,Snapshot}*"
paths-origin: pack-default-26497dea
name: data-engineering-principles
description: Data Engineering Principles
kind: example
pack: data-engineering
severity: must
applies-to: data-engineering-track, every-code-writing-task-in-data-engineering
---
<!-- generated-from: templates/packs/data-engineering/rules/data-engineering-principles.md
     Do not hand-edit: edit the source, then validate-pack-consistency.sh --recopy-apply. -->

# Data engineering principles

> **Hard rule.** Every table says what one row is and a count proves it. Every table people read ships its tests in the same commit. Every number has one definition. History is rebuilt beside the live table, never over it.

## Must

- **Run twice, same result.** A load merges on its grain or replaces its own partition, reads by the source's time with a lookback, and carries deletes.
- **The run's own window**, never the clock.
- **Tests that can fail**, at `error`, run by CI; minimum rows and freshness among them.
- **Agreement:** money and counts are compared with the source; a mismatch fails or rebuilds.
- Ratios keep both parts; money is exact with its currency; ranges are `>= start and < end`; days are cut in the reader's zone.
- **Exports** read one moment and are published whole.
- **Copies of personal data** are named in the erasure job.
- **Readers move first**, then a column goes.

## Must not

- Join without knowing the right side is unique.
- Retry a write that is not safe to repeat, or publish after a failed input.
- Quiet a bad table with `distinct`, a `warn`, a `where:` or a fix in the dashboard.
- Run a backfill, or an unbounded query, on production without a person's word.
- Print values from a table whose personal data is not classified, or copy production to a lower environment unmasked.
