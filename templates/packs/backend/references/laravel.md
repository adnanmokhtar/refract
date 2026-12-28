# Laravel

What it answers, pages and queues by default: `references/ruby-php.md` of each detector. Read the major version: from 11 there is no `Http/Kernel.php`, `Console/Kernel.php` or `RouteServiceProvider`; middleware and exceptions are set in `bootstrap/app.php`, limiters in `AppServiceProvider::boot()`.

- **Input**: a Form Request, then `$request->validated()`. Its `authorize()` must check the record, not return `true`. Route model binding finds a row by id for any caller: scope it (`scopeBindings`, a policy).
- **Mass assignment**: `$guarded = []` with `->all()` lets the client set any column.
- **Output**: a `JsonResource`; a returned model sends every column not in `$hidden`.
- **N+1**: `Model::preventLazyLoading(! app()->isProduction())` turns it into an error in tests.
- **After the commit**: a job or listener started in `DB::transaction` can run before the row is visible: `->afterCommit()`, or `after_commit` on the queue connection.
- `Model::query()->update([...])` and `insert()` fire no model events; `upsert` needs a unique index.
- `env()` returns null outside config files once `config:cache` ran, as it does in production.
- **Limits**: `RateLimiter::for('api', fn ($r) => Limit::perMinute(60)->by($r->user()?->id ?: $r->ip()))`, then `throttle:api`. Without `by()` one bucket serves all. It counts in the default cache store: `file` or `array` is per machine. Headers are the older `X-RateLimit-*`.
- **Queues**: `retry_after` on the connection must be longer than the job's `$timeout`, or it runs twice. `ShouldBeUnique` needs a cache store with locks.
- **Paging**: `cursorPaginate(min($request->integer('per_page', 20), 100))` after `orderBy('created_at')->orderBy('id')`; `paginate()` counts on every page.
- **Conditional**: `cache.headers:etag` middleware answers 304. Writes: `where('version', $expected)->update(…)`; no row changed is 412.
- **Streaming**: `response()->stream`, `streamJson`, `eventStream`, with rows from `cursor()` or `lazyById()`. MySQL's driver still buffers the whole result under `cursor()` unless buffering is off.
- **Routes and spec**: `php artisan route:list --json`; spec from Scramble, Scribe or l5-swagger, when the project has one.
