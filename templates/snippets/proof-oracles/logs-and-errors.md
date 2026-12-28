# Proof oracles: observability, logs and error tracking

Read [`../proof-oracles.md`](../proof-oracles.md) first: the rules every proof follows.

Drive the failure through the real entry point (or the real rule evaluation) and assert on the signal that is **emitted**. Tier **T** is a tool exit, **U** a test with capture, **L** a live backend, **S** a static trace. No reachable backend: `NO-DATA(<source>)`, never PASS.

- Read the Prometheus, Alertmanager, logger and SDK majors from files; a promtool test runs on the server's own major.
- Every metric, label or log field a test names exists in the repo inventory or a live series. A mocked series proves nothing.
- Tools run on copies in `${TMPDIR}`: `mimirtool rules lint` without `-n`, `lokitool rules lint` without `--dry-run` and `dashboard-linter lint --fix` rewrite in place.
- A fix that touches a logger, serializer or sink re-runs the redaction canary (`data-exposure-scan` § 6).

Settled questions: [`../precedents/observability.md`](../precedents/observability.md).

## Oracles

- **Captured log** (V189–V193): the line the failure emits, captured from the logger's real destination and parsed, carries the error type, message and a stack frame, at the expected level, with the request and trace ids

## Captured log

Drive the failure through the real entry point, capture the logger's **own destination**, parse each line and assert on the emitted
fields. A spy on the call arguments proves what was passed, not what was written; use one only for a façade with no destination of
its own (the Nest `ConsoleLogger`).

| Stack | Capture | What tells an LG-02 line apart |
|---|---|---|
| **pino + Fastify 5** | `pino({ level: 'info' }, { write })`, passed as `loggerInstance` (Fastify 5; [K?: read the installed major]) | `err.type` and `err.stack` on the level-50 line |
| **nestjs-pino** | `LoggerModule.forRoot({ pinoHttp: [{ level: 'info' }, stream] })`, then `app.useLogger(app.get(Logger))` | the same; run `error(msg, err)`, `error(err)` and `error(msg, err.stack)` once each to settle what the installed version emits [K?] |
| **Nest `ConsoleLogger`** | a subclass recording `error(...)`, through `app.useLogger` | the stack string is the second argument (precedents § 38), or the JSON line under `json: true` carries it [K?] |
| **winston 3** | a `Stream` transport on the app's own logger, its `format` kept | `stack`; without `format.errors({ stack: true })` the line is `{"level":"error"}` |
| **Python logging / structlog** | `caplog`; `structlog.testing.capture_logs()` | `exc_info` (or `exc_text`); structlog `exc_info` / `exception` |
| **Go slog / zap** | a JSON handler on a buffer; `zaptest/observer` | the `error` field is the error value, not a `%v` string |
| **Logback** | a `ListAppender` on the class's logger | `getThrowableProxy()` is not null |
| **.NET** | `FakeLogger<T>` (`Microsoft.Extensions.Diagnostics.Testing`) | `LatestRecord.Exception` is not null, level `Error` |

- **Level (V192):** a 404, a validation failure and a 500 through one entry point: the first two at ≤ warn, the 500 at error and **once** per request (`THR-LOG-LEVEL`).
- **Correlation (V193):** two concurrent requests and one job they enqueue: every line carries its own request id, the two differ, the job's lines carry the originating id or `trace_id`, and the log `trace_id` equals the exporter's traceId.
- **Volume (V192, V201):** bytes per request against the budget; lines per probe hit, expected 0.

## Tracker test transport

Initialise the SDK with a `beforeSend` / `before_send` that records the event and drops it, or its own test transport. Assert that
the event carries `release` and `environment` (V202), that an unhandled rejection raised in a spawned child of the real process type
(API, worker, cron) reaches it, and that a boundary handler mapping to 500 sends one. Symbolication (ET-03) is L-tier: one event in
the backend shows resolved frames; without a backend the row is `NO-DATA(tracker)` with the upload written out (`sentry-cli sourcemaps
inject <dist> && sentry-cli sourcemaps upload --release <release> <dist>`; sentry-cli 3.x has no `sourcemaps explain`, precedents § 49).

## Class variants

### V189. Error object or stack lost: captured log (`log-signal-scan` §2)

- pino `error(msg, err)`, `{ error: err }` with no `error` serializer, and any string made of the error; winston with no `format.errors`; Nest `error(err)` vs `error(msg, err.stack)` (precedents § 38 is the control)
- Python `logger.error(str(e))`, structlog `error=str(e)`, a loguru f-string; Go `%v`, `errors.New(err.Error())`, `zap.String("err", err.Error())`, logrus `WithField`
- Java `getMessage()`, a cause-less rethrow; C# `ex.Message`, `throw ex;`; Ruby stdlib `logger.error(e)`; PHP `['error' => …]` instead of `['exception' => $e]`
- every logger factory and wrapper the repo has, not the one call site
- pass: the captured line carries the error type and a stack frame at error level on every variant; the healthy path logs nothing at error

### V190. Handled failure invisible: fault injection (`log-signal-scan` §1)

- **Proof**: a handled failure (a dependency error, a timeout, a fallback taken) produces a log at ≥ warn, **or** a counter +1, **or** a span `exception` event
- a default or empty return, a retry, a fallback to a cache; a debug- or trace-only log; `contextlib.suppress`; `.catch(() => fallback)`; a Go `if err != nil { return def }`
- payment, auth and consumer paths first; CQ's V74 owns the *dropped* variant
- pass: the injected fault yields one of the three signals; the degrade stays the documented behaviour

### V191. Unstructured or stdout logging in production: linter + stable template (`log-signal-scan` §3)

- data interpolated into the message, in any form; a bare print (`console.*`, `System.out`, `fmt.Print`) in server roots; an odd key-value count; zerolog with no `Msg` / `Send`, which emits nothing
- a Nest bootstrap with no `useLogger` / `bufferLogs`; `pino-pretty` with no environment guard
- pass: the linter rule at error is clean, and two calls with different data emit the same message template with the data in fields

### V192. Level misuse and volume: captured log (`log-signal-scan` §4–§5)

- an error logged at info or debug inside a catch; a 4xx or validation failure at error; log-and-rethrow at every layer; pino-http / nestjs-pino with no `customLogLevel`
- debug in a production-loaded config: read which file production loads (precedents § 30)
- a full payload serialized into a log call; a log call inside a request-path loop
- pass: 404 and validation at ≤ warn, 500 at error, one log per error per request, bytes per request within budget

### V193. Correlation: two concurrent requests + one async hop (`log-signal-scan` §6–§8)

- a request id present **and** unique across replicas (pino-http's default is a per-process counter, precedents § 52); an upstream id honoured
- every logger bound to context: handlers, services, background jobs, queue consumers, cron; MDC cleared after the request and propagated to `@Async` and executors; `threading.local` under asyncio
- `trace_id` / `span_id` injected under the snake_case names (`instrumentation-pino` / `-winston`, `OTEL_PYTHON_LOG_CORRELATION`, the otelslog bridge, the Java agent)
- pass: every captured line carries its own request id, the job's lines carry the originating id, and the log `trace_id` equals the exporter's traceId

### V202. Error tracking: tracker test transport (`error-tracking-scan` §1–§4)

- every SDK init (server, worker, browser, mobile) has `release` and `environment`, in code or in the deploy env; the build's release name equals the SDK's
- source maps uploaded with debug IDs and not served publicly (`hidden` + delete after upload; serving them is security `xss-scan` § 13)
- process hooks in every process type; every boundary handler that maps to 500 captures or logs
- pass: the transport receives an event carrying both fields, the unhandled rejection reaches it, and one backend event shows resolved frames (L, else `NO-DATA(tracker)`)
