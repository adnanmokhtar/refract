# Sequelize

Checked on 2026-10-02 against the versions named; read the installed one first. Server, pooler and linter facts: `engines.md`.

- **Per element:** `include` with `separate: true` turns a to-many join into a second query. Counter: `logging: () => n++`.
- **Indexes:** none for a foreign key on Postgres. Real DDL: migrate a scratch database, then `pg_dump --schema-only`.
- **Constraints, types:** `constraints: false` drops the foreign key (7: `foreignKeyConstraints: false`). `DATE` is `timestamptz`. Soft delete is passed by `paranoid: false` and raw SQL. Dangerous: `sync({ alter | force })`.
- **Transactions:** every call needs `{ transaction: t }` unless `Sequelize.useCLS(ns)`. After commit: `t.afterCommit`. `findOrCreate` opens savepoints.
- **Connections:** `pool.max` 5, `pool.acquire` 30 s, `pool.idle` 10 s. Limits in `dialectOptions`.
- **Migrations:** wrapping not verified. `addIndex(t, cols, { concurrently: true })`: read any `sequelize.transaction(` around it. `migration-safety` lifts the SQL out of the TypeScript; SQL built at run time comes back `syntax-error` and must be read by hand.
