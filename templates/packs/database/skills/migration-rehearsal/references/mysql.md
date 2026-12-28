# MySQL and MariaDB commands

`orders` stands for the table. Numbers are the steps of the skill.

1. Restore. **Prefer a volume snapshot or `xtrabackup`.** A logical dump rebuilds each table, sets `TOTAL_ROW_VERSIONS` to 0 and removes fragmentation, so an INSTANT change passes here and may be refused in production: read that number in **production** too and report both.
2. Baseline: `SELECT NAME, TOTAL_ROW_VERSIONS FROM information_schema.INNODB_TABLES WHERE NAME='<schema>/orders';` and `SHOW CREATE TABLE orders\G` (row format, FULLTEXT keys, `ON DELETE CASCADE` or `SET NULL`), beside the sizes in `information_schema.TABLES`.
3. Lock watch: `performance_schema.metadata_locks` for the table, `sys.innodb_lock_waits`, `INNODB_TRX` by `trx_started`. If the `wait/lock/metadata/sql/mdl` instrument is off, the first stays empty: report `UNVERIFIED (mdl instrument disabled)`.
4. Method: name the algorithm, so MySQL refuses instead of choosing a slower one in silence. A higher `TOTAL_ROW_VERSIONS` afterwards proves INSTANT.

```sql
SET SESSION lock_wait_timeout = 60;
ALTER TABLE orders ADD COLUMN status VARCHAR(32) NULL, ALGORITHM=INSTANT;
-- refused → the exclusion applies (ROW_FORMAT=COMPRESSED, FULLTEXT index, row-version
--           ceiling ERROR 4092, row-size/column-count limit ERROR 4158); retry INPLACE, then COPY
```

7. Rolling back an instant add uses one more row version. Compare schemas with `mysqldump --no-data --skip-comments --skip-dump-date`.
