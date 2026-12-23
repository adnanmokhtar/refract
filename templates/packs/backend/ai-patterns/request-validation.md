---
name: request-validation
description: 'Pattern: Request Validation — boundary validation, mass-assignment allow-list, decode→validate→normalize→authorize order, bounds + body-size limits, 422 field-error contract'
kind: ai-pattern
pack: backend
---

# Pattern: Request validation

> **Hard rule:** every request is checked at ONE place before any logic runs, in this order: decode, validate, normalize, authorize. Writes take listed fields only.

Every input: body, query, path, headers, cookies, messages, webhooks. **Not for** a call already checked at a trusted gateway with a fixed schema: write down where.

```ts
export class UpdateUserDto {                       // a class: an interface or union is never checked
  @IsString() @MaxLength(80) name: string;
  @IsArray() @ArrayMaxSize(20) @ValidateNested({ each: true }) @Type(() => PhoneDto) phones: PhoneDto[];
}
@Patch(':id')
update(@Param('id', ParseUUIDPipe) id: string, @Body() dto: UpdateUserDto) {
  return this.users.update(id, { name: dto.name, phones: dto.phones });   // named, never the whole body
}
```

## The order

1. **Decode**: refuse a wrong content type (`415`) and a body over the route's limit (`413`) before parsing.
2. **Validate** the raw value: type, presence, range, length, format.
3. **Normalize**: trim, Unicode NFC, lower case for emails. After the check, or a bad value is repaired into a good one. The unique lookup uses this form.
4. **Authorize** against the final object.

## What is checked

- **Listed fields only.** `Object.assign(user, body)` or `save(body)` lets a client set role, tenant, owner or price (SEC-01). Unknown keys: refuse, or drop and document it.
- **Everything has a limit**: text, list, number, depth. The list limit in the schema is what stops 10,000 ids; a concurrency limit later does not. Depth is usually the parser's setting: find it.
- **Absent, `null` and empty** each have one meaning. An optional field that lets `null` through reaches code that expects text.
- **No silent conversion**: `"false"` must not become true, nor `""` zero. The same for environment settings.
- **Headers too**: an `Idempotency-Key` has a length and a format before it is a storage key.

## The error

`422` (or the project's `400`) with one row per field: `error-handling.md` § Field-level validation errors.

## Per stack

Nest: `ValidationPipe({ whitelist, forbidNonWhitelisted, transform })`, no `enableImplicitConversion`. zod: `strictObject`. FastAPI: `extra="forbid"`, `Field(max_length=…)`. DRF: a serializer for every read of `request.data`. Spring: `@Valid` on the body and on each nested field. Go: `DisallowUnknownFields`, then the validator, into a request struct. Rails: `permit`. Laravel: `$request->validated()`. What each lets through: `validation-boundary-scan/references/`.

## Detectors

1 a field read with no schema · 2 a whole body bound to a record · 3 a rule checked again deep in a service · 4 no limit on text, list or depth · 5 no content type or size check · 6 field errors in another shape · 7 normalized before validated. Proof: `validation-boundary-scan`.
