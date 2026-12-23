---
description: "Use when asked to add distributed tracing or OpenTelemetry to a service, endpoint or job: start-up order, context over every hop, sampling, trace ids in logs, proved end to end."
kind: command
pack: observability
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task]
---

# /add-tracing

`/add-telemetry` for traces only: its rules on copying the sibling's names (§ The Premise), its proof table and its status words apply. This page adds what is
special to traces. Names, kinds and the old-to-new attribute table: `ai/patterns/tracing.md`.

1. **Load the SDK first**, before the framework or any client is imported, in **every** start command: web, worker, cron. ESM needs its loader hook; a pre-fork server starts it after the fork. Flush on SIGTERM and
   before a script exits.
2. **Say who you are:** `service.name`, `service.version`, `deployment.environment.name`, from the deploy, not fixed in code.
3. **Automatic instrumentation** for the HTTP server, clients, database and queue in use. Then spans by hand only for business steps it cannot see: ended in `finally`, the exception recorded, status
   set to error.
4. **Carry the context over every hop.** HTTP is automatic. A queue is not: put it in the message and restore it in the consumer (both sides need it, for example BullMQ's `Queue` **and** `Worker`). Threads, timers and
   buffers lose it too. The same propagators in every service.
5. **Names from closed sets:** `GET /orders/{id}`, `orders.export`. Set the kind on every span that crosses a process. Never an id in a name; never a body, token or query string in an attribute.
6. **Sampling:** ParentBased around a ratio, 1 to 10% in production. A head ratio decides before the outcome is known, so it cannot keep every error: if errors must be kept, add a tail policy on errors in the collector behind a
   trace-id balancer, or rely on the tracker.
7. **Trace id in every log line**, under the name the log store joins on.

**Prove it** with an in-memory exporter and the start file production uses: the real entry point, over each hop with a real broker or a local sink, gives one trace id with the right parent; a log
line inside a span has the same id; the resolved sampler prints ParentBased; no old attribute names; no secret in attributes. A mocked queue proves nothing.

Answer with `/add-telemetry`'s table, one row per span and hop, the sampler and what keeps errors, and its `Status`. Write `ai/runbooks/tracing.md` (find a request, go from log to trace) and the `OTEL_*` settings in the example env
file. Leave the operator one check: a real request seen in the trace store.
