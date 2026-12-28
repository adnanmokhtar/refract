# Postgres commands

`orders` stands for the table; `$REHEARSAL_DB` is the copy's URL. Numbers are the steps of the skill.

3. Lock watch:

```bash
watch -n 0.5 "psql \"$REHEARSAL_DB\" -c \"SELECT mode, granted, relation::regclass, pid, now()-query_start AS held FROM pg_locks JOIN pg_stat_activity USING(pid) WHERE relation::regclass::text='orders' ORDER BY held DESC;\""
```

4. Method: `SELECT pg_relation_filenode('orders');` before and after. A changed number means the table was rewritten.

`CREATE INDEX` without `CONCURRENTLY` blocks writes, not reads: an idle copy shows its time, not the harm.
