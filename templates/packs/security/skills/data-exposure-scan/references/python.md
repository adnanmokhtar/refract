# data-exposure-scan: Python

- **Error handler.** Django `handler500`, DRF `EXCEPTION_HANDLER`; FastAPI `@app.exception_handler`; Flask `@app.errorhandler`. `return jsonify(error=str(e)), 500` is the leak.
- **Debug.** `DEBUG = os.environ.get("DEBUG", "True") == "True"`; `FastAPI(debug=True)`; Flask `debug=True` opens the Werkzeug console: code execution.
- **Docs.** FastAPI serves `/docs`, `/redoc`, `/openapi.json` unless set to `None`. Debug toolbar at `/__debug__`.
- **Over-returning.** `fields = '__all__'`, `model_to_dict`; use explicit fields, `write_only`, `response_model`.
- **Redaction.** A `logging.Filter`, a structlog processor, `@sensitive_variables`. Sentry `send_default_pii=True` with no `before_send`.
- **Caching.** `@cache_page` on a view that reads `request.user` without `Vary: Cookie`.
- **Served folders.** `STATIC_ROOT`, `STATICFILES_DIRS`, `MEDIA_ROOT`, `StaticFiles(directory=…)`, `static_folder`.
- **Compare.** `hmac.compare_digest`, Django `constant_time_compare`.
