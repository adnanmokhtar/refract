---
description: "Audits a data pipeline, ETL, sync, backfill or warehouse load: doubled or missing rows, a run that starts over, a renamed column nobody noticed, a backfill over live data. Read-only; ends with a verdict."
allowed-tools: [Read, Write, Grep, Glob, Bash]
---

# /audit-pipeline [pipeline or path | whole repo]

Are the numbers right after a retry, a crash, a late row and a changed source? Reads code and past run records. It never starts a run, a backfill or a load.

Find every pipeline: schedules, DAGs, sync jobs, consumers of change logs, `COPY`, `MERGE`, dbt models, scripts someone runs by hand. Give each its source, target, key, saved place and trigger. None found: say so, never "safe".

Put `.claude/lenses/data-pipeline-review.md` to each. Then **play seven runs** and say what the target holds after: the same window twice; a stop after the data and before the place; a stop in the middle of a batch; two runs at once; a row that arrives late; a row deleted at the source; a source column renamed.

What refutes: a unique index that is enforced, a scheduler that forbids overlap, a check in a later step, a full rebuild chosen on purpose for a small table. In doubt it stays, as `Unconfirmed`. With the data-engineering pack, take rows from `incremental-load-scan`, `orchestration-scan`, `extract-scan`, `data-test-scan` and `pii-copy-scan` (`/audit-data-quality`) and do not grade them twice.

## Report

```
## /audit-pipeline: <NO-GO | GO-UNVERIFIED (<n>) | GO>   <pipelines read> of <pipelines found>
<path:line>  <BLOCKER|HIGH|MEDIUM|LOW>  <pipeline>  <what happens to which number, after what>
  Fix: <in the project's own helper>. Verify: <a test that runs it twice, or stops it half way>
Unconfirmed: <path:line>  <open link> · <what settles it>
| Pipeline | Source, target | Run twice | Saved place | Late, deleted | Bad rows | Checked before use | Backfill |
## What to do next
```

Doubled, lost or overwritten data first; say whether past data is already wrong and which query shows it. A line per finding, quoting the write you judged. An open one of those is **NO-GO**. A pipeline whose target you could not see makes **GO-UNVERIFIED (n)**. Neither: **GO**.
