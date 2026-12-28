# SQL in TypeScript

- Aggregates sit in lowercase multi-line template strings: `em.execute`, Knex, Kysely, `$queryRaw`, TypeORM `query()`.
- Safe: `(x at time zone tz)::date`, `date_trunc('day', x at time zone $1)`; children grouped in a CTE before the join.
