# Precedents: Backend (HTTP contract, validation, edge errors, wire format, jobs, transitions)

The verifier opens this for a candidate in a backend class ([`refute-before-report.md`](../refute-before-report.md) § 4).
Proofs: [`proof-oracles.md`](../proof-oracles.md) § Backend. A match clears the candidate (Hardening or Refuted) unless
the **Flips** evidence is shown with a `file:line`, a lockfile line or a run. Ids are stable.

## The claim, restated

> Through **[the real bootstrap at the installed version]**, **[the request or job run]** reaching **[file:line]** gets
> **[status, body, value, run count]** where **[the contract]** says **[the expected one]**, proven by **[the oracle]**.

Refute "what the snippet is" first: is the route mounted, is this the pipe that runs? Then the wiring: global pipe, filter,
interceptor, serializer, base class. Versions come from the lockfile, or the row is Unconfirmed.

## Posting rules

- **P1** A status, method or envelope finding names its contract (OpenAPI, the project's API conventions, an RFC MUST). None: Hardening.
- **P2** A validation finding shows the payload that got through the real pipe.
- **P3** "An attacker can…" goes to security; report the correctness half.
- **P4** Prove on the adapter, version and database that ship. A test that builds its own pipe or `Fastify()` proves nothing.
- **P5** One shared helper at fault is one finding with N sites. A shared client that checks status clears its callers.

## API, validation and edge

- **B-A1** 204 with a body: fine when no client reads it. Flips: a client is documented to receive it (Node drops it silently).
- **B-A2** 200 with an error body: fine for GraphQL, JSON-RPC, tRPC. Flips: a client, cache, monitor or retry reads the status.
- **B-A3** POST answering 201: right for a create with `Location`. Flips: search, login, preview, verify (the Nest default is wrong there).
- **B-A4** PUT that merges: naming only when documented. Flips: the spec says replace.
- **B-A5** PATCH `null`: fine in a documented dialect. Flips: `null` reaches a NOT NULL column, or the API claims RFC 7396.
- **B-A6** GET that writes: fine for analytics, audit, cache, an OAuth callback. Flips: business state changes.
- **B-A7** 400 or 422: either, if used everywhere. **B-A8** 404 or 403 on another user's resource: security's.
- **B-A9** No 405: fine when 404 is uniform. Flips: the spec documents 405.
- **B-A10** Offset paging: fine on small or snapshot lists. Flips: rows are added while paging, or the sort key is not unique.
- **B-A11** Unknown keys stripped: fine as a documented tolerant reader. Flips: a client's typo silently changes the result.
- **B-A12** A Fastify response schema drops fields: that is its purpose. Flips: the field should ship, or a value changes (`12.7` to `12`).
- **B-A13** `z.coerce`: fine for env at boot. Flips: the field is optional, may be empty, or is a filter.
- **B-A14** Idempotency key with a new body: fine when the route is naturally idempotent. Flips: the first answer is replayed as success.
- **B-A15** Express 4 async handler: fine when wrapped. Flips: any unwrapped `await` can reject (the process dies).
- **B-A16** `req.body as Foo`: code-quality's. **B-A17** GraphQL 200 with `errors[]`: normal. Flips: alerting reads only the status.
- **B-A18** A spec-linter warning is never a code finding without a runtime failure.

## Runtime, jobs, outbound, config

- **B-R1** A library default that could be unsafe: check the installed version. urllib3 does not retry POST, APScheduler runs one instance, pydantic v2 writes Decimal as a string. Report the override, not the library.
- **B-R2** Float near money: fine for a rate or score. Flips: a client adds, compares or resubmits it.
- **B-R3** Naive datetime: fine for opening hours or a calendar date. Flips: it is an instant or a cursor key.
- **B-R4** Banker's rounding: fine when written down. Flips: the shown figure is charged and the provider rounds otherwise.
- **B-R5** A state machine that ignores an event: fine when the result is checked. Flips: the handler goes on to a side effect.
- **B-R6** Enqueue in a transaction: [`data.md`](data.md) § 6. **B-R12** Outbound status unchecked: code-quality. **B-R13** POST retried: [`distributed.md`](distributed.md) § 15, § 17.
- **B-R7** Job payload changed: fine when an enforced step drains the queue or payloads are versioned. Flips: messages outlive a deploy.
- **B-R8** A schedule may overlap: fine when read-only or idempotent. Flips: side effects and a run longer than the period.
- **B-R9** Cron with no zone: fine in a UTC process with a UTC meaning. Flips: a business cutoff, or 00:00 to 03:59 in a DST zone.
- **B-R10** No `return` after `http.Error`: Low when only a log follows, High when a write follows.
- **B-R11** Rails `return` inside `transaction`: commits up to 6.1 and from 7.2, rolls back in 7.0 and 7.1. State the version. Flips: a half-done unit is committed.
- **B-R14** Lazy config read: fine behind a flag. Flips: a required key is first read in a request.
- **B-R15** Repeated key in a loop: fine when the producer enforces uniqueness. **B-R16** Tests on SQLite: Flips when production is not SQLite and the class is locking, ordering or isolation.

Which migration runner locks at boot: [`performance.md`](performance.md) § 77.

## Public API guidelines

Faults: **B-G1** PATCH writes every DTO field and wipes omitted ones · **B-G3** a lifecycle field set by PATCH, not an action · **B-G4** an etag
exposed but ignored · **B-G8** a key stored before validation, so the corrected retry is refused, or a 5xx retry that repeats a half-done effect · **B-G9** an unbounded array · **B-G11** a
token reused with other filters · **B-G15** a synchronous batch that commits partly with one status · **B-G18** rename, remove, retype, a new
required field, a tighter format, a new value in an enum not declared open · **B-G20** an upstream error passed through · **B-G22** long work with no status URL · **B-G23** `null` with two meanings.

Not faults: **B-G2** PUT resets fields the caller left out · **B-G5** no dedupe key when no client retries · **B-G6** a replay returns the current
resource (never a new id) · **B-G7** any 4xx for the same key with a new body · **B-G10** an over-max page size coerced down, fewer rows than asked (no maximum at all is a fault) ·
**B-G12** an opaque token that expires (never an access check) · **B-G13** no `next` on the last page · **B-G14** an estimated `total` · **B-G17** unknown fields stripped or
refused, one choice per API · **B-G19** URL versioning. Missing field detail (**B-G21**), envelope (**B-G16**) or currency (**B-G24**): P1.

## Decoys met in real repositories

- **B-D1** `@Body() body: unknown`: clear when a hand parser bounds every field on every path (OAuth, JSON-RPC).
- **B-D2** `@Res()`: clear when every branch sends or throws. Flips: a branch returns with no send, or skips a needed interceptor.
- **B-D3** On Fastify `.status()` is valid and v5 redirect is `(url, code)`. Flips: `.json(`, `.sendStatus(`, `.setHeader(`.
- **B-D4** One non-unique sort key: clear on an internal drain whose rows leave the filter. Flips: a client pages it, or it is cut at a cap.
- **B-D5** `bigint` typed `number`: clear behind one mapper with a pinning test and values below 2^53. **B-D6** An old door with its own documented error shape. Flips: its map lacks unique, FK or timeout arms.
- **B-D7** A unit test's own pipe: clear when the e2e run uses the real app. **B-D8** `reply.send` with no `return`: clear in Nest, not in a raw Fastify handler.
- **B-D9** A paging kernel that clamps, allow-lists and tiebreaks clears its callers. **B-D10** A raw param checked by an assert or lookup before use is clear.
- **B-D11** Match whole path segments: `accounts` is not `count`. **B-D12** Dates kept as validated strings are clear.
- **B-D13** Initialisers on query DTOs are fine. Flips: on an Update DTO, where an omitted field is reset.
- **B-D14** A sound idempotency module: key per tenant and operation, caller in the fingerprint, live lease 409, lapsed lease never re-run.
- **B-D15** An error family mapped by one application mapper. Flips: one path skips it, or its default arm is 500.
- **B-D16** A schema pipe over the whole body. Flips: `z.any()`, `.passthrough()`, a decorator with no pipe, or a failed parse that passes the raw value on.
- **B-D17** A Nest catch-all on Fastify that ignores `statusCode`: Fastify's own refusals arrive as `HttpException`. Flips: a library error with `statusCode` thrown in a handler, or a plain `Error` in a hook (both 500).

## Do not dismiss with

"The validator is global" (a union-typed or `unknown` body is never seen) · "`@IsOptional` skips only an absent key" (`null` too) ·
"the filter maps every error" (the framework's 400, 404, 413, 415, 429?) · "oasdiff runs" (with `--fail-on ERR`?) · "the job is idempotent" (a status check on a copy is no reserve).
