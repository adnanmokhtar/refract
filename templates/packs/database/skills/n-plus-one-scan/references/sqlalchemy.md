# SQLAlchemy, Alembic

Checked on 2026-10-02 against the versions named; read the installed one first. Server, pooler and linter facts: `engines.md`.

- **Per element:** `relationship()` loads lazily by default. `raiseload('*')` or `lazy="raise"` proves it, except during flush. A joined collection needs `.unique()`. Counter: the `before_cursor_execute` event.
- **Indexes:** none for a foreign key. Real DDL: `alembic upgrade head --sql`.
- **Constraints, types:** `DateTime` has no zone: `timestamptz` needs `DateTime(timezone=True)`. `metadata.create_all()` at boot bypasses migrations.
- **Transactions:** `version_id_col` raises `StaleDataError`; `begin_nested()` is a savepoint.
- **Connections:** `pool_size` 5 + `max_overflow` 10; `pool_timeout` 30 s; `pool_pre_ping` off; `pool_recycle` −1 (never). Behind an external pooler: `NullPool`. After a fork: `engine.dispose(close=False)`. Limits: `connect_args` `options='-c statement_timeout=…'`.
- **Migrations:** the wrapping is in `env.py`. Concurrent index: `with op.get_context().autocommit_block():` with `postgresql_concurrently=True`; it commits the work before it, so pair it with `transaction_per_migration = True`. Autogenerate writes a rename as drop + add. Linter: `alembic upgrade <from>:<to> --sql | squawk`.
