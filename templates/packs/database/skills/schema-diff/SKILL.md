---
name: schema-diff
description: Use when asked whether the entities or models match the real database, before generating a migration, after a hotfix made directly in the database, or when a column is missing or unexpectedly null. Compares ORM entities with the schema and lists missing, extra and different tables, columns, indexes and constraints. Read-only; the fix is a reviewed migration.
kind: skill
pack: database
allowed-tools: [Read, Grep, Glob, Bash]
---

# schema-diff

Drift is a difference between what the code maps and what the database has. It breaks the next generated migration, or the deploy. Both sides must be captured; nothing is reported from intuition.

## Run it (no database needed)

```bash
bash <this skill's folder>/scripts/schema-diff.sh <root>
```

Each `== <class> <what>: <count>` line opens a group. Its lines are places to read, with their callers, never findings by themselves. A group of 0 was searched and is empty; `NOT-RUN` was not searched. A long group is cut at 60 lines and names the file with the rest.

**About 40 files or fewer, or no shell:** read every file whole instead, put each class's question below to it, and mark the class `checked (manual)`.

- **S1** finds a drift check the project already has. A difference on its accepted list is `accepted (<path:line>)`, not drift. A check that exists but no pipeline runs is the finding.
- **S2** (MikroORM) compares entities with the snapshot plus the later migrations: `MISSING-TABLE`, `MISSING-COLUMN` (a deploy or query fails), `NULLABLE`, `GHOST-COLUMN`, `GHOST-TABLE` (only the schema has it), `MISSING-INDEX`. Read its horizon line first: a snapshot behind the migrations makes false rows.
- Other ORMs, or no shell: read each model beside the final shape of its table and answer the same questions.

## A database is reachable

Never production: a restored copy, or a development or staging database whose `<host>/<db>` you confirmed. Write to a fresh folder from `mktemp -d`, never inside the repository.

1. The database's side: `pg_dump --schema-only --no-owner --no-privileges "$DATABASE_URL"`, or `mysqldump --no-data --skip-comments`.
2. The code's side, with the project's own tool (absent: `NOT-RUN`): `npx --no prisma migrate diff --from-schema-datamodel prisma/schema.prisma --to-url "$DATABASE_URL" --script` (Prisma 7: `--from-schema prisma/schema.prisma --to-config-datasource`) · `npx --no typeorm schema:log -d <data-source>` · `alembic check` · `python manage.py makemigrations --check --dry-run` · `npx --no mikro-orm schema:update --dump`.
3. Compare table by table.

| Difference | Meaning |
|---|---|
| in the entity, not in the database | blocker: a migration is missing |
| in the database, not in the entity | ghost: may be kept on purpose, so ask before proposing a drop; confirm it exists |
| constraint or `NOT NULL` missing in the database | warning: nothing holds the rule |
| index declared, missing | warning: slow |
| type differs | check whether it means the same (`serial` and identity do; `numeric` with no scale may not) |

Generated columns and partial indexes are often missed by the tools: check by hand.

## Fix

Name the project's own generate command (the "Drift tool" line of the stack's sheet in `n-plus-one-scan`). Not detected: print the DDL and say so. A generated migration is a **draft**: it cannot tell a rename from a drop and an add. Read it, then `/migration-review`. Never `db push`, `synchronize` or `create_all` against a shared database.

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
