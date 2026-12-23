# Mongoose, MongoDB: the facts that change a database verdict

Versions are the ones each fact was checked on; read the installed version first.

## Per-element queries
- Per-element shape (the finding): `findById`, per-document `populate` per element
- Fix primitive: `populate` on the list query; `$in`
- Lazy-load-raise / bulk runtime oracle: `mongoose.set('debug', fn)`
- Query counter for the proof test: debug-function counter

## Query shape
- Read with no cap (§1): `find({})` with no `.limit()`
- Cap + keyset primitive (§1, §2, §8): `.limit()`, `_id` range
- Projection (§3): `.select()`, `.lean()`
- Index-servable search (§4): an unanchored or `i`-flag `$regex` cannot use an index range efficiently
- Existence (§6): `exists()`

## Indexes
- Indexes declared in: `createIndex`, schema `index: true`
- FK index created for you?: No FKs. §1 is `N/A`
- Dump the DDL the ORM really emits: `db.c.getIndexes()`

## Transactions
- Open · the handle every statement must use (§2): `session.withTransaction(fn)`; 60 s lifetime by default
- After-commit hook (§1 fix): after the callback
- Isolation · retry signal (§4): retry on the `TransientTransactionError` label
- Row lock · skip locked (§3, §5): the atomic update with a predicate
