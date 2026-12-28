# Data pipeline lens: domain `data-pipeline`

Read by `@schema-reviewer` (database pack), else by `@code-reviewer`, on top of its own review. Say which number goes wrong and when. With the data-engineering pack, take its detectors' rows (`incremental-load-scan`, `orchestration-scan`, `extract-scan`, `data-test-scan`, `pii-copy-scan`) and do not grade them twice. **!** blocks the merge.

- **!** Run twice: is the write an update on a unique key the target **enforces**, tenant included?
- **!** For a replaced day: is the whole day written in one transaction, once?
- **!** Stopped half way: is the place saved after the data, from the last row read, one per scope?
- **!** Rows with the same time at a batch edge? Rows committed late?
- **!** A renamed or retyped source column: does the run stop? Where do bad rows go, who reads them?
- **!** Backfill: beside the live table or on it, compared, reversible, other tenants untouched?
- **!** Everything in memory? Tenants mixed on the way?
- Can two runs overlap (schedule, retry, a person)?
- Deleted rows? Late events, and too-late ones counted?
- Are count, doubles, nulls, freshness and money checked before the switch? Does a failed check keep the old data?
- Is a full read chosen, or only the default? What does it do to the source?
- Is personal data masked before it leaves production?
