---
description: "Adds distributed tracing or OpenTelemetry to a service, endpoint or job: start-up order, context over every hop, sampling, trace ids in logs, proved end to end. For logs and metrics as well: /add-telemetry."
kind: command
pack: observability
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task]
---

# /add-tracing

`/add-telemetry` for traces only: its § The Premise, proof table and status words apply. Names, kinds, sampling and the old-to-new attribute table: `ai/patterns/tracing.md`; per stack: `trace-propagation-scan`'s references.

- **The SDK loads first**, before the framework or any client, in **every** start command: web, worker, cron. ESM needs its loader hook; a pre-fork server starts it after the fork. Flush on SIGTERM and before a script exits.
- **`service.name`, `service.version`, `deployment.environment.name`** come from the deploy, not from code.
- **Automatic instrumentation** for what is in use; spans by hand only for business steps it cannot see.
- **Every hop.** HTTP is automatic, a queue is not: both sides need it (BullMQ's `Queue` **and** `Worker`). Threads, timers and buffers lose it too. The same propagators in every service.
- **Sampling:** ParentBased around a ratio, 1 to 10% in production. If errors must be kept: a tail policy in the collector behind a trace-id balancer, or the tracker.
- **Trace id in every log line**, under the name the log store joins on.

**Prove it** with an in-memory exporter and the start file production uses: the real entry point, over each hop with a real broker or a local sink, gives one trace id with the right parent; a log line inside a span has the same id; the resolved sampler prints ParentBased; no old attribute names; no secret in attributes. A mocked queue proves nothing.

Answer with `/add-telemetry`'s table, one row per span and hop, the sampler and what keeps errors, and its `Status`. Write `ai/runbooks/tracing.md` (find a request, go from log to trace) and the `OTEL_*` settings in the example env file. Leave the operator one check: a real request seen in the trace store.
