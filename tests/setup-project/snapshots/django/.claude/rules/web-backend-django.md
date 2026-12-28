<!-- setup-project:managed start id=web-backend-django.claude.rules.web-backend-django v=1.0.0 track=web-backend-django -->
# Django rules

The rules a diff breaks most. All of them, with their traps: `ai/conventions/web-backend-django.md`.

- Business logic in `services.py`; views and serializers stay thin.
- `select_related` / `prefetch_related` on every relation a list, serializer or template touches.
- Push the predicate into the query; one queryset method for a filter used twice.
- A paged list is ordered down to a unique column.
- `makemigrations --dry-run` before a schema commit. A data migration is named for what it does and reversible.
- NEVER delete a migration once any deployed environment has applied it.
- No sync ORM call in an async view.
- Tests use a real database; mocking the ORM is forbidden.

## Project-specific anchors

(Phase 4.6 anchors paths and base classes here from `.claude/_extracted-codebase.md`.)
<!-- setup-project:managed end -->
