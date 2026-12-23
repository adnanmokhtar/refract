---
name: data-fetching
description: "Pattern: client-side server state. Use when a component reads or writes an API: cache key, freshness, one request for many readers, cancel, invalidate after a write, optimistic change with rollback, paging, the four view states."
kind: ai-pattern
pack: frontend
---

# Pattern: Data Fetching (client-side server-state)

> **Hard rule:** data from the server is a copy that gets old. It lives behind one layer with a **key**, a **freshness time**, **one request for many readers**, **cancel**, and **invalidation after each write**. A raw request inside a component, with none of these, is forbidden.

Use the project's own layer; never add a second. Build-time data needs none. State only this tab owns (open, selected, draft) is not server data.

## The contract

- **Key:** every input of the request is in it: id, filter, page, language, tenant, user. Same inputs, same key.
- **Freshness:** a time chosen from how old the product may show the value.
- **One request:** two readers of one key send one request.
- **Cancel:** when the inputs change or the view closes. Without it, a slow old answer paints over the new one.
- **After a write:** mark every key the write changes: lists, details, counts, totals. Or write the server's answer into them.
- **Pages:** each page is an entry under one root key; invalidate the root.

```tsx
const orders = useQuery({
  queryKey: ['orders', { tenantId, status, page }],
  queryFn: ({ signal }) => api.orders({ status, page }, { signal }),
  staleTime: 30_000,
});

const close = useMutation({
  mutationFn: api.closeOrder,
  onMutate: async (id) => {
    await qc.cancelQueries({ queryKey: ['orders'] });
    const before = qc.getQueriesData({ queryKey: ['orders'] });
    qc.setQueriesData({ queryKey: ['orders'] }, markClosed(id));
    return { before };
  },
  onError: (_e, _id, ctx) => ctx?.before.forEach(([key, data]) => qc.setQueryData(key, data)),
  onSettled: () => qc.invalidateQueries({ queryKey: ['orders'] }),
});
```

Optimistic only when quick, safe and easy to undo. Money, deletes and one-way steps wait for the server.

## Four view states

Waiting (no data yet: a skeleton the size of the content), failed (says so, with retry), empty (loaded, no rows), refreshing (keep the old data on screen, small sign). Empty is not waiting, and failed is not empty.

## Speed

Requests that do not need each other start together. A request that needs another's answer waits for it, and only then. A list never sends one request per row. Ask for the fields the view shows; if the API cannot, that is a gap in the API.

## Adapt to the codebase

| Layer | Freshness | After a write | One request |
|---|---|---|---|
| TanStack Query | `staleTime` | `invalidateQueries` | by key |
| SWR | `dedupingInterval`, `revalidateIfStale` | `mutate(key)` | by key |
| RTK Query | `keepUnusedDataFor` | `providesTags`, `invalidatesTags` | by endpoint and args |
| Apollo, urql | `fetchPolicy` | cache update, `refetchQueries` | by `__typename:id` |
| Pinia Colada | `staleTime` | `invalidateQueries` | by key |
| Angular `httpResource` | when a signal changes | `reload()` | in a shared service |
| By hand | `fetchedAt` and a limit | delete the keys | share the promise |

Paging names (`nextCursor`, `total`, the query params) come from the API's published shape or one real answer. A wrong name is `undefined`, not an error.

## Detectors (cite-or-halt)

`client-data-scan` finds and proves these; the numbers here are only names.

1. Request in an effect with no layer. 2. Write with no invalidation. 3. No cancel. 4. Requests in a chain that need not be. 5. A view state missing (`ui-state-scan` when installed). 6. A store used as a cache: list, loading flag and reload by hand. 7. Whole record fetched to show three fields.

## Closure verbs

`report-with-fix` · `report-flagged` (freshness is a product choice) · `dismiss` (one-time send, build-time data, local state; say which).
