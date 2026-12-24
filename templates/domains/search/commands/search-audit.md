---
description: "Use when asked to audit, review or check search: results from another tenant, hidden or deleted items showing, missing or badly ranked results, slow or broken when the engine is down. Reads the search code, then runs a fixed list of queries against a local or staging index."
allowed-tools: [Read, Write, Grep, Glob, Bash]
---

# /search-audit [--index=<name>] [--query='<text>'] [--tenant=<A>] [--target=<url>] [--explain]

Who can see it, can they find it, and what happens when the engine fails. Runs against local or staging; production only for reading code. Keys come from the environment and are never printed.

## 1. Read first

List every search, suggestion, facet, "similar items" and count, and every place that writes to the index. Read each whole, with the client, settings, worker, delete path, rebuild job and fallback. Read freely, write down everything wrong, then ask. **!** blocks.

- **!** S1 Is the tenant filter on every path, from the session, as its own condition? Do role, owner, unpublished and deleted also count?
- **!** S2 Can user text change the filter or query (quotes, backslash, brackets, operators)?
- **!** S3 Can the browser see an admin key, or a key without tenant and expiry?
- S4 Does the document hold cost, notes or personal data nobody searches?
- **!** S5 Is it written in the request or before the commit?
- S6 Does a delete, an unpublish, a change made by import, bulk update or related record (category renamed) reach the index?
- S7 Is a refused write noticed? Can an old change overwrite a new one?
- S8 Does a rebuild remove what no longer exists, and keep changes made meanwhile?
- S9 Timeout, fallback with the same filters, and an honest message? Are partial answers shown as complete?
- S10 Are page size, depth, facets and query length limited?
- S11 Is each language analysed as itself, the same way for document and query?

## 2. Run

Test data: tenants A and B with alike items, plus one item that only B has, one hidden, one deleted. Queries in `test/search-audit/golden-queries.json`; if missing, propose ten from real use: exact name, code, typing mistake, each language, two words in the wrong order, nothing found, very long, `" OR `, one letter.

For each, as A: ids, tenants, order, engine time (`took`, `processingTimeMs`), and whether the expected item is near the top. With `--explain`, the engine's own scoring.

**Any item of B: stop, print its id and the filter used.** First show the check can fail: ask as B and see B's item.

Then: save a change and measure until visible; delete and measure; point the client at a closed port and load the page; compare counts per tenant with the database.

`--raw --no-tenant-filter` asks the engine without the client. Only on local test data, to prove the filter is what separates tenants.

## Report

```
## /search-audit: <NO-GO | GO-UNVERIFIED (n) | GO>   engine=<name, version>   target=<…>   paths read=<n>/<n>
<query>  hits=<n>  foreign=<0>  expected at <position>  <ms>  → <OK | FAULT>
Save to visible=<…>  delete to gone=<…>  counts db/index=<…>/<…>  engine down → <what the user sees>
<path:line>  <BLOCKER|HIGH|MEDIUM|LOW>  <S# | other>  <who sees or misses what>. Fix: <…>
Not run: <…> · <why>
## What to do next
```

Only what you read or saw. GO needs both halves; without an engine to ask, GO-UNVERIFIED at best. Every confirmed finding has its own line, low ones too, worst first. A ranking opinion is not a finding unless an expected item is missing or buried.
