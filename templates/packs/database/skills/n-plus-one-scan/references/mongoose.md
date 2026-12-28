# Mongoose, MongoDB

Checked on 2026-10-02 against the versions named; read the installed one first. Server, pooler and linter facts: `engines.md`.

- **Per element:** `populate` on the list query is one more query; per document it is N+1. Counter: `mongoose.set('debug', fn)`.
- **Search:** an unanchored or `i`-flag `$regex` cannot use an index range.
- **Indexes:** no foreign keys, so the missing-foreign-key-index class is `N/A`. What exists: `db.c.getIndexes()`.
- **Transactions:** `session.withTransaction` lives 60 s by default and may run its callback again; every call needs `{ session }`. Retry on the `TransientTransactionError` label. Lock: one atomic update with a predicate.
