---
name: request-validation
description: "Checking input at the boundary: the order, listed fields, limits, null against absent, and the setting each stack needs. Open it when writing a handler, DTO or consumer."
kind: ai-pattern
pack: backend
---

# Pattern: Request validation

> **Hard rule:** every request is checked at ONE place before any logic runs, in this order: decode, validate, normalize, authorize. Writes take listed fields only.

Every input: body, query, path, headers, cookies, messages, webhooks. **Not for** a call already checked at a trusted gateway with a fixed schema: write down where.

## The order

1. **Decode**: refuse a wrong content type (`415`) and a body over the route's limit (`413`) before parsing.
2. **Validate** the raw value: type, presence, range, length, format.
3. **Normalize**: trim, Unicode NFC, lower case for emails. After the check, or a bad value is repaired into a good one. The unique lookup uses this form.
4. **Authorize** against the final object.

## What is checked

- **Listed fields only**, named one by one into the write; never the whole body into a record (SEC-01). Unknown keys: refuse, or drop and document it.
- **Everything has a limit**: text, list, number, depth. The list limit in the schema is what stops 10,000 ids; a concurrency limit later does not. Depth is usually the parser's setting: find it.
- **Absent, `null` and empty** each have one meaning. An optional field that lets `null` through reaches code that expects text.
- **No silent conversion**: `"false"` must not become true, nor `""` zero. The same for environment settings.
- **Headers too**: an `Idempotency-Key` has a length and a format before it is a storage key.

The error: `error-handling.md` § Field-level validation errors.

## Per stack

Nest: a class, never an interface or union, and `ValidationPipe({ whitelist, forbidNonWhitelisted, transform })`, no `enableImplicitConversion`; a nested list needs `@ValidateNested({ each: true })` and `@Type`. zod: `strictObject`. FastAPI: `extra="forbid"`, `Field(max_length=…)`. DRF: a serializer for every read of `request.data`. Spring: `@Valid` on the body and on each nested field. Go: `DisallowUnknownFields`, then the validator, into a request struct. Rails: `permit`. Laravel: `$request->validated()`. What each lets through: `validation-boundary-scan/references/`.
