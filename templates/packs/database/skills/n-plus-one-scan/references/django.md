# Django, DRF: the facts that change a database verdict

Versions are the ones each fact was checked on; read the installed version first.

## Per-element queries
- Per-element shape (the finding): FK or reverse access per element in a view, a template `{% for %}` or a serializer (`SerializerMethodField`, nested `many=True`, `source='a.b'`) over a queryset nobody optimised: DRF does not optimise querysets; `.count()` / `.exists()` per row
- Fix primitive: `select_related` (FK, 1:1), `prefetch_related` / `Prefetch` (M2M, reverse FK), `annotate(Count(…))`; Django 6.1 `qs.fetch_mode(models.FETCH_PEERS)`
- Lazy-load-raise / bulk runtime oracle: Django 6.1 `FETCH_RAISE`; django-zeal (nplusone is abandoned)
- Query counter for the proof test: `CaptureQueriesContext`; pytest-django `django_assert_num_queries` (savepoints count)

## Query shape
- Read with no cap (§1): `.all()` / `.filter()` returned unsliced; a DRF list view with no `pagination_class` and no `DEFAULT_PAGINATION_CLASS`
- Cap + keyset primitive (§1, §2, §8): `qs[:n]`, `CursorPagination`; `.iterator(chunk_size=…)` in jobs
- Projection (§3): `.only()`, `.values()`, `.defer()`
- Index-servable search (§4): `__icontains` / `__iexact` match case-insensitively, so a plain B-tree cannot serve them: index the expression the backend emits (query log)
- Existence (§6): `.exists()`, not `.count() > 0`; `len(qs)` loads every row

## Indexes
- Indexes declared in: `Meta.indexes`, `db_index=True`
- FK index created for you?: **Yes**: "A database index is automatically created on the `ForeignKey`" unless `db_index=False` (Django docs, read 2026-10-02)
- Dump the DDL the ORM really emits: `manage.py sqlmigrate <app> <n>`

## Constraints and types
- DB FK switched off by: `db_constraint=False`
- Default type of a timestamp (Postgres): read `sqlmigrate`; with `USE_TZ = False` values are naive and the connection `timezone` follows `TIME_ZONE` (databases docs, read 2026-10-02)
- Soft-delete scope · its escapes: custom manager · `all_objects`, `_base_manager`, `raw()`
- Auto-sync switch (§8): none in normal use (`migrate` only); `migrate --run-syncdb`

## Transactions
- Open · the handle every statement must use (§2): `transaction.atomic()`; `ATOMIC_REQUESTS = True` wraps every view
- After-commit hook (§1 fix): `transaction.on_commit(fn)`
- Isolation · retry signal (§4): `OPTIONS` isolation; catch the driver's `40001`
- Row lock · skip locked (§3, §5): `select_for_update(skip_locked=True)` inside `atomic()`
- Savepoint source (§10): nested `atomic()`, and `get_or_create` inside one

## Connections
- Pool max knob · default when unset: one connection per thread; `CONN_MAX_AGE` · 0 = a new connection per request; psycopg pool `OPTIONS: {"pool": …}` (5.1+, needs `CONN_MAX_AGE = 0`)
- Acquire timeout · default: pool `timeout`
- Statement / lock timeout knob: `OPTIONS: {"options": "-c statement_timeout=…"}`; role level
- Lifetime, validation: `CONN_HEALTH_CHECKS`
- Replica routing: a router's `db_for_read`

## Migration runner
- Wraps by default: `atomic = True` on Postgres and SQLite
- Opt-out for a non-transactional statement: `atomic = False` + `AddIndexConcurrently`
- Read from (2026-10-02): docs 6.1

## Migration linter
- Files: `<app>/migrations/*.py`
- Linter + command: `python manage.py lintmigrations --git-commit-id <base> --warnings-as-errors` (django-migration-linter 6.0.0); `python manage.py sqlmigrate <app> <n> | squawk --stdin-filepath <app>/<n>.sql` (no `--assume-in-transaction`: sqlmigrate prints BEGIN/COMMIT)
- Blind to: `ALTER_COLUMN` on compatible alters; a correct drop still needs an ignore

## Drift tool
- Generate: `python manage.py makemigrations`
