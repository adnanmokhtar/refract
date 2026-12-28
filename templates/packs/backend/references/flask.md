# Flask

What it answers by default: `edge-error-scan/references/python.md`.

- **`create_app()`**, never a module-level app with its settings: tests and workers need their own. Extensions are made unbound and joined with `init_app`.
- **`async def` views** work since 2.0 but each still holds one WSGI worker for its whole time: it is concurrency inside one request, not more requests. For that, Quart or FastAPI.
- **SQLAlchemy 2**: `db.session.execute(select(M))`; `M.query` is legacy. The session is removed at the end of the app context, not rolled back in the middle: after a caught `IntegrityError`, call `db.session.rollback()` or every later query fails.
- Outside a request (a job, a script) there is no app context: `with app.app_context()`.
- **Errors**: `@app.errorhandler(DomainError)`; a blueprint's own handler never sees a 404 or 405 for an unknown URL. `errorhandler(Exception)` must pass `HTTPException` through.
- `request.get_json()` answers 415 for another content type; `silent=True` turns that into `None`.
- `flask-limiter` stores in `memory://` per process until `storage_uri="redis://…"`; its headers need `RATELIMIT_HEADERS_ENABLED`. Behind a proxy, `ProxyFix` with the exact number of hops, or every caller is one address.
- **Conditional**: `response.set_etag(tag)` then `response.make_conditional(request)` answers 304; `If-Match` on writes is yours.
- **Streaming**: `Response(stream_with_context(gen()), mimetype="application/x-ndjson")`; without the wrapper the generator has no request. A sync worker is held for the whole stream: gevent workers.
- **Paging**: `db.paginate()` is offset plus a count; keyset is `tuple_(M.created_at, M.id) < (c, i)`.
- **Routes and spec**: `flask routes`. No built-in spec: flask-smorest, APIFlask or apispec, when the project has one.
