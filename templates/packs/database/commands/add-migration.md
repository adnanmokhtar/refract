---
description: "Writes a reversible migration, online on this engine and version, split into steps when the running release would break, and proved by a rehearsal. For a column, table, index, constraint or backfill. Reviewing one is /migration-review."
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash]
---

# /add-migration

The repo's own migrations give the shape. The engine's documentation gives the lock. A row count gives neither.

`--plan` ([`plan-flag.md`](../../../snippets/plan-flag.md)): steps 1 to 3 read-only, then the files it would write go to `.claude/plans/`. No migration file, no rehearsal, nothing under `ai/`.

## 1. Read

- [`phase-3-always-reads.md`](../../../snippets/phase-3-always-reads.md), `ai/patterns/migrations.md`, and `.claude/skills/data-facts/SKILL.md` when it exists.
- **The 3 to 5 newest migrations**, one on the same table if there is one, for five things: file name, `up` and `down`, transaction wrapping, batch size, comment header.
- Engine and exact version, and how the runner wraps a file (the stack's sheet in the `n-plus-one-scan` skill's `references/` folder).
- The table's size: `pg_total_relation_size`; MySQL `DATA_LENGTH + INDEX_LENGTH`, which is what a rebuild rewrites and the disk it needs. Size sets how long, never whether. Unknown: treat as full.

Ask only when siblings contradict each other or the change cannot be undone ([`ask-policy.md`](../../../snippets/ask-policy.md) § 3; its § 6 items are asked under any policy). No sibling at all ([`sibling-shape-halt.md`](../../../snippets/sibling-shape-halt.md) `no-siblings`): the tool's documented default, listed. **Halt** if production can sync the schema by itself (`synchronize: true`, `db push`): that comes out first.

## 2. Class each statement

Open `references/postgres-ddl.md` or `references/mysql-ddl.md` in the `migration-safety` skill. An engine with no sheet, MariaDB too, is `UNKNOWN` until its own page for that version is read; write nothing on an unknown class.

- Definition only: one migration. A build or scan that lets writes continue: its online form, alone in its file. A rewrite or copy: expand and contract, or an online tool; **if writes are blocked, ask first**.
- **Every class:** look for the oldest open transaction first, and **always set a lock timeout in the file** (`SET lock_timeout`; `SET SESSION lock_wait_timeout`).

## 3. Choose the steps

- Rename, type change, drop, NOT NULL on a full table, backfill: `ai/patterns/migrations.md` § Expand-contract for breaking changes. Every step is a real file of one concern (schema, data or index), with the app deploy between them named.
- **Index:** `CONCURRENTLY` with the runner's opt-out; never drop `CONCURRENTLY` to silence the error. InnoDB `ALGORITHM=INPLACE, LOCK=NONE`; a table with cascading keys refuses `LOCK=NONE`, so use `SHARED`.
- **Unique on a full table:** list the duplicates first. Merging them is a data decision, so ask.

### Add FK on a populated table

First prove no orphans: `SELECT c.id FROM child c LEFT JOIN parent p ON p.id = c.parent_id WHERE c.parent_id IS NOT NULL AND p.id IS NULL LIMIT 10` returns nothing. Index the child column if nothing leads with it.

```sql
-- Postgres: two files
ALTER TABLE child ADD CONSTRAINT fk FOREIGN KEY (parent_id) REFERENCES parent(id) NOT VALID;
ALTER TABLE child VALIDATE CONSTRAINT fk;
-- MySQL: no NOT VALID. With checks on it copies the table; with checks off it verifies nothing
SET SESSION lock_wait_timeout = 5; SET SESSION foreign_key_checks = 0;
ALTER TABLE child ADD CONSTRAINT fk FOREIGN KEY (parent_id) REFERENCES parent(id), ALGORITHM=INPLACE, LOCK=SHARED;
SET SESSION foreign_key_checks = 1;
```

`LOCK=SHARED` stops writes, so the orphan check stays true. With `LOCK=NONE`, run that check again right after the commit: a bad row written meanwhile is never found by the engine. Note the choice in the header.

## 4. Write

- Use the project's own generator, then read what it wrote.
- Header: the class of each statement with the engine page, the table size and its source, app before or after migration.
- `down` really reverses. If it cannot, say so and name the backup.
- **Shape gate:** `gaps_in` (the five things of § 1) equals `gaps_matched`, or the header gives the reason; otherwise halt and show the difference.
- **Standards gate:** [`standards-gate.md`](../../../snippets/standards-gate.md), data baseline: `DATA-1` for each natural key (its unique constraint ships here, in the right scope), and `DATA-3`, `DATA-4`, `DATA-5`, `DATA-8`, `DATA-9` as touched. A table carried over from an old system keeps every constraint it had.

## 5. Prove

`migration-safety` on the new files: quiet, or each hit explained. `migration-rehearsal` on a restored copy, for any table that holds data. `schema-diff`: entity and database agree. `EXPLAIN` for each new filter, join or sort. Never a duration, lock time or rollback claim without that run; a check that did not run says `not run`.

## 6. Migration-Safety Gate

Applying cleanly to an empty database is the floor. One line each: `PASS <evidence>` | `ADR <path>` | `INCOMPLETE <what is missing>` | `SKIPPED — UNVERIFIED <why>`. A bare tick is not evidence.

```
D1 Reversible       down reverses; rehearsal rollback diff = 0 (or an ADR and a backup)
D2 Online           class and page; lock timeout; measured lock within the limit (30 s unless the project says)
D3 Index coverage   <index> serves each new access path, by plan
D4 Backfill         rename or type change: every step file, and the app's dual write named. No ADR excuses this one
D5 No data loss     each drop or narrowing: backup, or proof nothing reads it (judged by reading the SQL)
Status: COMPLETE | INCOMPLETE — <dimensions>
```

A populated table with no rehearsal is `INCOMPLETE (rehearsal-unverified)`, never COMPLETE.

## 7. Report

The files · engine, table, size · each statement's class and source · the steps and the deploys between them · the gate · the migrations still to come. Update the schema section of `ai/architecture.md`, one line in `ai/status.md`, and `ai/runbooks/<slug>-deploy.md` when there are several deploys. Running it on a shared or production database is asked every time.

Next: `/migration-review`, then `/learn-from-task`.
