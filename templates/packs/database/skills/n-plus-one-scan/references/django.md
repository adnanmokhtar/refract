# Django, DRF

Checked on 2026-10-02 against the versions named; read the installed one first. Server, pooler and linter facts: `engines.md`.

- **Per element:** DRF never optimises a serializer's queryset: nested `many=True`, `source='a.b'` and `SerializerMethodField` each query per row. Django 6.1: `qs.fetch_mode(models.FETCH_PEERS)` batches, `FETCH_RAISE` raises. Detector: django-zeal (nplusone is abandoned). Counter: `CaptureQueriesContext`, `django_assert_num_queries`; savepoints count.
- **Limit:** a DRF list view with no `pagination_class` and no `DEFAULT_PAGINATION_CLASS` returns everything.
- **Search:** `__iexact` and `__icontains` ignore case, so a plain B-tree serves neither: index the expression in the query log.
- **Indexes:** a `ForeignKey` gets one unless `db_index=False`. Real DDL: `manage.py sqlmigrate <app> <n>`.
- **Constraints, types:** `db_constraint=False` drops the foreign key. `USE_TZ = False` writes naive times in `TIME_ZONE`. The soft-delete manager is passed by `_base_manager` and `raw()`.
- **Transactions:** `ATOMIC_REQUESTS = True` wraps every view, its network calls too. `get_or_create` inside `atomic()` opens a savepoint. After commit: `transaction.on_commit`.
- **Connections:** one per thread; `CONN_MAX_AGE` 0 = a new one per request. The psycopg pool (`OPTIONS: {"pool": …}`, 5.1+) needs it at 0. Limits: `OPTIONS: {"options": "-c statement_timeout=…"}`; validation: `CONN_HEALTH_CHECKS`.
- **Migrations:** atomic on Postgres and SQLite; concurrent index: `atomic = False` with `AddIndexConcurrently`. Linter: `python manage.py lintmigrations --git-commit-id <base> --warnings-as-errors` (django-migration-linter 6.0.0), or `sqlmigrate … | squawk --stdin-filepath <file>` without `--assume-in-transaction` (sqlmigrate prints BEGIN and COMMIT).
