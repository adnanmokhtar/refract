# TypeScript: MikroORM / Prisma / TypeORM / Drizzle / Sequelize / Knex, raw SQL in template strings

- **Immutability / balance controls (safe):** a deferred constraint trigger, a `BEFORE UPDATE OR DELETE` trigger, a role grant in a migration; an aggregate that asserts balance before persist
- **Mutation shapes (§2 candidates):** MikroORM `nativeUpdate`/`nativeDelete`/`em.remove`; Prisma `ledgerEntry.update/delete(Many)`; TypeORM `repo.update/remove`; Drizzle `db.update(entries)`; `@UpdateDateColumn`, `paranoid: true`
- **Idempotent posting (§3):** a unique index in a migration; `ON CONFLICT DO NOTHING`; Prisma `upsert` on the source key
