---
name: error-handling
description: "Typed errors, the one mapper that turns them into answers, the status table and the field-error shape. Open it when adding an error, a filter or an exception handler."
kind: ai-pattern
pack: backend
---

# Pattern: Error handling

> **Hard rule:** domain code throws typed errors with a stable `code`; ONE mapper turns them into answers; `throw new Error("…")` never reaches a user's path; a stack, SQL or path never leaves.

Handlers and services do not catch. Catch only to recover for real, or to turn a library's error into yours with its `cause`.

## The mapper, in this order

1. Your typed errors: their row. A type with no row is a 500 and a counted alarm, never a 4xx: the gap is ours.
2. The framework's own errors keep their status (400, 404, 413, 415, 429). Leave this out and every bad request becomes a 500.
3. The rest: 500, logged with its cause.

Every way in needs one: HTTP, unknown route, parser, background job, socket. Send through the adapter that ships. Message text comes from a table keyed by `code`, so wire codes and translation keys can change apart.

## Status mapping

| Error | Status |
|---|---|
| not found, or not this tenant's | 404 |
| body cannot be read | 400 |
| a field breaks a rule | 422, or 400 if the whole API uses it; field rows below |
| not logged in / not allowed | 401 / 403 |
| duplicate, stale version, illegal state | 409 (412 with `If-Match`) |
| too many calls | 429 with `Retry-After` |
| an upstream failed | 502 or 503, never the upstream's own 401, 404 or 429 |
| no row for it | 500, counted |

Database errors belong here too: unique → 409, foreign key → 409 or 422, row missing → 404. Import the class from the library that throws it: names repeat between libraries.

## Field-level validation errors

`{ field, code, message, meta? }`: `field` is a path (`items[0].quantity`), `code` is stable, `meta` holds the numbers a translated text needs (`{ "min": 1, "actual": 0 }`), `message` is for developers. Placed in `data.fieldErrors[]` or, with problem-details, in `errors`.

## Log once

At the mapper: 4xx as a warning, 5xx as an error, with the trace id. The caller's own request id is stored apart, after a check. A library's error goes in `cause`, never in the logged context: it can hold card data or tokens.

A fallback is allowed when it is true and visible: cache down, read the database and warn. `catch { return 0 }` for a price gives the product away. Proof: `edge-error-scan`.
