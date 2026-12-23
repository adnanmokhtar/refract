# MySQL / MariaDB reference

> MySQL 8.0 and 8.4 LTS, InnoDB only. MariaDB 11 is another engine for online DDL: read its own pages. Docs: https://dev.mysql.com/doc/refman/8.4/en/ · https://mariadb.com/kb/en/documentation/

- **Types:** `BIGINT UNSIGNED`, or `BINARY(16)` for UUIDs · `DATETIME(6)`, always UTC by the application; `TIMESTAMP` is converted by the session's zone and ends in 2038 · `VARCHAR(n)` with `n` chosen · `DECIMAL(p,s)` for money · `JSON`, indexed through a generated column · changing an `ENUM` can copy the table.
- **Constraints:** CHECK is enforced from 8.0.16. InnoDB **creates** the index a foreign key needs if none exists: read `SHOW INDEX` before calling one missing. No `NOT VALID`.
- **Indexes:** no partial and no `INCLUDE` indexes; expression indexes from 8.0.13. FULLTEXT: `ai/patterns/full-text-search.md`.
- **Online change:** many `ALTER`s are instant or in place, and say so if you ask (`ALGORITHM=`, `LOCK=`). A type change copies the table: gh-ost or pt-online-schema-change. Each statement's class: the `migration-safety` skill's `references/mysql-ddl.md`.
- **See what runs:** `EXPLAIN ANALYZE` from 8.0.18 (tree output only), `events_statements_summary_by_digest`, `sys.schema_unused_indexes`, the slow log.
- **Default isolation is REPEATABLE READ**, with gap locks: `ai/patterns/transaction-isolation.md`.
- **Memory:** `innodb_dedicated_server` sizes the buffer pool from RAM.
- 8.4 turns the old password plugin off: very old clients cannot log in.
