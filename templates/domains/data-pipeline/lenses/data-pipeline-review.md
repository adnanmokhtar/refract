# Data pipeline lens: domain `data-pipeline`

Read by `@schema-reviewer` (database pack), else by `@code-reviewer`, on top of its own review. Cite `path:line`; say which number goes wrong and when. With the data-engineering pack, take its detectors' rows (`incremental-load-scan`, `orchestration-scan`, `extract-scan`, `data-test-scan`, `pii-copy-scan`) and do not grade them twice.

## Checklist

**Run it twice**
- Is the write an update on a truly unique key, enforced by the target? Tenant in the key?
- For a replaced day: is the whole day written in the same transaction, once?
- Can two runs overlap?

**Stop it half way**
- Is the place saved after the data? From the last row read, or from the clock?
- Is there one place per scope?

**What it misses**
- Rows with the same time at a batch edge? Rows committed late?
- Deleted rows? Late events? Too-late ones: counted?
- Is a full read chosen, or only the default?

**A changed source**
- Is each row's shape checked first? A renamed or retyped column: does the run stop?
- Where do bad rows go, who reads them, can they run again?

**What readers see**
- Are count, doubles, nulls, freshness and money checked before the switch?
- Does a failed check keep the old data?

**Backfill**
- Beside the live table, or on it? Compared? Can it go back? Other tenants untouched?

**Load and people**
- Batches, or everything in memory? What does it do to the source?
- Does the tenant travel all the way? Is personal data masked before it leaves production?
- Is each run recorded?

## Severity

- **BLOCKER**: repeat run doubles rows; place saved before the data; rows lost at an edge or skipped in silence; no saved place on a long load; no shape check; backfill over live rows; late data dropped or counted twice; whole source in memory; tenants mixed.
- **HIGH**: no check before use; unmasked copy; overlap possible; deletes never seen; full read of a growing table.
