# Postgres commands

`orders` stands for the table; `$REHEARSAL_DB` is the copy's URL.

1. Restore
```bash
pg_restore --clean --if-exists --no-owner -d "$REHEARSAL_DB" /backups/prod-latest.dump

```
2. Baseline
```bash
psql "$REHEARSAL_DB" -c "SELECT pg_size_pretty(pg_total_relation_size('orders')), (SELECT count(*) FROM orders);"
psql "$REHEARSAL_DB" -c "SELECT indexname FROM pg_indexes WHERE tablename='orders';"

```
3. Lock watch
```bash
watch -n 0.5 "psql \"$REHEARSAL_DB\" -c \"SELECT mode, granted, relation::regclass, pid, now()-query_start AS held FROM pg_locks JOIN pg_stat_activity USING(pid) WHERE relation::regclass::text='orders' ORDER BY held DESC;\""

```
4. Method: a changed file number means the table was rewritten. The plan of record is the notes section of the `ALTER TABLE` manual page.
```bash
psql "$REHEARSAL_DB" -c "SELECT pg_relation_filenode('orders');"   # before and after; a change means the table was rewritten

```
`CREATE INDEX` without `CONCURRENTLY` blocks writes, not reads: an idle copy shows its time, not the harm.
