---
name: n-plus-one-scan
description: Use when asked to audit, review or check data access before release, or why a list, export or page makes too many queries or slows as rows grow. Finds queries, relation loads, writes and counts done once per row (N+1), in loops, parallel maps, serializers and resolvers, each proved by counting statements at 2 and 20 rows.
kind: skill
pack: database
allowed-tools: [Read, Grep, Glob, Bash]
---

# n-plus-one-scan

A list of N rows that costs N more database round trips. It is a finding only when all four hold:

1. **A round trip**: the call reaches the database (follow the helper to the driver). A queue, cache or outside HTTP call is another skill's.
2. **N grows**: a page, a search, an export, a job over a table. A constant from the domain (7 weekdays) is hardening; an enforced cap of 50 or less is one severity lower.
3. **Production reaches it**: a route, resolver, consumer or schedule, not a test, seed or one-off script.
4. **Nothing loaded it already**: no eager load, batch loader or join upstream.

## Run it

```bash
bash <this skill's folder>/scripts/n-plus-one-scan.sh <root>
```

Each `== <class> <what>: <count>` line opens a group. Its lines are places to read, with their callers, never findings by themselves. A group of 0 was searched and is empty; `NOT-RUN` was not searched. A long group is cut at 60 lines and names the file with the rest.

**About 40 files or fewer, or no shell:** read every file whole instead, put each class's question below to it, and mark the class `checked (manual)`.

Facts for one ORM (the shape of its lazy load, its batch load, how to count its queries): `references/<stack>.md`, only the stack found: `references/mikro-orm.md`, `references/typeorm.md`, `references/prisma.md`, `references/sequelize.md`, `references/sql-node.md` (Drizzle, Knex, pg, mysql2), `references/mongoose.md`, `references/django.md`, `references/sqlalchemy.md`, `references/rails.md`, `references/laravel.md`, `references/spring-jpa.md`, `references/go.md`, `references/ef-core.md`, `references/ecto.md`, `references/graphql.md`. Server facts: `references/engines.md`. The other database detectors use the same sheets.

## Classes

**§1 Relation per element** (high on a list or export, else medium). A relation read through the loop's own element: `await order.customer.load()`, `order.customer.name` in a template, a serializer's nested field, a getter on a DTO, `toJSON`. Ask: is it loaded by the list query? Safe: populate, include, `select_related`, `preload`, a request-scoped batch loader. MikroORM's unloaded collection does not load on its own: it throws or prints `[]`, which is a wrong-data fault.

**§2 Query per element** (high on a list or export, else medium). A find, repository method or raw query inside a loop body. The query often hides one or two calls down: open each awaited callee. Fix: one query by the id list, then a map; keep the per-row permission and tenant filter in the batched query.

**§3 Parallel query per element** (high). `Promise.all(rows.map(…))`, `asyncio.gather`, `Task.WhenAll`. Faster, still N statements, and it takes N connections from the pool. A concurrency limit does not clear it. Safe: Prisma `findUnique` calls in one tick (it batches them), a request-scoped DataLoader.

**§4 Resolver per parent** (high). A field resolver that queries with no batch loader. A loader kept at module level is a different fault: it caches one user's rows for the next.

**§5 Row-by-row writes** (medium; high in a request or inside a transaction). `save`, `flush`, `insert`, `update` per row. Safe: persist in the loop with one flush after it, a bulk insert, chunks that commit one by one on purpose.

**§6 Count or exists per element** (medium, high on a list). Fix: one grouped count.

**§7 Rows multiplied** (medium, high when both sides are large). Two or more to-many relations joined in one statement return the product of their rows. Hibernate then pages in memory (`HHH90003004`). Fix: load each collection with its own query.

Look past the first hit: the relation of the relation, the export of the same list, the job that reuses the service, page 2, an authorisation check per row.

## Proof

Count statements with 2 parents and with 20: the two numbers must be equal. Write it as a test that fails first, on the project's own query counter. No counter or no database: `[report-flagged]`, naming that test. Recipes per stack: [`proof-oracles.md`](../../../../snippets/proof-oracles.md). What clears a hit: [`precedents/performance.md`](../../../../snippets/precedents/performance.md).

Fix the query, never the symptom: no cache, longer timeout or bigger pool in its place. Standard: CWE-1050, CWE-1073.

## Report

One line per place, opening with its own `path:line`: the class, what is missing, who reaches it, the fix in this project's own primitive, the proof. Tag it `[report-with-fix]` (the proof ran) or `[report-flagged]` (one link is unproven: name it and the check that settles it).

Then `Verification: n candidates → f findings · u unconfirmed · h hardening · r refuted`, and one coverage line for **every** class: `checked (k hits → m findings)`, `checked (manual)`, `N/A (<why>)`, `blocked (<why>)` or `Live, unreviewed (k groups / n hits)`. "No findings" without those lines is not a result.

- A high row is refuted by someone who did not find it ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)); alone, do it as a second pass and tag it `self-verified`.
- Label every number measured or estimated. Name no table, column or index that no schema file holds.
- Over about 100 hits: dismiss a folder with one read, group by helper and table, rank by who reaches it, read the top 30 groups, list the rest as unreviewed.
