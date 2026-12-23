# Python tracing

- `opentelemetry-instrument`, or a provider in code. Under gunicorn with `preload_app` build it in `post_fork`:
  `BatchSpanProcessor` does not survive a fork.
- One instrumentor per client (requests, httpx, aiohttp, celery, kafka, pika, botocore, threading). Celery needs it in the producer and in the worker.
- Thread pools and `run_in_executor` need `copy_context().run` or `ThreadingInstrumentor`. `asyncio.to_thread` copies by itself.
- `start_as_current_span` records the exception, sets ERROR and ends. `start_span` outside `with` does not.
- dd-trace-py 3 ignores `DD_TRACE_SAMPLE_RATE`; it reads `DD_TRACE_SAMPLING_RULES`.
