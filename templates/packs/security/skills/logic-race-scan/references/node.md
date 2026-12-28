# logic-race-scan: Node and TypeScript

| ORM | Conditional update (check the count) | Row lock | Unique insert |
|---|---|---|---|
| Prisma | `updateMany({ where: { id, bal: { gte: n } }, data: { bal: { decrement: n } } })` → `count` | `$queryRaw … FOR UPDATE` in `$transaction` | `@@unique`, catch `P2002` |
| TypeORM | `repo.decrement({ id, bal: MoreThanOrEqual(n) }, 'bal', n)` → `affected` | `setLock('pessimistic_write')` | `.orIgnore()` |
| MikroORM | `em.nativeUpdate(E, { id, bal: { $gte: n } }, { bal: raw('bal - ?', [n]) })` | `LockMode.PESSIMISTIC_WRITE` in `em.transactional` | `@Unique()`, catch `UniqueConstraintViolationException` |
| Sequelize | `decrement` with a `where` | `lock: t.LOCK.UPDATE` | `findOrCreate` is a find then an insert |
| Mongoose | `updateOne({ _id, bal: { $gte: n } }, { $inc: { bal: -n } })` → `modifiedCount` | none: use the update | unique index, `upsert`, retry `E11000` |

- MikroORM `lockMode: 2` is a **shared** lock in 6.x: two readers both pass.
- `Number("")` is 0, `parseInt("12abc")` is 12.
- A `new Map(lines.map(l => [key(l), l]))` keeps only the last duplicate.
- `rateLimit({ max: 5 })` and `ThrottlerModule.forRoot` count in memory by default.
- A role test through `overrideGuard` proves nothing.
