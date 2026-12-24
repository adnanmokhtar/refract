# Python: what answers when nothing handles the error

**DRF.** The handler is `REST_FRAMEWORK['EXCEPTION_HANDLER']`. The default covers `APIException` and its children, `Http404` and `PermissionDenied`, each in its own body: a field map for validation, `{"detail": …}` for the rest. Everything else (`IntegrityError`, a model's `DoesNotExist`, Django's `ValidationError` from `full_clean`, `KeyError`) becomes an HTML 500. `get_object_or_404` clears a missing row. A plain Django view gets none of this: even an `APIException` is a 500 there.
**FastAPI / Starlette.** An unhandled error is a `text/plain` 500. Validation and broken JSON are 422. Handlers are registered per class: `Exception`, `RequestValidationError` and Starlette's `HTTPException` are three, and every app or mounted sub-app needs its own. With none, a client sees `{"detail": …}` in one place and plain text in another.
**Flask.** Default error pages are HTML. `errorhandler(Exception)` alone turns 404 and 405 into its own status, unless it passes `HTTPException` through.
**An upstream's status.** `raise_for_status()` in `requests` or `httpx`, not caught, is a 500; copying `e.response.status_code` into our answer passes the provider's 401 on.
**Django.** 404 and 500 are HTML; `handler404` and `handler500` replace them.

ORM classes: **Django** `DoesNotExist`, `MultipleObjectsReturned`, `IntegrityError`, `ValidationError`. **SQLAlchemy** `NoResultFound`, `MultipleResultsFound`, `IntegrityError`, `StaleDataError`.
