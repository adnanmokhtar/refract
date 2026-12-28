# Python: writes that slip past a guard in the code

- Django `QuerySet.update()`, `bulk_update` and `bulk_create` call neither `save()` nor signals; `QuerySet.delete()` skips the model's own `delete()`.
- SQLAlchemy `session.execute(update(Entry))` runs no mapper event.
- A trigger sits in a `RunSQL` migration, not in the model.
