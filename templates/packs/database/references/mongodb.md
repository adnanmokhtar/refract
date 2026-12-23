# MongoDB reference

> MongoDB 7.0 and 8.0. Docs: https://www.mongodb.com/docs/manual/

- **Shape for the query.** Embed what is read together and stays small (a document ends at 16 MB). Reference what is large, shared, or lives alone. A list that grows for ever goes in its own collection.
- **Indexes:** one per query shape, leftmost prefix: `{a: 1, b: 1}` serves `a`, and `a` with `b`, not `b`. Unique indexes are the only guard against duplicates; partial ones for "unique when present". TTL indexes expire documents within about a minute.
- **Schema:** a `$jsonSchema` validator on the collection, not only in the application. Keep a `schemaVersion` when shapes change.
- **Writes:** one document is atomic: prefer `$inc` and a filter that carries the condition. Several documents need a transaction and a replica set; keep it short and retry `TransientTransactionError`. `w: "majority"` for what must not be lost.
- **Reads:** project the fields used; no `$where`; `$lookup` with an index on the joined field, seldom on a hot path. `estimatedDocumentCount()` is fast, `countDocuments()` is exact. Secondary reads are stale unless the session is causally consistent.
- **Aggregation:** `$match` and `$sort` first, or no index is used.
- **See what runs:** `explain("executionStats")`: `totalDocsExamined` near `nReturned`; `COLLSCAN` is a missing index.
