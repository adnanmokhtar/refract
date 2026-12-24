# Proof oracles: observability, logs and error tracking

Read [`../proof-oracles.md`](../proof-oracles.md) first: the rules every proof follows.

Drive the failure through the real entry point (or the real rule evaluation) and assert on the signal that is **emitted**. Tier **T** is a tool exit, **U** a test with capture, **L** a live backend, **S** a static trace. No reachable backend: `NO-DATA(<source>)`, never PASS.

- Read the Prometheus, Alertmanager, logger and SDK majors from files; a promtool test runs on the server's own major.
- Every metric, label or log field a test names exists in the repo inventory or a live series. A mocked series proves nothing.
- Tools run on copies in `${TMPDIR}`: `mimirtool rules lint` without `-n`, `lokitool rules lint` without `--dry-run` and `dashboard-linter lint --fix` rewrite in place.
- A fix that touches a logger, serializer or sink re-runs the redaction canary (`data-exposure-scan` § 6).

Settled questions: [`../precedents/observability.md`](../precedents/observability.md).

## Oracles

- **Captured log** (V189–V193): The line the failure emits, captured from the logger's real destination and parsed, carries the error type, message and a stack frame, at the expected level, with the request and trace ids

## Captured log

Drive the failure through the real entry point (`fastify.inject`, supertest, a job handler called
with a real job object), capture the logger's own destination, parse each line, and assert on the
emitted fields. A test that spies on the call arguments proves what was passed, not what was
written; use it only for a façade that has no destination of its own (the Nest `ConsoleLogger`).

| Stack | Capture | Assert (fails first on an LG-02 line) |
|---|---|---|
| **pino + Fastify 5** | `const lines = []; const logger = pino({ level: 'info' }, { write: (s) => lines.push(JSON.parse(s)) });` then `Fastify({ loggerInstance: logger })` (Fastify 5 takes a pino instance through `loggerInstance` [K?: read the installed major]) | `const e = lines.find((l) => l.level === 50); expect(e.err.type).toBeDefined(); expect(e.err.stack).toMatch(/\n\s+at /);` |
| **nestjs-pino** | `LoggerModule.forRoot({ pinoHttp: [{ level: 'info' }, stream] })` in the testing module, with `stream` the same `{ write }` collector, then `app.useLogger(app.get(Logger))` | same assertion on the parsed line; run `error(msg, err)`, `error(err)` and `error(msg, err.stack)` once each to settle what the installed version emits [K?] |
| **Nest `ConsoleLogger`** | `class Capture extends ConsoleLogger { calls: unknown[][] = []; error(...a: unknown[]) { this.calls.push(a); } }`, `app.useLogger(capture)` | a call carries the stack string as its second argument (precedents § 38), or a JSON line under `json: true` carries it [K?] |
| **winston 3** | a `new winston.transports.Stream({ stream })` transport on the app's own logger (keep its `format`) | the parsed line has `stack`; without `format.errors({ stack: true })` it is `{"level":"error"}` |
| **Python logging / structlog** | pytest `caplog`; `structlog.testing.capture_logs()` | `caplog.records[-1].exc_info is not None` (or `exc_text`); the structlog entry carries `exc_info` / `exception` |
| **Go slog / zap** | `slog.New(slog.NewJSONHandler(&buf, nil))` then decode `buf`; `core, logs := observer.New(zap.ErrorLevel)` (`zaptest/observer`) | the `error` field is the error value, not a `%v` string with the context stripped; for zap, `logs.All()[0].ContextMap()["error"]` is present |
| **Logback** | `ListAppender<ILoggingEvent> app = new ListAppender<>(); app.start();` added to the class's `ch.qos.logback.classic.Logger` | `app.list.get(0).getThrowableProxy()` is not null |
| **.NET** | `FakeLogger<T>` (`Microsoft.Extensions.Diagnostics.Testing`) | `logger.Collector.LatestRecord.Exception` is not null and the level is `Error` |

**Level (V192):** drive a 404, a validation failure and a 500 through the same entry point; assert
the 404 and the validation failure log at ≤ warn, the 500 at error, and the 500 logs **once** per
request (`THR-LOG-LEVEL`). **Correlation (V193):** fire two requests concurrently and one job they
enqueue; every captured line carries its own request id, the two ids differ, the job's lines carry
the originating id or `trace_id`, and with tracing on, the log `trace_id` equals the exporter's
traceId for that request. **Volume (V192, V201):** count bytes per request against the budget and
lines per probe hit (expected 0).

## Tracker test transport

Initialise the SDK with a `beforeSend` / `before_send` hook that records the event and drops it
(returns `null` / `None`), or the SDK's own test transport. Assert the recorded event carries
`release` and `environment` (V202), that an unhandled rejection raised in a spawned child of the
real process type (API, worker, cron) reaches it, and that a boundary handler mapping to 500 sends
one. Symbolication (ET-03) is L-tier: one event in the backend shows resolved frames; without a
backend the row is `NO-DATA(tracker)` with the upload written out (`sentry-cli sourcemaps inject
<dist> && sentry-cli sourcemaps upload --release <release> <dist>`, sentry-cli 3.x: `sourcemaps
explain` no longer exists, precedents § 49).

## Class variants

### V189. Error object or stack lost: captured log (`log-signal-scan` §2)

- pino `error(msg, err)`, `{ error: err }` with no `error` serializer, `err.message`, `String(err)`, `` `${err}` ``, `` `${(err as Error).message}` ``; winston with no `format.errors`; Nest `error(err)` vs `error(msg, err.stack)` (precedents § 38 is the control)
- Python `logger.error(str(e))`, `logger.warning(e)`, structlog `error=str(e)`, a loguru f-string; Go `%v`, `errors.New(err.Error())`, `zap.String("err", err.Error())`, `slog.String`, logrus `WithField`
- Java concatenation, `getMessage()`, `printStackTrace`, a cause-less rethrow; C# `ex.Message`, `$"{ex}"`, `throw ex;`; Ruby `e.message`, stdlib `logger.error(e)`; PHP `getMessage()`, `['error' => …]` instead of `['exception' => $e]`
- every logger factory and wrapper the repo has, not the one call site
- pass: the captured line carries the error type and a stack frame at error level on every variant; the healthy path logs nothing at error

### V190. Handled failure invisible: fault injection (`log-signal-scan` §1)

- **Proof**: A handled failure (a dependency error, a timeout, a fallback taken) produces a log at ≥ warn, **or** a counter +1, **or** a span `exception` event
- a default or empty return, a retry, a fallback to a cache; a debug- or trace-only log; `contextlib.suppress`; `.catch(() => fallback)`; a Go `if err != nil { return def }`
- payment, auth and consumer paths first; CQ's V74 owns the *dropped* variant
- pass: the injected fault yields a log at ≥ warn, a counter +1 or a span exception event; the degrade stays the documented behaviour

### V191. Unstructured or stdout logging in production: linter + stable template (`log-signal-scan` §3)

- every interpolation form per stack (template literal, f-string, `%` format, concatenation, `fmt.Sprintf` into the message); `console.*`, `print`, `puts`, `var_dump`, `System.out`, `Console.Write`, `fmt.Print` in server roots; an odd key-value count; zerolog with no `Msg` / `Send`
- a Nest bootstrap with no `useLogger` / `bufferLogs`; `pino-pretty` with no environment guard
- pass: the linter rule at error is clean, and two calls with different data emit the same message template with the data in fields

### V192. Level misuse and volume: captured log (`log-signal-scan` §4–§5)

- an error logged at info or debug inside a catch; a 4xx or validation failure at error; log-and-rethrow at every layer; pino-http / nestjs-pino with no `customLogLevel`
- debug in every production-loaded config (`level`, `root`, `LOG_LEVEL`, `"Default"`, `DEBUG=True`, `log_level`): read which file production loads (precedents § 30)
- a full payload serialized into a log call; a log call inside a request-path loop
- pass: 404 and validation at ≤ warn, 500 at error, one log per error per request, bytes per request within budget

### V193. Correlation: two concurrent requests + one async hop (`log-signal-scan` §6–§8)

- request-id middleware present **and** unique across replicas (no per-process counter: pino-http's default, precedents § 52); an upstream id honoured
- every logger bound to context: handlers, services, background jobs, queue consumers, cron; MDC cleared after the request and propagated to `@Async` and executors; `threading.local` under asyncio
- `trace_id` / `span_id` injected under the snake_case names (`instrumentation-pino` / `-winston`, `OTEL_PYTHON_LOG_CORRELATION`, the otelslog bridge, the Java agent)
- pass: every captured line carries its own request id, the job's lines carry the originating id, and the log `trace_id` equals the exporter's traceId

### V202. Error tracking: tracker test transport (`error-tracking-scan` §1–§4)

- every SDK init (server, worker, browser, mobile) has `release` and `environment`, in code or in the deploy env; the build's release name equals the SDK's
- source maps uploaded with debug IDs and not served publicly (`hidden` + delete after upload; serving them is security `xss-scan` § 13)
- process hooks in every process type; every boundary handler that maps to 500 captures or logs
- pass: the transport receives an event carrying both fields, the unhandled rejection reaches it, and one backend event shows resolved frames (L, else `NO-DATA(tracker)`)
