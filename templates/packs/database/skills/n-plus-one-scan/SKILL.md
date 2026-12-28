---
name: n-plus-one-scan
description: "Finds queries, relation loads, writes and counts done once per row (N+1) in loops, parallel maps, serializers and resolvers, proved by counting statements at 2 and 20 rows. For a list, export or page that slows as rows grow."
kind: skill
pack: database
allowed-tools: [Read, Grep, Glob, Bash]
---

# n-plus-one-scan

It is a finding only when all four hold:

1. **A round trip** to the database: follow the helper to the driver.
2. **N grows**: a page, a search, an export, a job over a table. A constant from the domain (7 weekdays) is hardening; an enforced cap of 50 or less is one severity lower.
3. **Production reaches it**, not a test, seed or one-off script.
4. **Nothing loaded it already**: no eager load, batch loader or join upstream.

## Run it

```bash
bash <this skill's folder>/scripts/n-plus-one-scan.sh <root>
```

Its lines are places to read, never findings; a group at 0 was searched, `NOT-RUN` was not. About 40 files or fewer, or no shell: read every file whole instead and mark each class `checked (manual)`.

Facts for the ORM: only the sheet of the stack found: `references/mikro-orm.md`, `references/typeorm.md`, `references/prisma.md`, `references/sequelize.md`, `references/sql-node.md` (Drizzle, Knex, pg, mysql2), `references/mongoose.md`, `references/django.md`, `references/sqlalchemy.md`, `references/rails.md`, `references/laravel.md`, `references/spring-jpa.md`, `references/go.md`, `references/ef-core.md`, `references/graphql-ecto.md` (GraphQL, tRPC, Ecto). Server, pooler and linter facts: `references/engines.md`. The other database detectors use the same sheets.

## Classes

- **§1 Relation per element** (high on a list or export, else medium), in templates, nested serializer fields, DTO getters and `toJSON` too. MikroORM's unloaded collection never loads by itself: it throws or prints `[]`, a wrong-data fault.
- **§2 Query per element** (high on a list or export, else medium). It often hides one or two calls down: open each awaited callee. The batched query keeps the per-row permission and tenant filter.
- **§3 Parallel query per element** (high). Still N statements, and it takes N connections from the pool; a concurrency limit does not clear it. Safe: Prisma `findUnique` calls in one tick (it batches them), a request-scoped DataLoader.
- **§4 Resolver per parent** (high). A loader kept at module level is a different fault: it caches one user's rows for the next.
- **§5 Row-by-row writes** (medium; high in a request or a transaction). Safe: persist in the loop with one flush after it; chunks that commit one by one on purpose.
- **§6 Count or exists per element** (medium, high on a list).
- **§7 Rows multiplied** (medium, high when both sides are large): two or more to-many relations joined in one statement. Hibernate then pages in memory (`HHH90003004`).

Look past the first hit: the relation of the relation, the export of the same list, an authorisation check per row.

## Proof

Count statements with 2 parents and with 20: the numbers must be equal. Write it as a test that fails first, on the project's own query counter; no counter or no database: `[report-flagged]`, naming that test. Recipes: [`proof-oracles.md`](../../../../snippets/proof-oracles.md). What clears a hit: [`precedents/performance.md`](../../../../snippets/precedents/performance.md). A cache, a longer timeout or a bigger pool is not a fix.

## Report

One line per place, opening with its own `path:line`: the class, what is missing, who meets it, the fix in this project's own primitive, and the proof, `[report-with-fix]` when it ran, else `[report-flagged]` with the check that settles it. Then the `Verification:` line and buckets of [`refute-before-report.md`](../../../../snippets/refute-before-report.md) § 5, and for **every** class one of `checked (k hits → m findings)`, `checked (manual)`, `N/A (<why>)`, `blocked (<why>)`, `Live, unreviewed (k groups / n hits)`. Over about 100 hits: rank by who reaches them, read the top 30 groups, list the rest as unreviewed.
