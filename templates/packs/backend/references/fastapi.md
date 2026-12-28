# FastAPI

What pydantic converts and what FastAPI answers by default: `references/python.md` of each detector.

- **`def` or `async def`**: a sync client (`requests`, a sync SQLAlchemy session) or CPU work inside `async def` stops the whole event loop. A plain `def` route runs in a thread pool of 40, shared by all.
- **`response_model`**, or a return annotation, on every route: it is the projection. An ORM object needs `ConfigDict(from_attributes=True)`; a lazy relation then loads during serialization, and fails on an async session.
- **Dependencies with `yield`**: from 0.106 to 0.117 the code after `yield` ran before the response was sent, so a `StreamingResponse` lost its session. From 0.118 it runs after; `Depends(scope="function")` (0.121) restores the early close.
- A dependency is cached within one request; auth goes on the router (`dependencies=[…]`), so a new route cannot forget it.
- pydantic 1 to 2: `.dict()` is `.model_dump()`, `Config` is `model_config`, `@validator` is `@field_validator`, and `Optional[X]` with no default is now required.
- **Errors**: handlers for `RequestValidationError`, Starlette's `HTTPException`, your domain error and `Exception` are four registrations, and a mounted sub-app needs its own.
- `BackgroundTasks` run in the process after the response: no status, no retry, lost on restart. Tracked work goes to Celery, arq or Dramatiq.
- `slowapi` counts in memory per worker until it has a Redis `storage_uri`.
- **Paging**: `limit: int = Query(20, ge=1, le=100)`; keyset is `.where(tuple_(M.created_at, M.id) < (c, i))` with the same two columns in `order_by`.
- **Streaming**: `StreamingResponse(gen(), media_type="application/x-ndjson")`; a generator that waits long checks `await request.is_disconnected()`.
- **Routes and spec**: `app.openapi()` from a script, with no server running; `app.routes` lists also what the spec hides (`include_in_schema=False`).
