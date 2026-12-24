# SQL in TypeScript: MikroORM `em.execute` / Knex / Kysely / Prisma `$queryRaw` / TypeORM `query()`, lowercase multi-line template strings

- **Aggregates:** `sum(`, `count(`, `avg(` in `select … join …`
- **Zone-aware bucket (safe):** `date_trunc('day', x at time zone $1)`; `(x at time zone tz)::date`
- **Fan-out guard (safe):** a child CTE grouped by parent before the join; `distinct on`; a join on a primary key
