<!-- setup-project:managed start id=web-backend-django.ai.patterns.django-views v=1.0.0 track=web-backend-django -->
---
name: views
description: "Pattern: Django views"
kind: ai-pattern
---

# Pattern: Django views

| View kind | Use when |
|---|---|
| `ModelViewSet` (DRF) | full CRUD on one model; for less, compose the mixins, or it exposes a `DELETE` nobody asked for |
| `GenericAPIView` (DRF) | a custom shape over a queryset |
| `APIView` (DRF) | no queryset: orchestration, fan-out |
| Class-based view | HTML forms and templates that share mixins |
| Function-based view | a one-off endpoint |

- Business logic goes in `services.py`; access goes in `permission_classes`.
- Scope the rows in `get_queryset()`, not in the class attribute: the request is not there yet.

## Project-specific anchors

(Phase 4.6 cites the project's real viewset base and service layer.)
<!-- setup-project:managed end -->
