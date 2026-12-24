# Python: Django ORM, SQLAlchemy

- **Immutability / balance controls (safe):** `CheckConstraint`; a DB trigger in a `RunSQL` migration
- **Mutation shapes (§2 candidates):** `Entry.objects.filter(...).update()/.delete()`, `session.delete(entry)`, `update(Entry)`
- **Idempotent posting (§3):** `UniqueConstraint(fields=[...])`, `get_or_create` inside `atomic()`
