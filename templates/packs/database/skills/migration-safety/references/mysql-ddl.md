# MySQL InnoDB 8.0 and later: the class of each statement

Every `ALTER` takes an exclusive metadata lock at its start and end (class 6); `lock_wait_timeout` defaults to one year. Write `ALGORITHM=` and `LOCK=` on each statement, so an unsupported case fails instead of copying in silence. Older versions and MariaDB are `unknown` until their own table is read. Source: MySQL 8.4 online DDL table, read 2026-10-02.

- **`ADD COLUMN` nullable, or a **non-volatile** default (a constant, `now()` / `current_timestamp`, which are STABLE)**: safe: INSTANT (last position from 8.0.12, any position from 8.0.29; 8.0.29 was withdrawn, use 8.0.30+). Falls back to an INPLACE rebuild (writes continue) on `ROW_FORMAT=COMPRESSED`, a FULLTEXT index, or the row-version cap (64 on 8.x, 255 from 9.1)
- **`ADD COLUMN` with a volatile default (`clock_timestamp()`, `random()`, `gen_random_uuid()`), a STORED generated column, an identity / serial column**: STORED generated: COPY only → unsafe. Auto-increment column: no concurrent DML → unsafe
- **`ADD COLUMN … NOT NULL` with no default, populated table**: fails on existing rows; add it nullable, fill it, then `NOT NULL`
- **`SET NOT NULL`**: safe: INPLACE rebuild, concurrent DML permitted; needs strict mode, fails on NULLs, so backfill first
- **B-tree `CREATE INDEX` / `ADD INDEX`**: **safe**: INPLACE, no rebuild, concurrent DML permitted. Write `ALGORITHM=INPLACE, LOCK=NONE`
- **FULLTEXT / SPATIAL index**: unsafe: no concurrent DML; the first FULLTEXT index rebuilds the table unless `FTS_DOC_ID` exists
- **`UNIQUE` / `PRIMARY KEY` as a constraint**: `ADD PRIMARY KEY`: INPLACE rebuild with DML (strict mode). `DROP PRIMARY KEY` alone: COPY → unsafe
- **`DROP INDEX` / `REINDEX`**: safe
- **`ADD FOREIGN KEY` / `ADD CHECK`**: FK: COPY while `foreign_key_checks` is on → unsafe; INPLACE only with checks off, which verifies no existing row: the anti-join recipe in `/add-migration` § Add FK on a populated table. CHECK: scans every row, no `NOT VALID`
- **`ALTER COLUMN TYPE`**: unsafe (COPY only), except extending a `VARCHAR` within its length-byte class (INPLACE)
- **`RENAME COLUMN` / `RENAME TABLE`, `DROP COLUMN` / `DROP TABLE`**: rename INSTANT from 8.0.28, drop INSTANT from 8.0.29; §4 decides
- **Backfill `UPDATE` / `INSERT … SELECT`**: same; an INPLACE DDL replicates as one statement, so replicas lag by its whole duration
- **`VACUUM FULL`, `CLUSTER`, `SET LOGGED/UNLOGGED`, `CONVERT TO CHARACTER SET`**: `CONVERT TO CHARACTER SET` blocks DML → unsafe

A drop or add of a column is INSTANT only while the table has room for row versions: `SELECT TOTAL_ROW_VERSIONS FROM information_schema.INNODB_TABLES WHERE NAME = '<db>/<table>'`.

gh-ost, pt-online-schema-change or Spirit earn their place for a copy-only change, for a build that must be slowed or paused, or for replica lag; not for an ordinary index.
