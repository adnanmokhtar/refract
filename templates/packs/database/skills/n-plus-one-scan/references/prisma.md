# Prisma

Checked on 2026-10-02 against the versions named; read the installed one first. Server, pooler and linter facts: `engines.md`.

- **Per element:** `findUnique` calls in one tick are batched; awaited one after another, or `findMany`, they never are. `relationLoadStrategy: 'join'` is still Preview in 7.x. Counter: `$on('query')` with `log: [{ emit: 'event', level: 'query' }]`, not `$extends`, which counts operations.
- **Limit:** a key set to `undefined` is treated as absent, so a missing value **widens** the filter, on `deleteMany` too.
- **Indexes:** none for a foreign key on Postgres, nor with `relationMode = "prisma"`. Real DDL: the project's own `prisma migrate diff --from-empty --to-schema <schema.prisma> --script` (6.x: `--to-schema-datamodel`), never an unpinned `npx prisma`.
- **Constraints, types:** `relationMode = "prisma"` makes no foreign keys. `DateTime` is `timestamp(3)` unless `@db.Timestamptz`. `$use` is gone in 7. Dangerous in a deploy: `db push`, `--accept-data-loss`, `migrate reset`.
- **Transactions:** the interactive form has `maxWait` 2,000 ms and `timeout` 5,000 ms. The escape is `prisma.` inside the callback. A write conflict is `P2034`. Prisma 8 (RC): no transaction timeout, and a nested `db.transaction` does not nest.
- **Connections:** 6: URL `connection_limit` = CPUs × 2 + 1, `pool_timeout` 10 s. 7: the driver adapter's pool, so an upgrade turns the 10 s wait into none. `pg.Pool` underneath: `max` 10; `connectionTimeoutMillis` 0 = **waits for ever**; `maxLifetimeSeconds` 0 = never recycled; `statement_timeout`, `lock_timeout` and `idle_in_transaction_session_timeout` are client config. On 6, set the limits on the role. `@prisma/extension-read-replicas`: `$primary()` forces the writer.
- **Migrations:** wrapping not verified: run the file through the real runner on a scratch database, then `SELECT indexrelid::regclass FROM pg_index WHERE NOT indisvalid;`. Prisma 8 (RC) runs a whole `db migrate` in one transaction, so no `CONCURRENTLY`.
