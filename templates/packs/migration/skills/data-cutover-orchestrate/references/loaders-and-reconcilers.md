# What the load and reconcile tools hide by default

Open this for §3 (reconcile) and §6 (load) when one of these tools is in the data path. Versions as read on 2026-10-18: check the installed one.

| Tool | What it does unless told otherwise |
|---|---|
| Google DVT 8.10 | row hash trims trailing spaces; `-cim` upper-cases, so case drift is invisible; wildcard sum, min and max skip text length and timestamps unless `--wildcard-include-string-len` and `--wildcard-include-timestamp`; timestamps are added up as whole seconds. `--comparison-fields` compares exact values |
| pt-table-checksum 3.7 | MySQL to MySQL replicas only; needs `--trim` and `--float-precision` |
| AWS DMS validation | stops after 10,000 failures; rows that keep changing never validate; a Postgres key collation other than "C" fails against Oracle |
| pgloader 3.6 | `tinyint(1)` becomes boolean; a zero date becomes NULL and NOT NULL is dropped; `datetime` becomes `timestamptz` read in the **session** zone; sequences are reset unless `reset no sequences` |
| Vitess VDiff, reladiff | reconcilers too. The archived `data-diff` is not recommended |

V1 writers the backfill must repeat: Laravel `$casts` and mutators, model-level lower-casing and trimming, naive `DATETIME` in the app's zone; Rails and Django the same in callbacks and `save()`.
