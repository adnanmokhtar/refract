# MySQL / MariaDB reference

MySQL 8.0 and 8.4 LTS, InnoDB only. MariaDB 11 is another engine for online DDL: read its own pages.

- `TIMESTAMP` converts by the session's zone and ends in 2038; `DATETIME(6)` stores what it is given, so the application writes UTC.
- CHECK is enforced from 8.0.16; before, it is parsed and ignored. There is no `NOT VALID`.
- InnoDB **creates** the index a foreign key needs if none exists: read `SHOW INDEX` before calling one missing.
- No partial and no `INCLUDE` indexes; expression indexes from 8.0.13; `JSON` is indexed through a generated column.
- `EXPLAIN ANALYZE` from 8.0.18, tree output only.
- **Default isolation is REPEATABLE READ**, with gap locks: `ai/patterns/transaction-isolation.md`.
- 8.4 turns the old password plugin off: very old clients cannot log in.
- What each `ALTER` locks: the `migration-safety` skill's `references/mysql-ddl.md`.
