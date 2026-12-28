# TypeScript: writes that slip past a guard in the code

- MikroORM `nativeUpdate` / `nativeDelete`, TypeORM `repo.update` / `repo.delete`, Prisma, Drizzle and Knex statements run no entity hook, so a guard in the entity never sees them. `@UpdateDateColumn` or `paranoid: true` on an entry says it was meant to change.
- `schema.prisma` cannot express a CHECK or a trigger: look in the migration SQL before saying there is none.
