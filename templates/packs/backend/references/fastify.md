# Fastify

Rows marked **run** were executed on Fastify 5.12.7 with `@fastify/ajv-compiler` 4.0.7, ajv 8.20.0, fast-json-stringify 7.1.0, fastify-plugin 5.1.0; **guide** is the v5 migration guide. 6 is in alpha. Read the installed version from the lockfile. Under Nest: also `nestjs.md`.

## Request validation: ajv defaults

`coerceTypes: 'array'`, `useDefaults: true`, `removeAdditional: true`, `allErrors: false`.

| Input (body schema with `additionalProperties: false`) | Default (run) | With `ajv: { customOptions: { removeAdditional: false, coerceTypes: false, useDefaults: false } }` (run) |
|---|---|---|
| unknown key `isAdmin: true` | **200**, key silently removed | 400 `body must NOT have additional properties` |
| `"42"` into `integer` | 200, `42` | 400 |
| `null` into `boolean` / `integer` | 200, **`false` / `0`** | 400 |
| `"solo"` into `string[]` | 200, `["solo"]` | |
| missing field with `default: 5` | 200, `5` written into `req.body` | absent |
| `1.5` into `integer` | 400 | 400 |
| `date-time` without an offset | 400 (`iso-date-time` accepts none: guide) | 400 |

- `coerceTypes: false` is global: `?page=2` against `integer` then answers **400** (run). Keep coercion, set `removeAdditional: false` alone (run: unknown body key 400, `?page=2` still `2`), and type query booleans as `enum: ['true','false']`.
- Without `additionalProperties: false` the unknown key reaches the handler.

## Response schema: a serializer, not a validator

It reshapes, it does not reject (run):

| Handler returns | Client receives |
|---|---|
| `total: 12.7` under `integer` | `12`, **200** |
| `flag: "no"` under `boolean` | `true` |
| `name: null` under non-nullable `string` | `""` |
| fields not in the schema | **dropped** |
| a required field missing | 500 `"name" is required!` |
| `"7abc"` under `integer` | 500 |
| a `BigInt` with no response schema | 500 |

Generate it from the type the handler returns, nullable columns as `type: ['string', 'null']`, money as a string. Proof: compare the object in a test's `preSerialization` hook with `inject()`'s JSON.

## Reply lifecycle

| Code | Result (run) |
|---|---|
| `reply.send(a); return b` in an `async` handler | `a` is sent; `FST_ERR_REP_ALREADY_SENT` logged |
| `reply.send` inside `setTimeout` without `return reply` | **200 empty** at once, then the late send logs the error |
| `async` handler that returns `undefined` | 200 empty, nothing logged |
| `throw new Error('boom')` | 500 with the raw message |
| an error with `statusCode = 409` | 409 |

Either `return value` or `return reply.send(value)`. `reply.hijack()` is for streams that write `reply.raw`.

## Encapsulation and hooks

| Setup | Result (run) |
|---|---|
| auth `onRequest` hook inside a registered plugin (no `fastify-plugin`) | protects that plugin's routes; a **sibling** plugin's route answers **200** without credentials |
| the same hook through `fp(...)` inside a scope | that scope and its children only |
| `setErrorHandler` inside a plugin | that plugin's errors only |
| `onRequest` reading `request.body` | `undefined`; read it in `preValidation` or `preHandler` |

Auth, tenant and error hooks go on the root instance, or in an `fp()` plugin registered at the root.

## v4 to v5 (guide unless marked run)

- Full JSON Schema, with `type`, for `body`, `querystring`, `params` and responses.
- `req.params` has no prototype: `req.params.hasOwnProperty` is `undefined` (run).
- `DELETE` with a JSON content type and an empty body: 400 (run); without the header, 200.
- `reply.redirect(url, code)`, was `code, url`. `req.hostname` has no port (`req.host` does). `?a=1;b=2` is one value.
- A plugin is `async (instance, opts)` or `(instance, opts, done)`, never both.

Server defaults (run): `bodyLimit` 1 MiB, `requestTimeout: 0`, `connectionTimeout: 0`, `caseSensitive: true`, `exposeHeadRoutes: true`. Wrong method: 404, no `Allow`.

`@fastify/rate-limit` counts per process until it has Redis.

**Routes and spec**: `app.printRoutes()` after `ready()`; `app.swagger()` from `@fastify/swagger`, registered before the routes or it misses them.
