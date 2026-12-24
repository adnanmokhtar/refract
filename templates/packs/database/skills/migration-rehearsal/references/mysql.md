# MySQL and MariaDB commands

`orders` stands for the table.

1. Restore. **Prefer a volume snapshot or `xtrabackup`.** A logical dump rebuilds each table, sets `TOTAL_ROW_VERSIONS` to 0 and removes fragmentation, so an INSTANT change passes here and may be refused in production: read that number in **production** too and report both.
```bash
mysql --defaults-file=... "$REHEARSAL_DB" < /backups/prod-latest.sql    # logical: see the caveat above

```
2. Baseline
```sql
SELECT TABLE_ROWS, DATA_LENGTH, INDEX_LENGTH, DATA_FREE, ROW_FORMAT
  FROM information_schema.TABLES WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='orders';
SELECT NAME, TOTAL_ROW_VERSIONS FROM information_schema.INNODB_TABLES WHERE NAME='<schema>/orders';
SHOW INDEX FROM orders;
SHOW CREATE TABLE orders\G   -- ROW_FORMAT, FULLTEXT keys, ON DELETE CASCADE/SET NULL

```
3. Lock watch. If the `wait/lock/metadata/sql/mdl` instrument is off, the table stays empty: report `UNVERIFIED (mdl instrument disabled)`.
```bash
watch -n 0.5 "mysql -N -e \"
  SELECT OBJECT_NAME, LOCK_TYPE, LOCK_STATUS, OWNER_THREAD_ID
    FROM performance_schema.metadata_locks WHERE OBJECT_NAME='orders';
  SELECT * FROM sys.innodb_lock_waits\G
  SELECT trx_id, trx_started, trx_state, trx_query
    FROM information_schema.INNODB_TRX ORDER BY trx_started;\""

```
4. Method: name the algorithm, so MySQL refuses instead of choosing a slower one in silence. A higher `TOTAL_ROW_VERSIONS` afterwards proves INSTANT.
```sql
SET SESSION lock_wait_timeout = 60;
ALTER TABLE orders ADD COLUMN status VARCHAR(32) NULL, ALGORITHM=INSTANT;
-- refused → the exclusion applies (ROW_FORMAT=COMPRESSED, FULLTEXT index, row-version
--           ceiling ERROR 4092, row-size/column-count limit ERROR 4158); retry INPLACE, then COPY

```
7. Rolling back an instant add uses one more row version. Compare schemas
```bash
mysqldump --no-data --skip-comments --skip-dump-date "$DB" orders > after.sql && diff before.sql after.sql

```
`ADD FOREIGN KEY` copies the table while `foreign_key_checks` is on. `LOCK=NONE` is refused on a table with `ON … CASCADE` or `SET NULL`.
