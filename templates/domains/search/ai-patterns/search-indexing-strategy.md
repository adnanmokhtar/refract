---
name: search-indexing-strategy
description: "Pattern: Search indexing strategy (write-time async via queue)"
kind: ai-pattern
---

# Pattern: Search indexing strategy (write-time async via queue)

**Use it** when typing mistakes, facets, languages or ranking matter, and a separate engine holds the copy.

**Not** while the database can do it: Postgres text search plus `pg_trgm` is always current, needs no sync and obeys your row rules. Not for logs or analytics.

| Engine | Choose when |
|---|---|
| Postgres text search | modest size, simple ranking |
| Meilisearch, Typesense | typing mistakes, facets, little to run |
| Elasticsearch, OpenSearch | very large, heavy aggregation, someone to run it |
| Vectors (pgvector or the engine's own) | meaning, not words; best joined with word search |

## Shape

```
save + outbox row (one transaction) → worker → reads the row again → engine
search → SearchClient (tenant, permission, limits, timeout) → engine | fallback
```

## Example: Meilisearch

```ts
// Write side. The event says only "product 42 changed".
async function indexProduct({ id, tenantId }: Changed) {
  const p = await products.find(id, tenantId);              // main database, not a late replica
  const task = p?.isPublished
    ? await index.addDocuments([toDoc(p)])                  // same id: replaces
    : await index.deleteDocument(id);
  const done = await waitFor(task);                         // accepted is not indexed
  if (done.status !== 'succeeded') throw new IndexingFailed(done.error); // retry, then dead letter
}

const toDoc = (p: Product) => ({                            // chosen fields only
  id: p.id, tenant_id: p.tenantId, name_en: p.name.en, name_ar: normaliseArabic(p.name.ar),
  sku: p.sku, category: p.categorySlug, price_minor: p.priceMinor, updated_at: p.updatedAt.getTime(),
});

// Read side: the only caller of the engine.
async function searchProducts(q: ProductQuery, me: Session): Promise<Result> {
  const filter = [
    `tenant_id = ${quote(me.tenantId)}`,                    // items of the list are joined with AND
    ...Object.entries(q.facets ?? {})
      .filter(([k]) => FACETS.has(k))
      .map(([k, v]) => `${k} = ${quote(v)}`),
  ];
  try {
    const r = await breaker.run(() => withTimeout(SEARCH_TIMEOUT, (signal) =>
      index.search(q.text.slice(0, MAX_QUERY), {
        filter, limit: Math.min(q.limit ?? 20, MAX_PAGE), offset: Math.min(q.offset ?? 0, MAX_OFFSET),
        attributesToRetrieve: PUBLIC_FIELDS,
      }, { signal })));
    return { items: r.hits, degraded: false };
  } catch (e) {
    metrics.inc('search_fallback');
    return { items: await simpleDbSearch(q, me), degraded: true }; // same limits, small concurrency cap
  }
}

const quote = (v: string) => `"${v.replace(/\\/g, '\\\\').replace(/"/g, '\\"')}"`;
```

Escape the backslash too: escaping only quotes leaves a way out. In Elasticsearch use `bool.filter` with a `term` on a `keyword` field, and treat `timed_out` or failed shards as incomplete, not as an answer.

## Rebuild

1. Create `products_v2` with its settings.
2. Send live changes to both.
3. Copy from the database in key order.
4. Compare counts per tenant and run the fixed queries.
5. Switch the alias (or swap indexes). Keep the old one a while.

Practise it before you need it.

## Settings in one file

Searchable fields in order, filterable fields (`tenant_id` first: a field not declared cannot filter), sorting, ranking rules, synonyms, stop words. Applied by a migration step, never from a request.

## Vectors

Approximate indexes look for neighbours first and filter afterwards, so a small tenant may get few or no results. Use the filter inside the index, iterative scans (pgvector 0.8; off by default before 1.0), or a partition per tenant. Save the model's name with each vector: after changing models, compute all again.

## Prove it

- Two tenants, same words: no result, suggestion or count crosses.
- A facet value of `x" OR tenant_id = "B`: no result from B.
- Engine stopped: the page answers in time and says so.
- Delete and unpublish: gone within the promised delay.
- Same change twice, and two in the wrong order: the last state wins.
