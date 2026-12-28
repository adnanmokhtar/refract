---
name: schema-diff
description: "Compares ORM entities or models with the real schema and lists missing, extra and different tables, columns, indexes and constraints. For drift, a hotfix made in the database, or before generating a migration. Read-only."
kind: skill
pack: database
allowed-tools: [Read, Grep, Glob, Bash]
---

# schema-diff

Capture both sides; report nothing from intuition.

## Run it

```bash
bash <this skill's folder>/scripts/schema-diff.sh <root>
```

Its lines are places to read, never findings; a group at 0 was searched, `NOT-RUN` was not. About 40 files or fewer, or no shell: read every file whole instead and mark each class `checked (manual)`.

- **S1** finds a drift check the project already has. A difference on its accepted list is `accepted (<path:line>)`, not drift. A check that exists but no pipeline runs is the finding.
- **S2** (MikroORM) compares entities with the snapshot plus the later migrations. Read its horizon line first: a snapshot behind the migrations makes false rows.
- Other ORMs: read each model beside the final shape of its table.

## A database is reachable

Never production: a restored copy, or a development or staging database whose `<host>/<db>` you confirmed. Write to a fresh `mktemp -d` folder, never inside the repository.

The database's side: `pg_dump --schema-only --no-owner --no-privileges`, or `mysqldump --no-data --skip-comments`. The code's side, with the project's own tool (absent: `NOT-RUN`): `npx --no prisma migrate diff --from-schema-datamodel prisma/schema.prisma --to-url "$DATABASE_URL" --script` (Prisma 7: `--from-schema prisma/schema.prisma --to-config-datasource`) · `npx --no typeorm schema:log -d <data-source>` · `alembic check` · `python manage.py makemigrations --check --dry-run` · `npx --no mikro-orm schema:update --dump`.

In the entity only: a blocker, a migration is missing. In the database only: a ghost, perhaps kept on purpose, so ask before proposing a drop. A missing constraint or index: a warning. A type that differs may mean the same (`serial` and identity do; `numeric` with no scale may not). Tools often miss generated columns and partial indexes: check those by hand.

## Fix

Name the project's own generate command; not detected: print the DDL and say so. A generated migration is a **draft**: it cannot tell a rename from a drop and an add. Then `/migration-review`. Never `db push`, `synchronize` or `create_all` against a shared database.

## Output

```
Schema drift: orders   (<database> against <schema source>)
  + order_ref_id  text not null    entity has it, database does not: migration needed   src/order.entity.ts:41
  - legacy_notes  text             database only: ghost
  ! index (tenant_id, created_at)  declared, missing
Verdict: 1 blocker, 1 ghost, 1 missing index.   Run: <generate command>
```

Inside `/db-audit` it is one coverage line: `checked`, `accepted`, `not run (<why>)`.

## Baseline registration

A baseline compares the schema with a **stored** snapshot, so no database is needed:

```bash
S=.claude/scripts; bash "$S"/baseline-capture.sh register --id=schema-main --kind=schema \
  --engine=database/schema-diff --scope='prisma/**,src/**/*.entity.*,migrations/**' \
  --command='npx --no prisma migrate diff --from-empty --to-schema-datamodel prisma/schema.prisma --script > "$REFRACT_BASELINE_OUT/schema.sql"' \
  --artifact=db/schema.snapshot.sql --compare=file --cadence=pr
```

- Alembic: `alembic upgrade head --sql`. A repository that commits its dump (`db/structure.sql`, `db/schema.rb`) points `--artifact` at it, adds `--no-capture`, and copies the file into `$REFRACT_BASELINE_OUT`.
- **Gate G14** re-runs it when an entity or migration is touched. A wanted change is declared by a criterion with `changes_baseline: ["schema-main"]`; rewriting the snapshot without one fails `test-integrity.py` (`undeclared-baseline-rewrite`).
