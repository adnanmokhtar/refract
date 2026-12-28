---
name: migration-safety
description: "Classes each migration statement by the lock it takes on this engine and version, and finds what blocks writes, rewrites a table, loses data, breaks the running release or cannot be undone. For the timing of one migration: migration-rehearsal."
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

Its lines are places to read, never findings; a group at 0 was searched, `NOT-RUN` was not. About 40 files or fewer, or no shell: read every file whole instead and mark each class `checked (manual)`.

Narrow it with `DIFF=1 BASE=origin/main` or `FILES="a.sql b.sql"`; `PGV=<major>` sets the linter's version. Hits on a table created in the same file, or inside a `down`, are already dropped and counted (`scripts/new-tables.py`); `scripts/lift-sql.py` lifts SQL out of code migrations for the linter (squawk; absent prints `NOT-RUN`).

Open the engine's sheet: `references/postgres-ddl.md` or `references/mysql-ddl.md`. How the runner wraps a file decides whether `CONCURRENTLY` can work; MikroORM, TypeORM and most others open a transaction by default (the stack's sheet in the references folder of the `n-plus-one-scan` skill).

## Class each statement

- **safe**: no rewrite, no long scan under a lock.
- **safe-with-pattern**: blocks as written; a named pattern makes it online. A finding when written without it.
- **unsafe**: a rewrite or copy that blocks writes. Expand and contract, an online tool, or an agreed window.
- **unknown** (an engine or version with no sheet, MariaDB included): read its manual; always `[report-flagged]`.

The class never comes from a row count. Size decides only how long it hurts: read it from a database, a dated note in `ai/`, or the history (created in this unreleased diff = empty). **Not known = treat as full**, `[report-flagged]`.

## Classes

A new or proven-empty table closes §1, §2, §3, §5 and §7.

- **§1 Index build that blocks writes** (high): Postgres without `CONCURRENTLY`, with it inside a transaction or not alone in its file, UNIQUE or a primary key added directly. A MySQL B-tree build is online: safe with `ALGORITHM=INPLACE, LOCK=NONE`.
- **§2 Rewrite or copy** (critical): a type change, a volatile default (`now()` is not one), a stored generated column, `VACUUM FULL`.
- **§3 NOT NULL with no safe path** (high).
- **§4 Breaks the running release** (high, critical when data is lost): search the old code for the column, raw SQL and other services included. A drop and an add of near names in one file is a lost rename. Django removes a Python-only default from the database; Rails needs `ignored_columns` one deploy before. The removal ships alone: is the follow-up migration written down?
- **§5 FK or CHECK validated as it is added** (high). `NOT VALID` and `VALIDATE` in one transaction gain nothing: the first lock lasts through both.
- **§6 No lock timeout** (medium, whatever the class). A cheap `ALTER` queues behind one long transaction, and every later query queues behind it. Safe: set by the runner, a wrapper or the role. `SET LOCAL` outside a transaction does nothing.
- **§7 Data change inside the schema change** (medium, high on a large table).
- **§8 No way back** (high on data loss, else medium): an empty or raising `down`, a drop with no archive or backup named. A forward-only policy written down is a control.
- **§9 Applied file edited** (high). Compare with every deployed version, not only this branch.

Applied migrations close with one line, except §9 and files that run again each time. For a gate: critical and high block, medium asks, low is a note.

## Proof

A timed run on a restored copy with a lock observer: [`migration-rehearsal`](../migration-rehearsal/SKILL.md). This skill never prints a duration. Recipes: [`proof-oracles.md`](../../../../snippets/proof-oracles.md). What clears a hit: [`precedents/data.md`](../../../../snippets/precedents/data.md) (12 to 17, 42, 43).

## Report

One line per place, opening with its own `path:line`: the class, what is missing, who meets it, the fix in this project's own primitive, and the proof, `[report-with-fix]` when it ran, else `[report-flagged]` with the check that settles it. Give each statement's class with the engine and version, and how the table's size was read. Then the `Verification:` line and buckets of [`refute-before-report.md`](../../../../snippets/refute-before-report.md) § 5, and for **every** class one of `checked (k hits → m findings)`, `checked (manual)`, `N/A (<why>)`, `blocked (<why>)`, `Live, unreviewed (k groups / n hits)`. Over about 100 hits: rank by who reaches them, read the top 30 groups, list the rest as unreviewed.
