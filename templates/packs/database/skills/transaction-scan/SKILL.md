---
name: transaction-scan
description: Use when asked to audit, review or check transactions, locking or background jobs before release, or why data is half written, double processed, deadlocked or lost under load. Finds statements that run outside their transaction, network calls held inside one, missing transactions, lock order, no retry, job claims two workers can take, write skew and lost updates.
kind: skill
pack: database
allowed-tools: [Read, Grep, Glob, Bash]
---

# transaction-scan

A transaction promises that a group of writes lands together. It costs row locks and a connection for as long as it is open. Code either breaks the promise or overpays for it, and only load shows it.

A hit is a finding when: something is inside that should not be, or outside that should not be; two workers, requests or retries really can meet there; production reaches it; and nothing closes it already (one atomic statement, a unique constraint, a lock in the same transaction, a version check with a retry, an outbox).

**First learn the project's model.** Find its transaction wrapper and read it once: does it pass a handle that every call must use (Prisma, TypeORM, Knex, pg, Drizzle, GORM), or does the context follow the call by itself (MikroORM, Spring, Django)? Even there, raw SQL usually needs the context passed by hand.

## Run it

```bash
bash <this skill's folder>/scripts/transaction-scan.sh <root>
```

Each `== <class> <what>: <count>` line opens a group. Its lines are places to read, with their callers, never findings by themselves. A group of 0 was searched and is empty; `NOT-RUN` was not searched. A long group is cut at 60 lines and names the file with the rest.

**About 40 files or fewer, or no shell:** read every file whole instead, put each class's question below to it, and mark the class `checked (manual)`.

Windows in groups 1, 2 and 6 (`scripts/tx-window.py`) stop at the end of the block and name the line that opened it.
Facts for one ORM, driver or engine: open the one sheet for the stack found (`mikro-orm.md`, `prisma.md`, `django.md`, `rails.md`, `engines.md` and so on) in the references folder of the `n-plus-one-scan` skill.

## Classes

**§1 Outside call inside a transaction** (high when rows are locked, else medium). HTTP, mail, a broker publish, a file write or a sleep between begin and commit, also inside a helper. The lock lasts as long as the other side takes, and a rollback cannot take the call back. Safe: an insert into an outbox or a job table in the same database. Fix: outbox, or after commit.

**§2 Writes that can land apart** (high). For every block, list its statements and **name each one's handle**: the transaction's own, or the pool, the global client, a repository or helper with its own connection. The last kind stays when the rest rolls back, and can wait on the block's own lock. Also: several writes with no transaction; a database error caught inside Django's `atomic()`; Spring's `@Transactional` on a private or self-called method. Safe: one ORM flush, one aggregate save.

**§3 Lock order** (medium, high on payment and order paths). Write down which rows each path locks, in order. Two paths in opposite orders, or a loop in the caller's order, deadlock. Fix: sort by id, lock once.

**§4 No retry** (medium). SERIALIZABLE, repeatable read or a version column makes the engine refuse some work. Who catches it and runs the **whole** block again, a few times, with side effects outside? Safe: a 409 the client retries.

**§5 Job claim two workers can take** (high for payments and jobs, else medium). Read then mark, or `FOR UPDATE` with no `SKIP LOCKED`. Safe: a real broker, one worker behind a leader lock.

**§6 Long transaction** (medium, high on a hot table). A loop over data that grows, a request-wide transaction, a manual begin with a path that never ends it. Fix: batches with a resume key.

**§7 Rule over several rows** (high). "At least one admin", "no overlap": checked by a read, then written. Two requests both pass. Fix: a constraint, a lock on the shared parent, or SERIALIZABLE with §4.

**§8 Lost update** (medium). Read, change in memory, write back; a whole row or JSON blob saved over another's change. Fix: an atomic update, a version, only the changed fields. On money, stock, quota or single-use codes the row belongs to security (`logic-race-scan`); without that pack report it here, tagged `security-class (owner pack not installed)`.

**§9 One row everybody updates** (medium). A global or tenant counter, "last seen" on each request. Fix: take that lock last, spread it, or aggregate later.

**§10 Savepoint per element** (medium). A nested transaction, or `get_or_create` inside one, in a loop. Past 64 Postgres goes to disk.

Defaults: Postgres READ COMMITTED allows lost updates and write skew, and its REPEATABLE READ still allows write skew. MySQL's default REPEATABLE READ allows both.

## Proof

- §1: stub the call with a 2 s delay; the session shows `idle in transaction`. §2: make the second write fail; nothing of the first remains.
- §3, §5, §7, §8: run both sides together behind a barrier, many times. A race read in code stays a candidate even if one run does not show it.
- §4: force the conflict once; the work happens once. §6, §9: another update on the same row finishes in time. §10: savepoints equal at 2 and 20.

No harness: `[report-flagged]` with that test. Sessions, locks and deadlocks on a reachable database: `references/live-lane.md`. Recipes: [`proof-oracles.md`](../../../../snippets/proof-oracles.md) (V5, V6, V8 to V10). What clears a hit: [`precedents/data.md`](../../../../snippets/precedents/data.md). Standard: CWE-362, CWE-833.

## Report

One line per place, opening with its own `path:line`: the class, what is missing, who reaches it, the fix in this project's own primitive, the proof. Tag it `[report-with-fix]` (the proof ran) or `[report-flagged]` (one link is unproven: name it and the check that settles it).

Then `Verification: n candidates → f findings · u unconfirmed · h hardening · r refuted`, and one coverage line for **every** class: `checked (k hits → m findings)`, `checked (manual)`, `N/A (<why>)`, `blocked (<why>)` or `Live, unreviewed (k groups / n hits)`. "No findings" without those lines is not a result.

- A high row is refuted by someone who did not find it ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)); alone, do it as a second pass and tag it `self-verified`.
- Label every number measured or estimated. Name no table, column or index that no schema file holds.
- Over about 100 hits: dismiss a folder with one read, group by helper and table, rank by who reaches it, read the top 30 groups, list the rest as unreviewed.
