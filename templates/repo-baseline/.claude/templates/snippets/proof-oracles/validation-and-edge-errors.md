# Proof oracles: backend, validation and edge errors

Read [`../proof-oracles.md`](../proof-oracles.md) first: the rules every proof follows.

Tier **U** is a request or job through the real bootstrap, **T** a tool exit, **S** a static fact with both ends, **L** a non-production base URL named in `--live`.

- Versions come from the lockfile; none read, `Unconfirmed (version UNREAD)`.
- Database-dependent rows run on the production engine in a container. No writes to shared data, no load.
- Assert on the response body as text, never on the object the handler returned.
- oasdiff without `--fail-on ERR` exits 0 on a breaking diff; Schemathesis with 0 links never runs its stateful phase. Both are NOT-RUN.

Settled questions: [`../precedents/backend.md`](../precedents/backend.md).

## Real-bootstrap harness

Build the app from the project's own module and the configure function `main.ts` calls, on the adapter it uses, against a scratch
database. A test that makes its own `new ValidationPipe()`, `Fastify()` or filter proves nothing about what ships. Nest on Fastify
also needs `getHttpAdapter().getInstance().ready()`; Spring needs `@SpringBootTest`, not a `@WebMvcTest` slice; Go the real router constructor.

- **Failure-class matrix** (V330, V345): one request per class through the same app: an unknown route, a wrong method, a body of `{`,
  `Content-Type: text/plain`, a validation failure, a random id, a duplicate insert (sequential **and** after a passing pre-check), a
  route that throws `new Error()`, one that throws a string, a framework `HttpException` (400, 404, 413, 415, 429); then one healthy
  request to prove the process survived. Assert status, content type and the declared envelope for each, and no
  `FST_ERR_REP_ALREADY_SENT` or `ERR_HTTP_HEADERS_SENT` in the captured log.
- **Coercion table** (V341): `""`, `" "`, `"false"`, `"FALSE"`, `"0"`, `"no"`, `null`, missing, `"12abc"`, `"1e3"`, `"0x10"`,
  `"Infinity"`, `"-0"`, `3.7` into an integer, `2^53+1`, the enum **key**: each in body, query, params, headers, form and multipart
  fields; for env loaders, the same strings through the project's config loader at boot.
- **Tool lane** (V328–V338, V340–V344): oasdiff as the Go binary or its Docker image, pinned: never `npm i oasdiff` (a placeholder
  package) or `npx @tufin/oasdiff` (not on npm). `oasdiff breaking <committed> <generated> --fail-on ERR`, `<generated>` made from the
  code in the same run. `st run <spec> --url <base> --checks all --max-examples 50 --seed 1 --max-time 300 --report junit` counts as
  `ran` only when the stateful phase covered ≥ 1 link (from response links or `Location`); else `NOT-RUN (no links on response objects)`.

## Class variants

### V340. Validation reachability (`validation-boundary-scan` §1, §2, §7, §8)

- types that leave no runtime metadata: interface, `type` alias, `Dto[]`, `Partial<>`/`Pick<>`/`Omit<>`/`Record<>`, `any`/`object`/`unknown`, generic wrappers, **unions including `X | null`** (TypeScript emits `Object`), untyped `@Body()`; the same on `@Query`, `@Param`, `@Headers`, `@MessageBody`, `@Payload`, `@Args`
- nested objects and arrays, 3 levels deep, optional, discriminated, or inside `PartialType`/`PickType`/`IntersectionType`; `@ValidateNested` without `@Type` **and** `@Type` without `@ValidateNested`; Spring nested fields and `List<T>` without `@Valid`
- doors the global pipe misses: hybrid microservices without `inheritAppConfig`, gateways without `UsePipes`, custom param decorators without `validateCustomDecorators`, Nest 12 `@Body({ schema })` without the Standard Schema pipe, raw adapter routes, Fastify plugins outside Nest, queue consumers receiving external payloads; named primitive params given an object
- pass: a wrong-typed required field and an unknown key are rejected through **every** transport the app exposes (a deliberate `unknown` body with a bounding parser is the control, B-D1)

### V341. Coercion table (`validation-boundary-scan` §3–§4; the env-loader rows absorb the parse half of BC-02)

- beyond the table above: dates `"2026-02-30"`, date-only, date-time with no offset, `null`, an epoch number; a string from a number or an object; arrays from a scalar and from repeated params
- `enableImplicitConversion` (`"false"` → `true`); `@Type(() => Boolean)`; `z.coerce.*`; Fastify ajv `coerceTypes`; Jackson `ACCEPT_FLOAT_AS_INT` and missing primitives → 0; .NET case-insensitive numbers from strings; gin zero values (`0`, `false`) on `binding:"required"`
- env loaders at boot: also `off`, `" true"`, `10s`, through `bool(os.getenv(…))`, `!!process.env.X`, `=== 'true'`, `parseInt(process.env.X)`
- pass: each value is rejected or becomes the documented typed value; the handler receives the validated type; an env value is typed or fails the boot

### V342. Null and default handling (`validation-boundary-scan` §5; `http-contract-scan` §5 for PATCH defaults)

- `null` on required, optional, nested, enum and boolean fields and as an array item (`[null]`); `@IsOptional()` skips `null` as well as absent: over a NOT NULL column with a `!== undefined` guard downstream it is a 500
- zod `.optional()` / `.nullable()` / `.nullish()`; pydantic v2 `Optional[int]` is required; Spring `@RequestBody(required=false)`; Fastify `null → 0` coercion and `useDefaults` mutation; class-field initialisers in PATCH DTOs
- pass: no NOT NULL write reaches the database (no 500); no omitted field is reset

### V343. Unknown-key policy (`validation-boundary-scan` §6)

- nested and inside array items; `__proto__` / `constructor`; a misspelled optional field with a default; unknown query params
- `whitelist` without `forbidNonWhitelisted` (silent strip); Fastify `additionalProperties:false` (stripped by ajv's default `removeAdditional`) against absent (kept); Go case-insensitive and duplicate keys, trailing data, no `DisallowUnknownFields`; echo `c.Bind` letting a body `id` override the path `id`; Jackson ignore-unknown; System.Text.Json case-insensitive matching; Laravel `$request->all()` after a Form Request
- pass: the documented policy holds (400, or ignored with the documented default), identically across all variants (`precedents/backend.md` B-A11, B-G17)

### V344. Arrays and validation groups (`validation-boundary-scan` §9)

- `[]`, one item, over `ArrayMaxSize`/`maxItems`; `?ids=1` against `?ids=1&ids=2`; `@IsX()` on `T[]` without `each: true`; a group with no validators, `groups` without `always: true`
- pass: valid input accepted, invalid rejected, the same semantics for one and many query values

### V345. Failure-class matrix (`edge-error-scan` §1, §3–§7)

- the matrix above, the framework's own `HttpException`s passing through a catch-all, and a panic
- errors from guards, interceptors, pipes and middleware; an error after headers sent; async throw (Express 4 crashes Node 22); an error in a timer callback; double send; Koa un-awaited `next` at each middleware position; `@Res()` without `passthrough` returning a value; an Express-API filter on the Fastify adapter; both Nest adapters
- non-Node defaults: DRF `IntegrityError` → HTML 500; FastAPI unhandled → `text/plain` 500; Flask `errorhandler(Exception)` turning 404/405 into 500; ASP.NET `[ApiController]` auto-400 outside the envelope; gin `New()` with no recovery; Go `http.Error` with no `return`; axum rejections in plain text and panics without `CatchPanicLayer`; the proxy's 413 page
- pass: each class answers its documented status with the declared content type and envelope; the server answers the next request; no `FST_ERR_REP_ALREADY_SENT` / `ERR_HTTP_HEADERS_SENT` in captured logs (a documented v1 door shape is the control, B-D6)

### V346. Framework-migration and adapter deltas: version and adapter pair (`http-contract-scan` §11; `edge-error-scan` §3)

- Express 5: route syntax (`:id?`, `/*`, `:id(\d+)`), bracket query filters under the `simple` parser, `req.query` writes, `req.body` undefined with no parser, `res.send(404)`
- Nest Express → Fastify: body limit, empty JSON body, `text/plain`, XML, `__proto__`, a `null` return, filters, `@Res()` typed from `express`; Fastify hooks reading `request.body` in `onRequest`, plugins without `fp()`
- pydantic v1 → v2 `Optional`; Rails 7.1 → 7.2 transaction exit; Jackson 2 → 3; Go `httpmuxgo121`; axum 0.7 → 0.8 paths; Apollo 4 → 5 variable errors; DataLoader at module scope
- pass: the same e2e requests give the same status and body on both sides of the version or adapter pair, or each difference is documented
