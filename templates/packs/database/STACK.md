# Database pack: what it assumes

PostgreSQL, MySQL or MariaDB, SQLite or MongoDB; migrations kept as code. Another engine: add a file shaped like `references/postgres.md`.

| Question | File |
|---|---|
| Engine facts by version | `references/postgres.md`, `mysql.md`, `mongodb.md` |
| What my ORM does with loads, limits, indexes, types, transactions, pools and migration wrapping | `skills/n-plus-one-scan/references/<stack>.md`: MikroORM, TypeORM, Prisma, Sequelize, SQL in Node (pg, mysql2, Knex, Drizzle), Mongoose, Django, SQLAlchemy, Rails, Laravel, Spring JPA, Go, EF Core, GraphQL with Ecto |
| Server, pooler and linter facts for the detectors | `skills/n-plus-one-scan/references/engines.md` |
| What does this `ALTER` lock | `skills/migration-safety/references/postgres-ddl.md`, `mysql-ddl.md` |
| How is a rehearsal run | `skills/migration-rehearsal/references/postgres.md`, `mysql.md` |
| Read-only catalog queries | `references/live-lane.md` in the index, schema, transaction and connection detectors |

The project's own names come from its `_extracted-idioms.md` and `_extracted-codebase.md`. Those win over any example here.
