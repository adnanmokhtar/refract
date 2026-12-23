---
description: "Use when asked to audit, review or check a data pipeline, ETL, sync, backfill or warehouse load: doubled or missing rows, a run that starts over, a renamed column nobody noticed, a backfill over live data. Read-only; ends with a verdict."
allowed-tools: [Read, Write, Grep, Glob, Bash]
---

# /audit-pipeline [pipeline or path | whole repo]

Are the numbers right after a retry, a crash, a late row and a changed source? Reads code and past run records. It never starts a run, a backfill or a load.

## How to run

1. **Find every pipeline**: schedules, DAGs, sync jobs, consumers of change logs, `COPY`, `MERGE`, dbt models, scripts someone runs by hand. Give each its source, target, key, saved place and trigger. `rg -in "watermark|cursor|checkpoint|last_sync|since|backfill|etl|incremental|on conflict|merge into|copy "`. None found: say so, never "safe".
2. **Read those files whole, freely, first**, with the target's keys and indexes. Note everything wrong, of any kind, with `path:line`.
3. Then put every question of `.claude/lenses/data-pipeline-review.md` to each pipeline in turn.
4. **Play six runs** for each and say what the target holds after: the same window twice; a stop after the data and before the place; a stop in the middle of a batch; two runs at once; a row that arrives late or is deleted at the source; a source column renamed.
5. **Refute**: a unique index that is enforced, a scheduler that forbids overlap, a check in a later step, a full rebuild chosen on purpose for a small table. Drop a note only when you can quote it. In doubt it stays, as `Unconfirmed`. With the data-engineering pack, take rows from `incremental-load-scan`, `orchestration-scan`, `extract-scan`, `data-test-scan` and `pii-copy-scan` (`/audit-data-quality`) and do not grade them twice.
6. Print everything that stands, then ask once more: what else is wrong that no question named?

## Report

```
## /audit-pipeline: <NO-GO | GO-UNVERIFIED (<n>) | GO>   <pipelines read> of <pipelines found>

<path:line>  <BLOCKER|HIGH|MEDIUM|LOW>  <pipeline>  <what happens to which number, after what>
  Fix: <in the project's own helper>. Verify: <a test that runs it twice, or stops it half way>
Unconfirmed: <path:line>  <open link> · <what settles it>

| Pipeline | Source, target | Run twice | Saved place | Late, deleted | Bad rows | Checked before use | Backfill |

## What to do next
```

- Doubled, lost or overwritten data first, and say whether past data is already wrong and which query shows it.
- Every finding has its own line. Quote the write statement you judged.
- An open one of those is **NO-GO**. A pipeline whose target you could not see makes **GO-UNVERIFIED (n)**.
