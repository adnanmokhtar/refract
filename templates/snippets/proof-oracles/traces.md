# Proof oracles: observability, traces

Read [`../proof-oracles.md`](../proof-oracles.md) first: the rules every proof follows.

Drive the failure through the real entry point (or the real rule evaluation) and assert on the signal that is **emitted**. Tier **T** is a tool exit, **U** a test with capture, **L** a live backend, **S** a static trace. No reachable backend: `NO-DATA(<source>)`, never PASS.

- Read the Prometheus, Alertmanager, logger and SDK majors from files; a promtool test runs on the server's own major.
- Every metric, label or log field a test names exists in the repo inventory or a live series. A mocked series proves nothing.
- Tools run on copies in `${TMPDIR}`: `mimirtool rules lint` without `-n`, `lokitool rules lint` without `--dry-run` and `dashboard-linter lint --fix` rewrite in place.
- A fix that touches a logger, serializer or sink re-runs the redaction canary (`data-exposure-scan` § 6).

Settled questions: [`../precedents/observability.md`](../precedents/observability.md).

## Oracles

- **In-memory span exporter** (V194–V197): one traceId with correct parentage (or a span link) across the hop; finished spans; `status=ERROR` plus an exception event on failure; resource `service.name` ≠ `unknown_service*`

## In-memory span exporter

JS, Python and Java `InMemorySpanExporter` with a `SimpleSpanProcessor`; Go `tracetest.NewSpanRecorder()`; .NET `AddInMemoryExporter`.
JS SDK 2.x takes `spanProcessors: [...]` in the provider's constructor and removed `addSpanProcessor` [K?: read the installed major].

Drive **HTTP → enqueue → consume** (or the async hop the class is about) and assert: one traceId across the flow; each child's
parent is the span that caused it, or the consumer span links to the producer's context; no span left unfinished; on the failure
path `status=ERROR` plus an `exception` event; span names from a closed set (route templates, not ids); `service.name` set.

- **SIGTERM flush (V196):** spawn the real process with its OTLP endpoint on a local sink (a Weaver live-check or a throw-away HTTP receiver), serve one request, send SIGTERM: the sink holds the last span and the last log line.
- **Sampling (V197):** read the resolved sampler (its description names `ParentBased`), send N error traces through the configured ratio and the collector config, and count the retained ones against the stated requirement.

## Class variants

### V194. Async, queue and outbound propagation: in-memory exporter (`trace-propagation-scan` §1–§3, §7–§8)

- **Weaver live-check**: emitted attributes pass the semconv registry: no `deprecated`, `missing_attribute` or `type_mismatch` violation
- every hop kind the repo has: goroutine, executor, thread pool, `run_in_executor`, coroutine, `setInterval` / emitter
- each queue client: producer inject **and** consumer extract
- each outbound client, and every wrapper that rebuilds headers from an allow-list
- span names from a closed set
- pass: one traceId end to end (or a link) with correct parentage on every hop

### V195. Span lifecycle: in-memory exporter (`trace-propagation-scan` §4)

- end on every exit path, the early return and the throw included; `recordException` + `setStatus(ERROR)` in every catch that owns a span (precedents § 25 is the Python control)
- pass: the exporter shows every span finished, and the failing path's span with ERROR and an exception event

### V196. SDK init, identity and flush: first-request spans + SIGTERM (`trace-propagation-scan` §5–§6)

- the SDK loaded before the framework (`@nestjs/core`, `fastify`): CJS `--require`, ESM `--import` + the loader hook, in every place that starts the process (`NODE_OPTIONS` in the Dockerfile, Procfile, compose); Gunicorn `post_fork` with a batch processor
- `service.name` per service; one propagator set across services (`OTEL_PROPAGATORS`)
- `sdk.shutdown()` / `tp.Shutdown` / `logger.Sync()` / `forceFlush` on SIGTERM, in serverless and on crash paths; `process.exit` right after a log (precedents § 44 is the CLI control)
- pass: the first request yields server spans, the resource names the service, and the last span and log line reach the sink after SIGTERM

### V197. Sampling: resolved sampler + retained count (`trace-propagation-scan` §9–§10)

- every service's sampler in code and in env; parent-based everywhere; a tail policy on `status_code` where errors are required (or tracker capture beside the sampled trace); `probabilistic_sampler` placed after `spanmetrics` / `servicegraph`; `OTEL_TRACES_SAMPLER(_ARG)` equal across services
- pass: the resolved sampler is parent-based and N error traces at the configured ratio are all retained where the requirement says so
