---
name: tracing
description: "Pattern: Distributed Tracing (OpenTelemetry)"
kind: ai-pattern
pack: observability
---

# Pattern: Distributed Tracing (OpenTelemetry)

> **Hard rule:** every call that leaves the process, a queue message included, carries the W3C trace context. Spans have stable names, the right kind, a status, and attributes with a bounded set of values. The keep-or-drop decision is made once per trace, never again in each service. No personal data or request body in a span.

**Use it** when a request crosses two services or a queue, or "where did the time go?" has no answer. **Not** for a single process with no outbound calls: metrics and logs are cheaper.

## Set-up

Start the OpenTelemetry SDK **before** any library it patches is loaded; loaded after, it records nothing and says nothing. Set `service.name`, `service.version`, `deployment.environment.name`; an exporter; the automatic instrumentation for the HTTP server and client, the database and the queue. Flush on shutdown.

## A span of your own

```ts
await tracer.startActiveSpan('orders.place', { kind: SpanKind.INTERNAL }, async (span) => {
  try {
    span.setAttribute('tenant_id', tenantId);
    return await place(order);
  } catch (err) {
    span.recordException(err);
    span.setStatus({ code: SpanStatusCode.ERROR });
    throw err;
  } finally {
    span.end();
  }
});
```

- **Name the kind of work, never the instance.** Server: `GET /orders/{id}`, or only the method when there is no template. Client: the method. Business: `<domain>.<verb>`. An id in the name makes one group per request and the percentile means nothing.
- **Kind** (`SERVER`, `CLIENT`, `PRODUCER`, `CONSUMER`, `INTERNAL`) draws the service map. All `INTERNAL` means one box with no arrows.
- **Queues:** the publisher injects the context into the message's headers; the consumer extracts it and starts its span as a child, or a link for a batch. Without that, two half traces.
- Logs carry `trace_id` and `span_id` (`structured-logging.md`), so a slow span leads to its lines.

## Attribute names

Where a convention exists use its current spelling: backends build their views from the exact name, and an old one gives an empty panel, not an error.

| Old | Current |
|---|---|
| `http.method` | `http.request.method` |
| `http.status_code` | `http.response.status_code` |
| `http.url` | client: `url.full`; server: `url.path`, `url.query`, `url.scheme`, `server.address` |
| `http.target` | `url.path` + `url.query` (redact the query: the usual leak) |
| `db.system` | `db.system.name` |
| `db.statement` | `db.query.text`, with placeholders, never the values |
| `deployment.environment` | `deployment.environment.name` (on the resource) |

The authority is the registry (`opentelemetry.io/docs/specs/semconv/registry/attributes`), not this table.

**Moving an existing service:** set `OTEL_SEMCONV_STABILITY_OPT_IN=http/dup,database/dup`; the SDK sends both spellings. Move the boards and alerts, then drop `/dup`. The resource attribute has no such switch: send both keys by hand until the filters are moved.

Your own attributes: one spelling across services, bounded values. Never a body, a full URL with its query, or a timestamp.

## Sampling

- Head: `ParentBased(TraceIdRatioBased(r))`. The root decides, the rest follow. A bare ratio decides again in each service and leaves holes (SA-01).
- A head sampler decides before the outcome, so it cannot keep errors. Where failed traces must survive: tail sampling in the collector on status error, behind a load balancer keyed on the trace id; or capture every error in the tracker beside the trace (SA-02).
- Metrics made from spans are computed before any sampling, or they report the kept share as the real rate (SA-04).
- Set the backend's retention.
