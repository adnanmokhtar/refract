# Database pack: what it assumes

- An engine: PostgreSQL, MySQL or MariaDB, SQLite, or MongoDB. Syntax and version notes: `references/<engine>.md`. Another engine: add a file shaped like `references/postgres.md`.
- Migrations kept as code (any tool), and an ORM, query builder or raw driver.
- In production: a bounded pool or a pooler, a statement-statistics view, and a migration linter (squawk, strong_migrations, django-migration-linter, atlas).

## Where the stack facts live

| Question | File |
|---|---|
| What does my ORM do here: query per element, limits, FK index, time type, transaction handle, migration wrapping, pool settings, query counter | `skills/n-plus-one-scan/references/<stack>.md`: MikroORM, TypeORM, Prisma, Sequelize, SQL in Node (pg, mysql2, Knex, Drizzle), Mongoose, Django, SQLAlchemy, Rails, Laravel, Spring JPA, Go, EF Core, Ecto, GraphQL |
| How do engines differ for the detectors | `skills/n-plus-one-scan/references/engines.md` |
| What does this `ALTER` lock | `skills/migration-safety/references/postgres-ddl.md`, `mysql-ddl.md` |
| How is a rehearsal run | `skills/migration-rehearsal/references/postgres.md`, `mysql.md` |
| Read-only catalog queries | `references/live-lane.md` in the index, schema, transaction and connection detectors |

The project's own names (ORM, base repository, tenant filter, folders) come from its `_extracted-idioms.md` and `_extracted-codebase.md`. Those win over any example here.
