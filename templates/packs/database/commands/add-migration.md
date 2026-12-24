---
description: Use when asked to add, change, rename or drop a column, table, index or constraint, or to backfill data, in a database that already holds rows. Writes a reversible migration in the shape of the repo's own, online on this engine and version, split into steps when the running release would break, and proved by a rehearsal. Not for reviewing one (/migration-review).
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash]
---

# /add-migration

The repo's existing migrations are the convention: copy their shape. The engine's own documentation decides the lock. A row count decides neither.

`--plan` ([`plan-flag.md`](../../../snippets/plan-flag.md)): steps 1 to 3 read-only, then the files it would write go to `.claude/plans/`. No migration file, no rehearsal, nothing under `ai/`.

## 1. Read

- [`phase-3-always-reads.md`](../../../snippets/phase-3-always-reads.md), the entity or schema change in the diff, `ai/patterns/migrations.md`, `ai/patterns/indexing-strategy.md`.
- **The 3 to 5 newest migrations**, one on the same table if there is one. Note five things: file name, `up` and `down`, transaction wrapping, batch size, comment header.
- Engine and exact version, the runner, and how the runner wraps a file (the stack's sheet in the `n-plus-one-scan` skill's references folder).
- The table's size: `pg_total_relation_size`, or `information_schema.TABLES` (`TABLE_ROWS` there is an estimate; `DATA_LENGTH + INDEX_LENGTH` is what a rebuild rewrites and the disk it needs). Size sets how long, never whether. Unknown: treat as full.

Derive all of it. Ask only when no sibling migration exists, when siblings contradict each other, or when the change cannot be undone; `askPolicy` says how ([`ask-policy.md`](../../../snippets/ask-policy.md) § 3; its § 6 items are asked under any policy). With no sibling at all ([`sibling-shape-halt.md`](../../../snippets/sibling-shape-halt.md) `no-siblings`), use the tool's documented default and list it. **Halt** if production can sync the schema by itself (`synchronize: true`, `db push`): that comes out first.

## 2. Class each statement

Open `references/postgres-ddl.md` or `references/mysql-ddl.md` in the `migration-safety` skill. MariaDB, or any engine with no sheet, is `UNKNOWN` until its own page for that version is read; write nothing on an unknown class.

| Class | The engine | Then |
|---|---|---|
| 1 catalog only | swaps the definition | one migration |
| 2 build or scan | rows stay, writes continue | its online form, in its own file |
| 3 rewrite or copy | rewrites every row | expand and contract, or an online tool. If writes are blocked, ask first |

- **MySQL, before calling it class 1:** `SHOW CREATE TABLE` (no `ROW_FORMAT=COMPRESSED`, no FULLTEXT) and `TOTAL_ROW_VERSIONS` in `information_schema.INNODB_TABLES` below the cap (64; 255 from 9.1). Each instant add or drop spends one. Before 8.0.29 only the last position is instant.
- **The queue, every class.** An `ALTER` waits behind the oldest open transaction, and every later query waits behind the `ALTER`. Look for the blocker first (`pg_stat_activity`; `INNODB_TRX`), and **always set a lock timeout in the file** (`SET lock_timeout`; `SET SESSION lock_wait_timeout`, whose default is one year).

## 3. Choose the steps

- New table, nullable column, constant default: one file.
- Rename, type change, drop, NOT NULL on a full table: expand and contract, in the order of `ai/patterns/migrations.md` § Expand-contract for breaking changes. Every step is a real file, with the app deploy between them named.
- One concern per file: schema, data or index. A backfill runs in batches, outside the schema transaction, and can resume.
- **Index:** Postgres `CREATE INDEX CONCURRENTLY`, outside any transaction, with the runner's opt-out; never drop `CONCURRENTLY` to silence the error. InnoDB `ALGORITHM=INPLACE, LOCK=NONE`; a table with cascading keys refuses `LOCK=NONE`, so use `SHARED`. An online tool is for a copy, a build that must pause, or replica lag: say which.
- **Unique on a full table:** list the duplicates first (`GROUP BY … HAVING count(*) > 1`). Merging them is a data decision, so ask. Then build the unique index online.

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

- Use the project's own generator, then read what it wrote: it turns a rename into a drop and an add.
- Header: the class of each statement with the engine page, the version check's result, the table size and its source, app before or after migration.
- `down` really reverses. If it cannot, say so and name the backup.
- **Shape gate:** `gaps_in` (the five things of § 1) must equal `gaps_matched`, or the header gives the reason. Otherwise halt and show the difference.
- **Standards gate:** [`standards-gate.md`](../../../snippets/standards-gate.md), data baseline. `DATA-1` for each natural key (its unique constraint ships here, in the right scope), and `DATA-3`, `DATA-4`, `DATA-5`, `DATA-8`, `DATA-9` as touched. A table carried over from an old system keeps every constraint it had.

## 5. Prove

1. `migration-safety` on the new files: quiet, or each hit explained.
2. `migration-rehearsal` on a restored copy, for any table that holds data: time, strongest lock and how long, the wait for it, then `down` with a schema difference of 0.
3. `schema-diff`: entity and database agree.
4. `EXPLAIN` for each new filter, join or sort.
5. The later steps exist: `git diff --name-only origin/main...HEAD | grep -i migration`.

Never a duration, lock time or rollback claim without that run. A check that did not run says `not run`.

## 6. Migration-Safety Gate

Applying cleanly to an empty database is the floor. Print one line each: `PASS <evidence>` | `ADR <path>` | `INCOMPLETE <what is missing>` | `SKIPPED — UNVERIFIED <why>`. A bare tick is not evidence.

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
