# MongoDB reference

MongoDB 7.0 and 8.0.

- A document ends at 16 MB: a list that grows for ever goes in its own collection.
- Only a unique index stops duplicates; for "unique when present" make it partial, because a missing field counts as null. TTL indexes delete within about a minute, not on time.
- A `$jsonSchema` validator sits on the collection; `validationLevel: "moderate"` leaves old invalid documents alone.
- One document is atomic. Several need a transaction and a replica set; retry on `TransientTransactionError`.
- `estimatedDocumentCount()` reads metadata, `countDocuments()` scans.
- Secondary reads are stale unless the session is causally consistent, with majority read and write concern.
- In an aggregation only the first `$match` and `$sort` use an index.
- `explain("executionStats")`: `COLLSCAN`, or `totalDocsExamined` far above `nReturned`, is a missing index.
