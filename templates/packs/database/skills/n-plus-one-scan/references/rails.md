# Rails: the facts that change a database verdict

Versions are the ones each fact was checked on; read the installed version first.

## Per-element queries
- Per-element shape (the finding): association read in `.each`, a view partial or a serializer; `.count` per row; a finder per element
- Fix primitive: `includes` / `preload` / `eager_load`; `counter_cache`
- Lazy-load-raise / bulk runtime oracle: `strict_loading_by_default` + `action_on_strict_loading_violation = :raise`; Prosopite (Bullet misses finder-in-loop)
- Query counter for the proof test: `assert_queries_count` (7.2+); n_plus_one_control `perform_constant_number_of_queries`

## Query shape
- Read with no cap (§1): `Model.all.each`, `where(…).each`
- Cap + keyset primitive (§1, §2, §8): `limit`, `find_each` / `in_batches` (ordered by primary key)
- Projection (§3): `select(:a, :b)`, `pluck`
- Index-servable search (§4): `where("name ILIKE ?", "%#{q}%")` needs trigram
- Existence (§6): `exists?`; `.size` runs a `COUNT` only when the relation is not loaded (Rails API, *Relation#size*)

## Indexes
- Indexes declared in: `add_index`, `t.index`, `db/schema.rb`
- FK index created for you?: **Yes** for `t.references` / `add_reference` ("It also creates an index", Rails guide, read 2026-10-02) unless `index: false`. No for a bare `t.bigint :x_id` plus `add_foreign_key`
- Dump the DDL the ORM really emits: `db/schema.rb` / `structure.sql`

## Constraints and types
- DB FK switched off by: `belongs_to` with no `foreign_key: true` / `add_foreign_key`
- Default type of a timestamp (Postgres): `t.datetime` → `timestamp without time zone` unless `PostgreSQLAdapter.datetime_type = :timestamptz` (Rails API docs, read 2026-10-02)
- Soft-delete scope · its escapes: `default_scope` / discard · `unscoped`
- Auto-sync switch (§8): `db:schema:load` in a deploy step

## Transactions
- Open · the handle every statement must use (§2): `Model.transaction do … end`
- After-commit hook (§1 fix): `after_commit` callbacks; read the version's job enqueue-after-commit setting, which changed across 7.2–8.2
- Isolation · retry signal (§4): `transaction(isolation: :serializable)`; `lock_version` → `StaleObjectError`
- Row lock · skip locked (§3, §5): `lock("FOR UPDATE SKIP LOCKED")`, `with_lock`
- Savepoint source (§10): `transaction(requires_new: true)`

## Connections
- Pool max knob · default when unset: `pool:` in `database.yml` · `RAILS_MAX_THREADS` (template 3) vs Puma `threads`
- Acquire timeout · default: `checkout_timeout`
- Statement / lock timeout knob: `variables: { statement_timeout: … }`
- Lifetime, validation: `idle_timeout`, `reaping_frequency`
- Replica routing: `connects_to`, `connected_to(role: :reading)`, automatic role switching with a delay

## Migration runner
- Wraps by default: each migration
- Opt-out for a non-transactional statement: `disable_ddl_transaction!` + `algorithm: :concurrently`
- Read from (2026-10-02): strong_migrations README

## Migration linter
- Files: `db/migrate/*.rb`
- Linter + command: strong_migrations 2.8.0 / online_migrations 0.36.1 raise at `bin/rails db:migrate` on a scratch DB
- Blind to: backfills (not detected); `execute` always needs `safety_assured`

## Drift tool
- Generate: `rails generate migration <Name>`
