---
name: structured-logging
description: "Pattern: Structured Logging"
kind: ai-pattern
pack: observability
---

# Pattern: Structured Logging

> **Hard rule:** in production every log line is JSON with a time, a level, a short event name, the correlation id and named fields. No variable is glued into the message. The correlation id reaches every line through ambient context, never as a parameter passed by hand. Secrets and personal data never reach a sink.

**Use it** for any service whose logs are collected. **Not** for a local console (pretty-print there) or a script that prints once.

## One line

```json
{
  "timestamp": "2026-04-24T18:32:11.123Z",
  "level": "info",
  "message": "order.created",
  "trace_id": "4bf92f3577b34da6a3ce929d0e0e4736",
  "span_id": "00f067aa0ba902b7",
  "tenant_id": "tnt-42",
  "operation": "POST /orders",
  "duration_ms": 42
}
```

- Always: UTC time, level, event name, `trace_id` (or `request_id`), and the tenant in a multi-tenant system. Then the ids of the domain.
- Casing follows the sibling service, except `trace_id` and `span_id`: log backends link logs to traces by those exact names, and a rename loses the link without an error.
- Use the logger the repo already has. Greenfield: one that writes JSON by default.

| Level | Meaning |
|---|---|
| error | an operation failed and a user or a job feels it |
| warn | recovered or degraded; someone should look later |
| info | a business event worth counting |
| debug | for a developer; off in production |

## Logging an error: what each logger keeps (LG-02)

The call exists, the line is written, and the type and the stack are gone, because the error went in the wrong place. Pass the error **object**
where the logger looks for it.

| Logger | Keeps type and stack | Loses them |
|---|---|---|
| pino 10, pino-http | `error(err, 'msg')` · `error({ err }, 'msg')` | `error('msg', err)` · `{ error: err }` with no `error` serializer (prints `{}`) · `err.message` or `String(err)` in the text |
| NestJS `Logger` over nestjs-pino 5 | `error(err)` · `error({ err }, msg)` · `error(msg, err.stack)` | `error('msg', err)` · the message in a template string |
| nestjs-pino `PinoLogger` | `error(err, msg)` · `error({ err }, msg)` | `error('msg', err)` · `{ error: err }` · `{ err: String(e) }` |
| winston 3 | `error(err)` with `format.errors({ stack: true })` | the same call without that format (prints only the level) |
| Python logging, structlog | `exception('msg')` in `except` · `error('msg', exc_info=True)` | `error(str(e))` · an f-string · structlog `error=str(e)` |
| Go slog, zap [K?] | the error value: `zap.Error(err)` · `slog.Any("err", err)` | `err.Error()` as a string · `%v` in the message |
| SLF4J, Logback | a last throwable argument: `log.error("refund failed for {}", id, e)` | `"failed: " + e` · `e.getMessage()` · `e.printStackTrace()` |

Measured on pino 10.4.0, pino-http 11.0.0, winston 3.19.0, nestjs-pino 5.3.1, NestJS 11.2.7 (`precedents/observability.md` § 22-24, § 38, § 52); the Go row was not. On another version, prove it (V189): make the failure
happen through the real entry, capture what the logger wrote, and look for the type and a stack frame. A spy on the call proves only what was passed.

## The correlation id on every line

Passing it as a parameter fails at the first new call path and at every queue. Use the runtime's ambient context: `AsyncLocalStorage` (Node), `contextvars` (Python), `context.Context` as first argument (Go), MDC with an executor
decorator (JVM), `AsyncLocal` or logging scopes (.NET), fiber-local storage (Ruby).

1. **Open it at the edge:** one middleware reads `traceparent` or makes an id, and holds the scope for the whole request.
2. **Bind the logger to it:** a hook reads the scope on every line, so a plain `log.info` carries the id.
3. **Open it again after every hop:** the publisher writes the context into the message, the consumer reads it back before anything else. This is the step people skip.

## Redaction

Set it in the logger, once: paths for passwords, tokens, keys, card data, and their nested forms. Which values are sensitive is the security pack's list (`data-exposure-scan` § 6). A hash of an email or an id
is not redaction: it can be guessed back. The redactor reads fields, so a value inside the message escapes it; so does a whole object passed to the logger.

## Transport

JSON to stdout, collected by the platform. Never a local file in a container: it is lost at restart and can fill the disk. A line inside a hot loop needs a rate limit or a summary.

## Moving a repo off stdout

1. Put the new logger behind the old call's signature: every line becomes JSON with no call site changed.
2. Add the request fields inside that shim, from the ambient context.
3. Then turn glued messages into event name plus fields, file by file, with a lint rule against new ones.
