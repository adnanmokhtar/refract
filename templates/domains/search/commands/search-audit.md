---
description: "Audits search for another tenant's results, hidden or deleted items, missing or badly ranked hits, and what happens when the engine is slow or down. Reads the code, then runs fixed queries on a local or staging index. Ends with a verdict."
allowed-tools: [Read, Write, Grep, Glob, Bash]
---

# /search-audit [--index=<name>] [--query='<text>'] [--tenant=<A>] [--target=<url>] [--explain]

Who can see it, can they find it, and what happens when the engine fails. Runs against local or staging; production only for reading code. Keys come from the environment and are never printed.

## Read

List every search, suggestion, facet, similar-items and count, and every write to the index, with client, settings, worker, delete path, rebuild and fallback. Put `.claude/lenses/search-review.md` to each, plus: can the browser see an admin key, or one with no tenant or expiry? Does a rebuild drop what no longer exists and keep changes made meanwhile? Are page size (`THR-PAGINATION`), depth, facets and query length limited?

## Run

Data: tenants A and B with alike items, one item only B has, one hidden, one deleted. Queries in `test/search-audit/golden-queries.json`; missing → propose ten: exact name, code, typing mistake, each language, two words in the wrong order, nothing found, very long, `" OR `, one letter.

First show the check can fail: ask as B and see B's item. Then each query as A: ids, tenants, order, engine time, and whether the expected item is near the top (`--explain`: the engine's own scoring). **Any item of B: stop, print its id and the filter used.**

Then measure save to visible and delete to gone; point the client at a closed port and load the page; compare counts per tenant with the database. `--raw --no-tenant-filter` asks the engine without the client: only on local test data, to prove the filter is what separates tenants.

## Report

```
## /search-audit: <NO-GO | GO-UNVERIFIED (n) | GO>   engine=<name, version>   target=<…>   paths read=<n>/<n>
<query>  hits=<n>  foreign=<0>  expected at <position>  <ms>  → <OK | FAULT>
Save to visible=<…>  delete to gone=<…>  counts db/index=<…>/<…>  engine down → <what the user sees>
<path:line>  <BLOCKER|HIGH|MEDIUM|LOW>  <who sees or misses what>. Fix: <…>
Not run: <…> · <why>
## What to do next
```

GO needs both halves; with no engine to ask, GO-UNVERIFIED at best. Each finding has its own line, low ones too, worst first. A ranking opinion is a finding only when an expected item is missing or buried.
