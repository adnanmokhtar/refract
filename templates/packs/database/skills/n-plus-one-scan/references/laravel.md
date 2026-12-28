# Laravel

Checked on 2026-10-02 against the versions named; read the installed one first. Server, pooler and linter facts: `engines.md`.

- **Per element:** `Model::preventLazyLoading()` fires only for results of more than one row. `automaticallyEagerLoadRelationships()` hides N+1 from detectors. Counter: `$this->expectsDatabaseQueryCount(n)`.
- **Limit:** `paginate()` is OFFSET with a count, `simplePaginate()` OFFSET without; `cursorPaginate()` is keyset and needs a unique, non-null order. In jobs: `chunkById`, `lazyById`; `chunk` skips rows when the loop changes the filtered column.
- **Indexes:** none on Postgres: `foreignId()->constrained()` makes the foreign key only. Real DDL: `php artisan schema:dump`.
- **Constraints, types:** `foreignId()` without `->constrained()` makes no foreign key. `->timestamp()` has no zone, and ends in 2038 on MySQL; `->timestampTz()` adds the zone. `SoftDeletes` is passed by `withTrashed()` and `DB::table`. Dangerous: `migrate:fresh`, `db:wipe`.
- **Transactions:** `DB::transaction(fn, $attempts)` retries a deadlock only when told how many times. After commit: `DB::afterCommit()`, and `->afterCommit()` on a job or event. A nested one is a savepoint.
- **Connections:** one per PHP-FPM child: `pm.max_children` × pods. With `read` and `write` hosts, `'sticky' => true` keeps a request's reads on the writer after its own write.
- **Migrations:** wrapped where the engine allows; opt out with `public $withinTransaction = false;`. No linter found: grep, then read.
