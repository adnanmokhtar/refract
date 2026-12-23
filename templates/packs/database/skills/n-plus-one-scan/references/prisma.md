# Prisma: the facts that change a database verdict

Versions are the ones each fact was checked on; read the installed version first.

## Per-element queries
- Per-element shape (the finding): `findUnique` / `findFirst` / `findMany` awaited per element in sequence; `findMany` per element (never batched)
- Fix primitive: nested `include` / `select`; `findMany({ where: { fk: { in: ids } } })`. `relationLoadStrategy: 'join'` is still Preview in 7.x
- Lazy-load-raise / bulk runtime oracle: `log: [{ emit: 'event', level: 'query' }]`
- Query counter for the proof test: `$on('query')` counter (not `$extends`, which counts operations, not SQL)

## Query shape
- Read with no cap (§1): `findMany()` with no `take`. A key set to `undefined` is treated as absent (Prisma docs, *null and undefined*), so a missing value widens the filter
- Cap + keyset primitive (§1, §2, §8): `take` + `cursor: { id }, skip: 1`
- Projection (§3): `select`
- Index-servable search (§4): `contains` is an infix match and `mode: 'insensitive'` a case-insensitive one: read the emitted SQL, then index that expression
- Existence (§6): `findFirst({ where, select: { id: true } })`

## Indexes
- Indexes declared in: `@@index`, `@@unique`, `@id`, `@unique`
- FK index created for you?: Postgres: no. With `relationMode = "prisma"`, "no indexes are created" (Prisma docs, read 2026-10-02)
- Dump the DDL the ORM really emits: `prisma migrate diff --from-empty --to-schema <schema.prisma> --script` with the project's pinned `prisma` binary, not an unpinned `npx prisma` (6.x: `--to-schema-datamodel`)

## Constraints and types
- DB FK switched off by: `relationMode = "prisma"`: "Prisma ORM will not use foreign keys" (docs, read 2026-10-02)
- Default type of a timestamp (Postgres): `DateTime` → `timestamp(3)` unless `@db.Timestamptz` (docs, read 2026-10-02)
- Soft-delete scope · its escapes: none built in (extensions; `$use` is gone in v7) · `$queryRaw`
- Auto-sync switch (§8): `prisma db push`, `--accept-data-loss`, `migrate reset`

## Transactions
- Open · the handle every statement must use (§2): interactive `$transaction(async (tx) => …, { maxWait, timeout, isolationLevel })`: defaults 2,000 / 5,000 ms. Escape: `prisma.` inside the callback. Batch `$transaction([…])`
- After-commit hook (§1 fix): code after the awaited `$transaction`
- Isolation · retry signal (§4): `isolationLevel: 'Serializable'`; write conflicts `P2034` (research catalog; confirm per version)
- Row lock · skip locked (§3, §5): tagged `$queryRaw` with `FOR UPDATE SKIP LOCKED`
- Savepoint source (§10): confirm in the query log. Prisma 8 (RC): no transaction timeout, and a nested `db.transaction` does not nest

## Connections
**node-postgres (`pg.Pool`; Prisma 7 / TypeORM / MikroORM ride on it)**
- Pool max knob · default when unset: `max` · 10
- Acquire timeout · default: `connectionTimeoutMillis` · **0 = waits forever**
- Statement / lock timeout knob: client config `statement_timeout`, `lock_timeout`, `idle_in_transaction_session_timeout` (startup parameters)
- Lifetime, validation: `idleTimeoutMillis`; no max lifetime: recycle at the proxy
**Prisma 6 / 7**
- Pool max knob · default when unset: v6: URL `connection_limit` · CPUs × 2 + 1. v7: the driver adapter's pool (`pg`: 10)
- Acquire timeout · default: v6 `pool_timeout` · 10 s. v7 `pg` · 0 (upgrade finding)
- Statement / lock timeout knob: role level (`ALTER ROLE … SET`); v7 via the `pg` pool config
- Replica routing: `@prisma/extension-read-replicas` (`$primary()` forces the writer)

## Migration runner
- Wraps by default: not verified
- Opt-out for a non-transactional statement: run the file through the real runner on a scratch DB, then `SELECT indexrelid::regclass FROM pg_index WHERE NOT indisvalid;`. Prisma 8 (RC) runs a whole `db migrate` in one transaction: no `CONCURRENTLY`
- Read from (2026-10-02): research 2026-10-02

## Migration linter
- Files: `*.sql`
- Linter + command: `squawk --pg-version=<major> <files>` (installed only: `node_modules/.bin`, then PATH; to enable: `npm i -D squawk-cli@2.66.0`)
- Blind to: size, wrapping it is not told about, goose `Down` sections, N-1

## Drift tool
- Generate: `npx --no prisma migrate dev --name <slug>`
