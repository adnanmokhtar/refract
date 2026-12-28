---
track: web-backend-django
emits:
  - path: ai/conventions/web-backend-django.md
    from: conventions.md
    merge: managed-block
  - path: .claude/rules/web-backend-django.md
    from: rules-template.md
    merge: managed-block
  - path: CLAUDE.md
    section: "## Stack: Django"
    section-id: stack-web-backend-django
    from: claude-md-section.md
    merge: managed-section
  - path: ai/patterns/django-views.md
    from: patterns/views.md
    merge: managed-block
  - path: ai/patterns/django-models.md
    from: patterns/models.md
    merge: managed-block
emits-conditional:
  - when: dep.has(djangorestframework)
    path: ai/patterns/drf-serializers.md
    from: patterns/drf-serializers.md
    merge: managed-block
  - when: dep.has(djangorestframework)
    path: ai/patterns/drf-viewsets.md
    from: patterns/drf-viewsets.md
    merge: managed-block
  - when: dep.has(celery)
    path: ai/patterns/celery-tasks.md
    from: patterns/celery-tasks.md
    merge: managed-block
  - when: detected.has-async-views
    path: .claude/rules/django-async-views.md
    from: rules/async-views.md
    merge: managed-block
  - when: detected.has-channels
    path: ai/patterns/django-channels.md
    from: patterns/channels.md
    merge: managed-block
references-existing-pack: templates/packs/backend/references/django.md
---

# Pack contract: web-backend-django

The front matter is the contract; its modes and clauses are explained in `templates/tracks/_loader.md`. The long reference stays in
`templates/packs/backend/references/django.md`. A conditional source that does not exist yet is a recorded gap, not a failure.
