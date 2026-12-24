---
name: migration-safety
description: Use when asked to audit, review or check migrations before a deploy or release, or whether a schema change will lock a table, lose data or break the running version. Finds index builds and constraints that block writes, table rewrites, unsafe NOT NULL, early drops and renames, missing lock timeouts, data changes inside DDL, no way back, and edited applied migrations.
kind: skill
pack: database
allowed-tools: [Read, Grep, Glob, Bash]
---

# migration-safety

Two questions decide every statement: **what lock does it take, and for how long, on this engine and version**, and **can the release that is still serving traffic live with the result**.

## Run it

```bash
bash <this skill's folder>/scripts/migration-safety.sh <root>
```

Each `== <class> <what>: <count>` line opens a group. Its lines are places to read, with their callers, never findings by themselves. A group of 0 was searched and is empty; `NOT-RUN` was not searched. A long group is cut at 60 lines and names the file with the rest.

**About 40 files or fewer, or no shell:** read every file whole instead, put each class's question below to it, and mark the class `checked (manual)`.

Narrow it with `DIFF=1 BASE=origin/main` (this branch's migrations) or `FILES="a.sql b.sql"`; `PGV=<major>` sets the linter's version. Hits on a table created in the same file, or inside a `down`, are already dropped and counted. The scripts beside it: `scripts/new-tables.py` drops those hits, `scripts/lift-sql.py` lifts SQL out of code migrations for the linter (squawk; absent prints NOT-RUN).

Open the one file for the engine found: `references/postgres-ddl.md` or `references/mysql-ddl.md` (each statement's class, and the pattern that makes it safe). Another engine is `unknown`: read its manual, or flag.

How the runner wraps a file decides whether `CONCURRENTLY` can work. MikroORM, TypeORM and most others open a transaction by default.
Facts for one ORM, driver or engine: open the one sheet for the stack found (`mikro-orm.md`, `prisma.md`, `django.md`, `rails.md`, `engines.md` and so on) in the references folder of the `n-plus-one-scan` skill.

## Class each statement

- **safe**: no rewrite, no long scan under a lock.
- **safe-with-pattern**: blocks as written; a named pattern makes it online. A finding when written without it.
- **unsafe**: a rewrite or copy that blocks writes. Needs expand and contract, an online tool, or an agreed window.
- **unknown**: always `[report-flagged]`.

The class never comes from a row count. The table's size decides only how long it hurts: read it from a database, from a dated note in `ai/`, or from the history (created in this unreleased diff = empty). **Not known = treat as full**, `[report-flagged]`.

## Classes

A new or proven-empty table closes §1, §2, §3, §5 and §7.

**§1 Index build that blocks writes** (high). Postgres without `CONCURRENTLY`; with it but inside a transaction; not alone in its file; UNIQUE or a primary key added directly. A failed build leaves an invalid index. A MySQL B-tree build is online: safe with `ALGORITHM=INPLACE, LOCK=NONE`.

**§2 Rewrite or copy** (critical). A type change, a volatile default (`now()` is not one), a stored generated column, `VACUUM FULL`. Fix: new column, write both, fill in batches, switch, drop.

**§3 NOT NULL with no safe path** (high). Fill first; then a CHECK added `NOT VALID`, validated, and `SET NOT NULL`. A new NOT NULL column with no default fails on a full table.

**§4 Breaks the running release** (high, critical when data is lost). A drop, rename or default change the old code still reads or writes: search its code for the column, raw SQL and other services included. A drop and an add of near names in one file is a lost rename. Django removes a Python-only default from the database; Rails needs `ignored_columns` one deploy before. If the removal ships alone, is the follow-up migration written down?

**§5 FK or CHECK validated as it is added** (high). `NOT VALID` first, `VALIDATE` in another transaction. In one file the lock lasts through both.

**§6 No lock timeout** (medium, whatever the class). Even a cheap `ALTER` queues behind one long transaction, and every later query queues behind it. Safe: set by the runner, a wrapper or the role. `SET LOCAL` outside a transaction does nothing.

**§7 Data change inside the schema change** (medium, high on a large table). Fix: a separate step, in batches, able to resume.

**§8 No way back** (high on data loss, else medium). An empty or raising `down`, a drop with no archive or backup named. A forward-only policy written down is a control.

**§9 Applied file edited** (high). Compare with every deployed version, not only this branch. New databases and old ones no longer match.

Applied migrations close with one line (their lock was taken already), except §9 and files that run again each time. Severity for a gate: critical and high block, medium asks, low is a note.

## Proof

A timed run on a restored copy with a lock observer: [`migration-rehearsal`](../migration-rehearsal/SKILL.md). This skill never prints a duration. Recipes: [`proof-oracles.md`](../../../../snippets/proof-oracles.md). What clears a hit: [`precedents/data.md`](../../../../snippets/precedents/data.md) (12, 14, 15, 42, 43). Standard: DATA-5, DATA-8.

## Report

One line per place, opening with its own `path:line`: the class, what is missing, who reaches it, the fix in this project's own primitive, the proof. Tag it `[report-with-fix]` (the proof ran) or `[report-flagged]` (one link is unproven: name it and the check that settles it).

Then `Verification: n candidates → f findings · u unconfirmed · h hardening · r refuted`, and one coverage line for **every** class: `checked (k hits → m findings)`, `checked (manual)`, `N/A (<why>)`, `blocked (<why>)` or `Live, unreviewed (k groups / n hits)`. "No findings" without those lines is not a result.

- A high row is refuted by someone who did not find it ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)); alone, do it as a second pass and tag it `self-verified`.
- Label every number measured or estimated. Name no table, column or index that no schema file holds.
- Over about 100 hits: dismiss a folder with one read, group by helper and table, rank by who reaches it, read the top 30 groups, list the rest as unreviewed.
Each row also gives the statement, its class with the engine and version, and how the table's size was read.
