---
name: conditional-requests
description: 'Pattern: Conditional Requests & Optimistic Concurrency (ETag / If-Match / 304 / 412 / 428)'
kind: ai-pattern
pack: backend
---

# Pattern: Conditional requests

> **Hard rule:** a record two people can edit sends an `ETag` and its writes require `If-Match`: a match writes, a stale one is `412`, none is `428`. "Last write wins" needs the product owner's word.

**Not for** create-only records, or one writer; then write down who the writer is and what would change that.

```
GET /orders/42                         → 200, ETag: "v7"
GET /orders/42   If-None-Match: "v7"   → 304, no body
PATCH /orders/42 If-Match: "v7"        → 200, ETag: "v8"
PATCH /orders/42 If-Match: "v7"        → 412   (someone else wrote; read again, apply again)
PATCH /orders/42                       → 428
```

- The tag comes from a version column, not a hash of the body, when there is one. A weak tag (`W/"…"`) serves reads only.
- The check and the write are one statement: `UPDATE … SET version = version + 1 WHERE id = ? AND version = ?`; no row changed means 412. Reading first and writing after leaves the race open.
- Send the new tag with a successful write.

**Turning 428 on is a breaking change** for clients that exist: send tags and honour `If-Match`; count, per client, who sends it; require it when all do, or in a new version. A new route requires it from the start.

## Detectors

1 a write on a record with a version column and no `If-Match` · 2 a cacheable read with no `ETag` · 3 the check outside the write · 4 a stale tag answered 200 · 5 428 switched on in place. Test with two writers: both read v7, one writes, the other must get 412.
