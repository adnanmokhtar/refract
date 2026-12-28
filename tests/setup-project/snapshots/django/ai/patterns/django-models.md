<!-- setup-project:managed start id=web-backend-django.ai.patterns.django-models v=1.0.0 track=web-backend-django -->
---
name: models
description: "Pattern: Django models"
kind: ai-pattern
---

# Pattern: Django models

- `created_at` with `auto_now_add=True`, `updated_at` with `auto_now=True`; `update()` and `bulk_update()` skip the second.
- One queryset method per repeated predicate (`.active()`), exposed with `Manager.from_queryset()` so that it chains.
- A default manager that hides rows also hides them from admin and `dumpdata`; keep a plain `objects` first and name the filtered one.
- Composite indexes and `UniqueConstraint(fields=[…], name="…")` in `Meta`. With soft delete the constraint needs a
  `condition=Q(deleted_at__isnull=True)`.
- Rename an `_auto_` data migration to what it does.

## Project-specific anchors

(Phase 4.6 lists the project's real base model and managers by file:line.)
<!-- setup-project:managed end -->
