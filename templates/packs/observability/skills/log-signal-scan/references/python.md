# Python loggers (logging, structlog, loguru)

Lint, in a scratch folder: `ruff check --isolated --select G,LOG,TRY400,TRY401,T201`. `TRY400` is class 2, `G001` to `G004` and `T201` class 3; `G201` is style only. `threading.local` loses context under asyncio. Capture: `caplog`, `structlog.testing.capture_logs()`.
