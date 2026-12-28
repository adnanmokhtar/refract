# Rails

Checked on 2026-10-02 against the versions named; read the installed one first. Server, pooler and linter facts: `engines.md`.

- **Per element:** `strict_loading_by_default` with `action_on_strict_loading_violation = :raise`. Bullet misses a finder in a loop, Prosopite does not. Counter: `assert_queries_count` (7.2+).
- **Limit:** `find_each` and `in_batches` order by primary key, whatever order the scope asked for. `.size` counts in SQL only when the relation is not loaded.
- **Indexes:** `t.references` and `add_reference` create one unless `index: false`; a bare `t.bigint :x_id` with `add_foreign_key` does not.
- **Constraints, types:** `belongs_to` alone makes no foreign key. `t.datetime` is `timestamp without time zone` on Postgres unless `PostgreSQLAdapter.datetime_type = :timestamptz`. `unscoped` passes the soft-delete scope. `db:schema:load` in a deploy step recreates the tables empty.
- **Transactions:** a nested `transaction` joins the outer one unless `requires_new: true` (a savepoint). Whether a job is enqueued after commit is a setting that changed across 7.2 to 8.2: read the version. `lock_version` raises `StaleObjectError`.
- **Connections:** `pool:` against Puma's `threads`, per process. `checkout_timeout`; `variables: { statement_timeout: … }`. Automatic role switching sends reads to the replica after a delay.
- **Migrations:** each in a transaction; concurrent index: `disable_ddl_transaction!` with `algorithm: :concurrently`. strong_migrations 2.8.0 and online_migrations 0.36.1 raise at `db:migrate` on a scratch database; they miss backfills, and `execute` always needs `safety_assured`.
