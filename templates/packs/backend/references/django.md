# Django and Django REST Framework

What DRF accepts, answers and pages by default: `references/python.md` of each detector.

- **Business logic** lives in a service or the model layer, not in a viewset or serializer: a serializer's `create` is not run by the admin, a command or a task.
- `serializer.save(owner=request.user)`: server-side fields go in here, and are `read_only` in the serializer.
- **N+1 hides in serializers**: a nested or `SerializerMethodField` relation needs `select_related` or `prefetch_related` on the view's queryset.
- `USE_TZ` is True by default since 5.0. `transaction.on_commit` for anything a write sets off; with `ATOMIC_REQUESTS` the whole view is one transaction, outside calls included.
- `QuerySet.update()`, `bulk_create` and `bulk_update` send no signals and skip `save()`; the two updates leave `auto_now` fields old.
- The ORM's async methods (`aget`, `acreate`) do not cover transactions: wrap an `atomic()` block in `sync_to_async`.
- A soft-delete manager covers the default manager only; `_base_manager` and related lookups can still see deleted rows.
- **Throttles** count in `CACHES['default']`, which is `LocMemCache` unless set: per process, so the limit multiplies by workers. They send `Retry-After` and no quota headers.
- **Paging**: `CursorPagination` with `ordering = ("-created_at", "-id")`, an index on the same columns, `page_size` and `max_page_size`.
- **Conditional**: `@condition(etag_func=…)` answers 304, and 412 for a stale `If-Match`; a missing `If-Match` it lets through, so 428 is yours.
- **Streaming**: `StreamingHttpResponse` over `queryset.iterator(chunk_size=…)`. Behind a transaction-mode pooler, server-side cursors fail: `DISABLE_SERVER_SIDE_CURSORS`. Each stream holds a WSGI worker.
- **Routes and spec**: `manage.py show_urls` (django-extensions), else read `urls.py`; `manage.py spectacular --file schema.yml` (drf-spectacular).
