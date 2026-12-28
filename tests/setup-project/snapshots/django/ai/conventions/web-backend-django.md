<!-- setup-project:managed start id=web-backend-django.ai.conventions.web-backend-django v=1.0.0 track=web-backend-django -->
---
track: web-backend-django
purpose: Stack-specific MUST / MUST-NOT rules for Django projects, with project-anchored RATIONALE.
imported-by: templates/tracks/web-backend-django/pack.md (emitted into ai/conventions/web-backend-django.md).
---

# Conventions: Django

The project's own habits win over every line here.

## Files and URLs

- **MUST** keep apps under `apps/` once there are three or more.
- **MUST** give each app its own `urls.py` with `app_name`, included from the root `urls.py`.
- **MUST** keep business logic in `services.py`; views and serializers stay thin.

## Models

- **MUST** set `created_at` with `auto_now_add=True` and `updated_at` with `auto_now=True`, not `default=timezone.now`.
  - **Trap:** `QuerySet.update()` and `bulk_update()` do not touch `auto_now`: set `updated_at` by hand there.
- **MUST** give every listed or paged queryset a total order that ends in a unique column. `Meta.ordering` on a date alone repeats and
  drops rows between pages.
- **MUST** declare an index in `Meta` even when its migration is written by hand (`AddIndexConcurrently`, `atomic = False`), under the
  same name. One created by bare `RunSQL` is unknown to Django: wrap it in `SeparateDatabaseAndState`, or the next `makemigrations`
  creates it again.
- **MUST** use `UniqueConstraint`, not `unique_together`.

## Migrations

- **MUST** read `makemigrations --dry-run` before committing a schema change.
- **MUST** name a data migration for what it does (`0042_backfill_user_tier.py`); reviewers skip `_auto_`.
- **MUST** give `RunPython` a reverse, or say in the file that it is one way.
- **MUST NOT** delete a migration that any deployed environment has applied.
- **MUST NOT** import a model into a data migration: use `apps.get_model()`. Its custom managers and `save()` are not there.

## Querysets

- **MUST** use `select_related` for foreign keys and `prefetch_related` for many-to-many and reverse ones.
  - **Trap:** `.filter()` or `.order_by()` on a prefetched relation queries again per row: pass a `Prefetch(queryset=…)`.
- **MUST** put a filter used twice in one queryset method (`.active()`).
- **MUST NOT** filter in Python what the query can filter.

## Serializers and views

- **MUST** validate in the serializer or form, and check access in `permission_classes`, not in the view body.
  - **Trap:** object permissions run only through `get_object()`; a list or a hand-written lookup must scope its queryset.
- **MUST NOT** read the request in a serializer's `__init__`: take `self.context.get("request")` where it is used.

## Async (when detected)

- **MUST** serve async views under ASGI. One sync-only middleware puts every request back on a thread.
- **MUST NOT** call the sync ORM from an async view: it raises `SynchronousOnlyOperation`. Use the `a…` methods (`aget`, `acreate`,
  `async for`); keep `sync_to_async` for a block that needs `transaction.atomic()`, which has no async form.

## Settings

- **MUST** take secrets from the environment, read them in settings only, and use `django.conf.settings` everywhere else.
- **MUST** split settings per environment once one override exists.

## Testing

- **MUST** use `pytest-django` where the project uses pytest, with `@pytest.mark.django_db`.
- **MUST** use a transactional test (`TransactionTestCase`, `django_db(transaction=True)`) for locks and concurrency;
  `captureOnCommitCallbacks` is enough for `on_commit`.
- **MUST NOT** mock the ORM.

## Project-specific anchors

(Phase 4.6 writes the project's real paths, base classes and offending call sites here, by file:line.)
<!-- setup-project:managed end -->
