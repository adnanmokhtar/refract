# Python loggers (logging, structlog, loguru)

Lint, in a scratch folder: `ruff check --isolated --select G,LOG,TRY400,TRY401,T201`. `TRY400` is class 2 (`error` in an except),
`G001` to `G004` and `T201` are class 3. `G201` (`exc_info=True`) is style only: it equals `logger.exception`.

Safe: `structlog.contextvars.merge_contextvars` in the processors. `threading.local` loses context under asyncio.
Capture: `caplog`, `structlog.testing.capture_logs()`.
