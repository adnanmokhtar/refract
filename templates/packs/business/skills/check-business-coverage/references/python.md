# Python: Django + DRF, FastAPI

- **Forward / inverse shapes:** `ModelViewSet` gives create and destroy unless `http_method_names` or the mixins drop one; `@router.post`
- **Inverse that is not a DELETE (safe):** `@action(detail=True, methods=['post'])` named `cancel`, `revoke`
- **Mail and erasure:** `send_mail`, `EmailMessage(headers=…)`; Django `User.delete()` views
