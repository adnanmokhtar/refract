# data-exposure-scan: Python

- `DEBUG = os.environ.get("DEBUG", "True") == "True"` is on when unset. Flask `debug=True` opens the Werkzeug console: code execution.
- FastAPI serves `/docs`, `/redoc`, `/openapi.json` unless set to `None`. Debug toolbar at `/__debug__`.
- `fields = '__all__'`, `model_to_dict`; use explicit fields, `response_model`.
- Redaction: a `logging.Filter`, a structlog processor, `@sensitive_variables`. Sentry `send_default_pii=True` with no `before_send`.
- `@cache_page` on a view that reads `request.user` without `Vary: Cookie`.
- Compare: `hmac.compare_digest`.
