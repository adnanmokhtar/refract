---
name: tracing
description: "Pattern: Distributed Tracing (OpenTelemetry)"
kind: ai-pattern
pack: observability
---

# Pattern: Distributed Tracing (OpenTelemetry)

> **Hard rule:** every call that leaves the process, a queue message included, carries the W3C trace context. Spans have stable names, the right kind, a status, and attributes with a bounded set of values. The keep-or-drop decision is made once per trace, never again in each service. No personal data or request body in a span.

Not for a single process with no outbound calls: metrics and logs are cheaper.

- **Start the SDK before any library it patches is loaded;** loaded after, it records nothing and says nothing. Set `service.name`, `service.version`, `deployment.environment.name`. Flush on shutdown.
- **A span of your own** (`startActiveSpan`) records the exception, sets status ERROR, and ends in `finally`.
- **Name the kind of work, never the instance.** Server: `GET /orders/{id}`, or only the method when there is no template. Client: the method. Business: `<domain>.<verb>`.
- **Kind** draws the service map: all `INTERNAL` means one box with no arrows.
- **Queues:** the publisher injects the context into the message's headers; the consumer extracts it and starts its span as a child, or a link for a batch.
- Your own attributes: one spelling across services, bounded values. Never a body, a full URL with its query, or a timestamp.

## Attribute names

Where a convention exists use its current spelling: an old one gives an empty panel, not an error.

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

## Sampling

- Head: `ParentBased(TraceIdRatioBased(r))`. A bare ratio decides again in each service and leaves holes (SA-01).
- A head sampler decides before the outcome, so it cannot keep errors. Where failed traces must survive: tail sampling in the collector on status error, behind a load balancer keyed on the trace id; or capture every error in the tracker beside the trace (SA-02).
- Metrics made from spans are computed before any sampling, or they report the kept share as the real rate (SA-04).
