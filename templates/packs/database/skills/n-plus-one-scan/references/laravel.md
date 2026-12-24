# Laravel: the facts that change a database verdict

Versions are the ones each fact was checked on; read the installed version first.

## Per-element queries
- Per-element shape (the finding): `$m->rel` in `foreach` / Blade `@foreach`; `->rel()->count()` per row
- Fix primitive: `with()`, `load()`, `loadMissing()`, `withCount()`
- Lazy-load-raise / bulk runtime oracle: `Model::preventLazyLoading()` (fires only for results of more than one row); `automaticallyEagerLoadRelationships()` hides N+1 from detectors
- Query counter for the proof test: `$this->expectsDatabaseQueryCount(n)`; `DB::getQueryLog()`

## Query shape
- Read with no cap (§1): `::all()`, `->get()`
- Cap + keyset primitive (§1, §2, §8): `->cursorPaginate()` (keyset; it needs a unique, non-null ordering), `->simplePaginate()` (OFFSET, no count), `->paginate()` (OFFSET + count); `chunkById` / `lazyById` in jobs
- Projection (§3): `->select([…])`
- Index-servable search (§4): `where('name', 'like', "%{$q}%")`
- Existence (§6): `->exists()`, not `->count() > 0`. `paginate()` counts every matching row first (Laravel docs, *Pagination*)

## Indexes
- Indexes declared in: `->index()`, `$table->index([...])`
- FK index created for you?: Postgres: no. `foreignId()->constrained()` names no index (Laravel 12.x migrations docs, read 2026-10-02)
- Dump the DDL the ORM really emits: `php artisan schema:dump`

## Constraints and types
- DB FK switched off by: `foreignId()` with no `->constrained()`
- Default type of a timestamp (Postgres): `->timestamp()` makes a `TIMESTAMP` (on MySQL it ends in 2038); `->timestampTz()` adds the zone (Laravel 12.x docs, read 2026-10-02)
- Soft-delete scope · its escapes: `SoftDeletes` · `withTrashed()`, `DB::table`
- Auto-sync switch (§8): `migrate:fresh`, `db:wipe`

## Transactions
- Open · the handle every statement must use (§2): `DB::transaction(fn, $attempts)`: the second argument retries on deadlock
- After-commit hook (§1 fix): `DB::afterCommit()`, `->afterCommit()` on jobs and events
- Isolation · retry signal (§4): `$attempts`, or catch the driver code
- Row lock · skip locked (§3, §5): `lockForUpdate()`, `->lock('for update skip locked')`
- Savepoint source (§10): a nested `DB::transaction`

## Connections
- Pool max knob · default when unset: one connection per PHP-FPM child: `pm.max_children` × pods
- Statement / lock timeout knob: role level
- Replica routing: `read` / `write` hosts + `'sticky' => true`

## Migration runner
- Wraps by default: `$withinTransaction = true` where the grammar supports schema transactions
- Opt-out for a non-transactional statement: `public $withinTransaction = false;`
- Read from (2026-10-02): framework 13.x source

## Migration linter
- Files: `database/migrations/*.php`
- Linter + command: none found → the grep and read lanes

## Drift tool
- Generate: `php artisan make:migration <slug>`
