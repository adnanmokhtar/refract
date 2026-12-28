---
name: search-indexing-strategy
description: "Pattern: Search indexing strategy (write-time async via queue)"
kind: ai-pattern
---

# Pattern: Search indexing strategy (write-time async via queue)

For typing mistakes, facets, languages or ranking that the database cannot do. Until that is measured, Postgres text search with `pg_trgm` is always current, needs no sync and obeys your row rules.

```
save + outbox row (one transaction) → worker → reads the row again → engine
search → SearchClient (tenant, permission, limits, timeout) → engine | fallback
```

## Facts

- **The event says only "product 42 changed".** The worker reads the main database, not a late replica, and writes by a stable id, so repeats and wrong order end right. Gone or hidden: delete.
- **Accepted is not indexed.** Meilisearch answers with a task: wait for it, and fail on anything but `succeeded`. In Elasticsearch, `timed_out` or failed shards mean an incomplete answer.
- **Quoting a filter value escapes the backslash first, then the quote**; quotes alone leave a way out. Elasticsearch: `bool.filter` with a `term` on a `keyword` field, never user text in `query_string`.
- **A field not declared filterable cannot filter**: declare `tenant_id` first. Settings (searchable order, filters, ranking, synonyms) live in one file, applied by a migration step.
- **Arabic**: forms of alef, ta marbuta and diacritics must match, the same way for document and query.
- **Vectors.** Approximate indexes find neighbours first and filter afterwards, so a small tenant may get few or no results: a filter inside the index, iterative scans (pgvector 0.8; off by default), or a partition per tenant. Save the model's name with each vector; a new model means computing all again.
- **Fallback**: the same filters and a small concurrency cap, or it takes the database down too. It says the results are limited.
- Raw queries hold names and phone numbers: do not log them whole.
- A search across tenants is a separate admin service with a record of who used it.

## Rebuild

New index with its settings → live changes go to both → copy in key order → compare counts per tenant and run the fixed queries → switch the alias → keep the old one a while. Writing over the live index keeps deleted items for ever. Practise it before you need it.

Watch delay from save to visible, failed writes, empty results, fallback use, and counts against the database daily.
