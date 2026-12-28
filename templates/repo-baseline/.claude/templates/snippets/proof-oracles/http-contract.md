# Proof oracles: backend, status codes, methods and the published spec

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
- **Tool lane** (V328–V338, V340–V344): oasdiff as the Go binary or its Docker image, pinned: never `npm i oasdiff` (a placeholder
  package) or `npx @tufin/oasdiff` (not on npm). `oasdiff breaking <committed> <generated> --fail-on ERR`, `<generated>` made from the
  code in the same run. `st run <spec> --url <base> --checks all --max-examples 50 --seed 1 --max-time 300 --report junit` counts as
  `ran` only when the stateful phase covered ≥ 1 link (from response links or `Location`); else `NOT-RUN (no links on response objects)`.

## Class variants

### V328. Create status, `Location`, non-creating POST, 204 body: create and action status (`http-contract-scan` §1)

- PUT-to-create (201) against PUT-update (200); bulk create (207, or 201 + per-item ids); async create (202 + `Location` of a status resource); nested create; upsert; `Location` absolute or relative
- action POSTs (search, login, verify, calculate, preview, export) → 200, where Nest's default is 201; a `@HttpCode(204)` handler that returns a value
- pass: the documented status on every variant; `Location` GETs 200 with the same id; 204 bodies are empty and undocumented

### V329. Missing resource answered as success: missing resource (`http-contract-scan` §2)

- **Proof**: an unknown id → 404 in the envelope, never 200 `null`
- by slug or natural key; missing parent against missing child; soft-deleted rows; a tenant-scoped miss (identical to absent); HEAD; both Nest adapters (empty body against `"null"`); a GraphQL nullable field (a documented null is the control)
- pass: 404 + the error envelope; Schemathesis `use_after_free` clean

### V330. Domain and DB errors mapped to the right status: domain and DB error mapping (`edge-error-scan` §2)

- unique violation, sequential **and** at race time after a passing pre-check; FK, NOT NULL and CHECK violations; stale `If-Match` → 412; illegal state → 409
- the ORM's not-found: MikroORM `NotFoundError` from `findOneOrFail` unless `findOneOrFailHandler` is set, Prisma `P2025`, TypeORM `EntityNotFoundError`, `RecordNotFound`, `ObjectDoesNotExist`, GORM `ErrRecordNotFound`; a domain class sharing the ORM class's name
- pass: each maps to its documented 4xx with the envelope; nothing reaches 500

### V331. Method and media negotiation: wrong method, wrong type (`http-contract-scan` §3)

- OPTIONS; `text/plain`, `application/xml`, form-urlencoded to a JSON route; `Accept: application/xml`; Go ServeMux patterns under `GODEBUG=httpmuxgo121`
- pass: 405 + `Allow` where the spec documents it; 415 for an unsupported body type; 406 or the documented default representation

### V332. Unsafe GET: two GETs, no effect (`http-contract-scan` §4)

- a GET that enqueues, emails or calls a webhook; a `get*` service method that lazily creates; `@All()` / `app.all()`; HEAD auto-routes that run the GET handler
- pass: two GETs leave the row snapshot and the effect counters unchanged (an audit row or analytics counter is the control, `precedents/backend.md` B-A6)

### V333. PUT and PATCH semantics (`http-contract-scan` §5)

- PUT omitting an optional field, a nested object, an array (replace or append); PATCH `null` on nullable, non-nullable and nested fields; PATCH with an unknown field; merge-patch array replacement; a JSON Patch `test` failure mid-sequence; DRF `partial=True` forced on PUT
- pass: PUT replaces or 400s; PATCH clears only on `null`, never 500; a failing JSON Patch leaves state unchanged; omitted fields keep their stored value

### V336. Batch partial failure: batch outcome (`http-contract-scan` §8)

- all invalid; mixed; duplicates inside the batch; empty; over the max size; a DB failure mid-batch; an idempotency key on the batch
- pass: either a 4xx and **zero** rows written, or 207/200 with `results[i]` aligned to the input index and exactly the valid rows written: whichever the contract states

### V337. Deprecation signalling: deprecation headers (`http-contract-scan` §9)

- a whole version prefix deprecated by middleware; Sunset already passed; the `Link rel="deprecation"` target; the draft-syntax `Deprecation: true`
- pass: `Deprecation` matches `^@\d+$`; `Sunset` is an HTTP-date not earlier than `Deprecation`; the generated spec marks the same operations

### V338. Spec and output drift (`http-contract-scan` §10; `wire-format-scan` §3)

- a decorator that says optional over a validator that requires, and the reverse; nullable against optional; an enum or status added or removed; defaults; `date` against `date-time`; `int64`; tRPC procedures without `.output()`
- a response field added in code that Fastify response schemas or FastAPI `response_model` drop; Fastify response coercions (`12.7` → `12`, `"no"` → `true`, `null` → `""`)
- pass: Schemathesis and the spec diff are clean, and the response equals the domain object projected to the documented fields with no value changed
