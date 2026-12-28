# ledger-scan: writes that slip past a guard in the code, engines, providers

## TypeScript

- MikroORM `nativeUpdate` / `nativeDelete`, TypeORM `repo.update` / `repo.delete`, Prisma, Drizzle and Knex statements run no entity hook, so a guard in the entity never sees them. `@UpdateDateColumn` or `paranoid: true` on an entry says it was meant to change.
- `schema.prisma` cannot express a CHECK or a trigger: look in the migration SQL before saying there is none.

## Python

- Django `QuerySet.update()`, `bulk_update` and `bulk_create` call neither `save()` nor signals; `QuerySet.delete()` skips the model's own `delete()`.
- SQLAlchemy `session.execute(update(Entry))` runs no mapper event.
- A trigger sits in a `RunSQL` migration, not in the model.

## Rails

- `update_all`, `delete_all`, `insert_all` and `update_column(s)` skip validations and callbacks; `readonly?` does not stop `update_all` or `delete_all`.
- A trigger shows only in `structure.sql`, never in `schema.rb`.

## Laravel

- `Model::where(...)->update()` and `->delete()` fire no model event. `SoftDeletes` on an entry lets it vanish.
- `firstOrCreate` without a unique index loses to two requests at once.
- A trigger sits in a migration's `DB::statement`.

## Java and Kotlin

- Hibernate `@Immutable`: a changed entity is dropped with no error, and a bulk `update Entry …` query still runs with only a warning by default (5.2 to 6).
- `@Modifying` queries skip entity listeners.

## Go and .NET

- EF Core 7+ `ExecuteUpdate` / `ExecuteDelete` skip the change tracker and `SaveChanges` interceptors.
- GORM `UpdateColumn(s)` skips hooks.

## Ledger engines: TigerBeetle 0.17.x, Formance v2.3.x, pgledger

Balanced, immutable and one currency per ledger by construction: §1, §2 and §5 are clear. TigerBeetle: the transfer `id` is the source key, and an `exists` answer counts as success.

## Payment providers

Their balance transactions and payouts are the outside record §6 compares with. A provider's idempotency key is no source key: Stripe may drop it after 24 h, and it must come from the business id, not be made at retry time.
