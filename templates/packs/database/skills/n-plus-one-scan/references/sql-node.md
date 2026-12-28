# Drizzle, Knex, pg, mysql2

Checked on 2026-10-02 against the versions named; read the installed one first. Server, pooler and linter facts: `engines.md`.

- **Per element:** a Drizzle relational `with` is one statement, so not N+1, but its children have no cap. Counter: Drizzle `logger: { logQuery: () => n++ }`, `knex.on('query')`, or wrap `pool.query`.
- **Indexes:** none for a foreign key on Postgres.
- **Constraints, types:** soft delete is by hand in every query. Dangerous: `drizzle-kit push`.
- **Transactions:** the escape is `db.`, `knex(` or `pool.query` inside the callback; `BEGIN` through `pool.query` lands on any connection, it needs one checked-out client. A nested Drizzle `tx.transaction()` is a savepoint.
- **Connections:** `pg.Pool` underneath: `max` 10; `connectionTimeoutMillis` 0 = **waits for ever**; `maxLifetimeSeconds` 0 = never recycled; `statement_timeout`, `lock_timeout` and `idle_in_transaction_session_timeout` are client config. Knex 3: `pool.max` 10 and `min` 2 (its docs advise `min: 0`), `acquireConnectionTimeout` 60 s.
- **Migrations:** Knex wraps each; concurrent index: `exports.config = { transaction: false }`. Drizzle: wrapping not verified: run the file through the real runner on a scratch database, then look for `pg_index` rows with `NOT indisvalid`. `migration-safety` lifts the SQL out of the TypeScript; SQL built at run time comes back `syntax-error` and must be read by hand.
