---
name: pagination
kind: pattern
pack: backend
---

# Pattern: Pagination

> **Hard rule:** every list has a default size, a maximum, and an order that ends in a unique column.

**Not for** a list that is small by nature (statuses, countries).

**Cursor or page number.** Cursor by default: same cost on every page, and nothing is skipped when rows are added. Page numbers only for a small, quiet table where people jump to page 7.

## Rules

1. Default size (20) and maximum (100). A larger ask is cut to the maximum, never obeyed.
2. The order is written, and ends in the id: `created_at DESC, id DESC`. Without it, equal times repeat or lose rows. A framework list with no order set has none.
3. The cursor holds every sort key of the last row, is opaque to the client, and never says what the caller may see. A cursor used with other filters or order is refused.
4. The filter matches the order: `(created_at, id) < (:c, :i)`, and an index serves both.
5. No `COUNT(*)` on every page of a large table: fetch one more row and return `hasMore`. A total, when shown, uses the same filter.
6. The same meta keys and parameter names on every list, published (`api-contract.md` § Publishing the contract).

```sql
SELECT id, created_at, total FROM orders
WHERE tenant_id = :t AND (created_at, id) < (:c, :i)
ORDER BY created_at DESC, id DESC
LIMIT :size + 1;          -- one extra row answers hasMore
```

## Detectors

1 a list with no limit · 2 size read from the client with no maximum · 3 `OFFSET` on a growing table · 4 no order, or one that can tie · 5 a count per page on a large table · 6 meta keys unlike the siblings'. Proof: `http-contract-scan` §7.
