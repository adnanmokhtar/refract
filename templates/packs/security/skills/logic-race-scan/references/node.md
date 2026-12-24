# logic-race-scan: Node and TypeScript

| ORM | Conditional update (check the count) | Row lock | Unique insert |
|---|---|---|---|
| Prisma | `updateMany({ where: { id, bal: { gte: n } }, data: { bal: { decrement: n } } })` → `count` | `$transaction` with `$queryRaw … FOR UPDATE` | `@@unique`, catch `P2002` |
| TypeORM | `repo.decrement({ id, bal: MoreThanOrEqual(n) }, 'bal', n)` → `affected` | `setLock('pessimistic_write')` | `.orIgnore()` |
| MikroORM | `em.nativeUpdate(E, { id, bal: { $gte: n } }, { bal: raw('bal - ?', [n]) })` | `lockMode: LockMode.PESSIMISTIC_WRITE` in `em.transactional`; `{ version: true }` | `@Unique()`, catch `UniqueConstraintViolationException` |
| Knex | `.where('bal','>=',n).decrement('bal', n)` | `.forUpdate()` | `.onConflict(k).ignore()` |
| Sequelize | `decrement` with a `where` | `lock: t.LOCK.UPDATE` | `findOrCreate` is a find then an insert |
| Mongoose | `updateOne({ _id, bal: { $gte: n } }, { $inc: { bal: -n } })` → `modifiedCount` | none: use the update | unique index, `upsert`, retry `E11000` |

- MikroORM `lockMode: 2` is a **shared** lock in 6.x: two readers both pass.
- Every `await` between check and act is a gap. A mutex covers one process.
- `Number("")` is 0, `parseInt("12abc")` is 12. Bounds: `@IsInt() @Min(1) @Max(100)`, `@ArrayUnique((l) => l.key)`.
- A `new Map(lines.map(l => [key(l), l]))` keeps only the last duplicate.
- `rateLimit({ max: 5 })` and `ThrottlerModule.forRoot` count in memory by default.
- Role tests: supertest with a real token per role in `it.each`; `overrideGuard` proves nothing.
