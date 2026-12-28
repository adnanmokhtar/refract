# Proof oracles: backend, idempotency keys and paging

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

- **Tool lane** (V328–V338, V340–V344): oasdiff as the Go binary or its Docker image, pinned: never `npm i oasdiff` (a placeholder
  package) or `npx @tufin/oasdiff` (not on npm). `oasdiff breaking <committed> <generated> --fail-on ERR`, `<generated>` made from the
  code in the same run. `st run <spec> --url <base> --checks all --max-examples 50 --seed 1 --max-time 300 --report junit` counts as
  `ran` only when the stateful phase covered ≥ 1 link (from response links or `Location`); else `NOT-RUN (no links on response objects)`.

## Property shapes (backend)

Fuzzers find 5xx and schema violations; none checks one effect per key or completeness under inserts. A property is **shown to fail
on the pre-fix code first**. `fc.scheduler()` reorders promise resolution; Schemathesis stateful learns links from `Location`.

| Shape | Closes | Property |
|---|---|---|
| **S1** repeated key → one effect | V334 | POST twice with one key and body → equal status, id and body; effect count 1 (where AIP-155 "current state" applies, assert the same id) |
| **S3** pagination completeness | V335 | walk the tokens while the scheduler interleaves inserts between pages → no duplicate ids, every pre-existing id present, order by (sort key, id) |

## Class variants

### V334. Idempotency-key semantics, routes outside security's money set: repeated key, one effect (`http-contract-scan` §6; money, credit, order, paid-send, webhook routes → security `logic-race-scan` §4)

- same key + different body; N concurrent with one key; same key from another principal or tenant; same key on another path or method; first attempt 5xx then retry; first attempt validation 4xx then retry; key after expiry; missing key on a required route; key above the length limit
- pass: one effect; the replay returns the original status and body; a different body → the documented 4xx (`precedents/backend.md` B-G7); concurrent → one 2xx + one 409; another principal never receives the first principal's response (property S1)

### V335. Pagination correctness: walk every page (`http-contract-scan` §7)

- keyset on a non-unique key + tiebreak; descending; filters changed between pages; insert and delete between pages; last page exactly `limit`; `limit` = 0, negative, huge, non-numeric; a garbage or tampered cursor; `total` under filters; cursor timestamps truncated by the encoder; DRF on an unordered queryset; an unpaged query cut at a cap on a non-unique key
- pass: walking all pages over rows with **identical** sort keys returns every pre-existing id exactly once; `limit` is clamped or 400; a bad cursor is 400, not 500 (property S3)
