---
name: transaction-scan
description: "Finds transaction and locking faults: data half written, processed twice, deadlocked or lost under load, outside calls inside a transaction, two workers on one job. For audits of writes, jobs or races. Not timeouts or pools (connection-config-scan)."
kind: skill
pack: database
allowed-tools: [Read, Grep, Glob, Bash]
---

# transaction-scan

A finding is something wrongly inside or outside a transaction, where two requests, workers or retries really can meet and nothing closes it already: an atomic statement, a unique constraint, a lock, a version check with a retry, an outbox.

**First learn the project's model.** Read its transaction wrapper once: does it pass a handle every call must use (Prisma, TypeORM, Knex, pg, Drizzle, GORM), or does the context follow by itself (MikroORM, Spring, Django)? Even there, raw SQL usually needs the context passed by hand.

## Run it

```bash
bash <this skill's folder>/scripts/transaction-scan.sh <root>
```

Its lines are places to read, never findings; a group at 0 was searched, `NOT-RUN` was not. About 40 files or fewer, or no shell: read every file whole instead and mark each class `checked (manual)`.

ORM, driver and engine facts: the one sheet for the stack found (`mikro-orm.md`, `django.md`, `engines.md` and so on) in the `n-plus-one-scan` skill's references folder.

## Classes

- **§1 Outside call inside a transaction** (high when rows are locked, else medium), helpers included. Safe: an insert into an outbox or job table in the same database.
- **§2 Writes that can land apart** (high). For every block, list its statements and **name each one's handle**: the transaction's own, or the pool, the global client, a helper with its own connection. The last kind stays when the rest rolls back, and can wait on the block's own lock. Also a database error caught inside Django's `atomic()`, and Spring's `@Transactional` on a private or self-called method. Safe: one ORM flush.
- **§3 Lock order** (medium, high on payment and order paths).
- **§4 No retry** (medium) of the **whole** block, side effects outside. Safe: a 409 the client retries.
- **§5 Job claim two workers can take** (high for payments and jobs, else medium). Safe: a real broker, one worker.
- **§6 Long transaction** (medium, high on a hot table), request-wide ones included.
- **§7 Rule over several rows** (high): checked by a read, then written ("at least one admin", "no overlap").
- **§8 Lost update** (medium), a whole row or JSON blob saved over another's change included. On money, stock, quota or single-use codes it is security's (`logic-race-scan`); without that pack report it here, tagged `security-class (owner pack not installed)`.
- **§9 One row everybody updates** (medium).
- **§10 Savepoint per element** (medium): a nested transaction, or `get_or_create` inside one, in a loop. Past 64, Postgres spills to disk.

Postgres's default READ COMMITTED allows lost updates and write skew; its REPEATABLE READ still allows write skew. MySQL's default REPEATABLE READ allows both.

## Proof

Run both sides together behind a barrier, many times; a race read in code stays a candidate even when one run does not show it. Recipes: [`proof-oracles.md`](../../../../snippets/proof-oracles.md) (V5, V6, V8 to V10). What clears a hit: [`precedents/data.md`](../../../../snippets/precedents/data.md). A reachable database: `references/live-lane.md`.

## Report

One line per place, opening with its own `path:line`: the class, what is missing, who meets it, the fix in this project's own primitive, and the proof, `[report-with-fix]` when it ran, else `[report-flagged]` with the check that settles it. Then the `Verification:` line and buckets of [`refute-before-report.md`](../../../../snippets/refute-before-report.md) § 5, and for **every** class one of `checked (k hits → m findings)`, `checked (manual)`, `N/A (<why>)`, `blocked (<why>)`, `Live, unreviewed (k groups / n hits)`. Over about 100 hits: rank by who reaches them, read the top 30 groups, list the rest as unreviewed.
