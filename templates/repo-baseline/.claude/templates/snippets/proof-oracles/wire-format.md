# Proof oracles: backend, numbers, money and time on the wire

Read [`../proof-oracles.md`](../proof-oracles.md) first: the rules every proof follows.

Tier **U** is a request or job through the real bootstrap, **T** a tool exit, **S** a static fact with both ends, **L** a non-production base URL named in `--live`.

- Build the app from the project's own factory, on the adapter `main.ts` uses. A test that makes its own `new ValidationPipe()`, `Fastify()` or filter proves nothing about what ships.
- Versions come from the lockfile; none read, `Unconfirmed (version UNREAD)`.
- Database-dependent rows run on the production engine in a container. No writes to shared data, no load.
- Assert on the response body as text, never on the object the handler returned.
- oasdiff without `--fail-on ERR` exits 0 on a breaking diff; Schemathesis with 0 links never runs its stateful phase. Both are NOT-RUN.

Settled questions: [`../precedents/backend.md`](../precedents/backend.md).

## Real-bootstrap harness

One harness shape covers most slots: build the app from the project's own module and configure
function, on the adapter `main.ts` uses, against a scratch database in a container; send the
request; read the rendered bytes and the stores.

```ts
// vitest + @nestjs/testing on the adapter main.ts uses (Fastify here); the same shape exists for
// Express (supertest over the app factory), Django/DRF (APIClient), FastAPI (TestClient(create_app())),
// Spring (@SpringBootTest + MockMvc, not a @WebMvcTest slice), Go (httptest over the real router
// constructor), Rails request specs and Laravel HTTP tests.
import { Test } from "@nestjs/testing";
import { FastifyAdapter, NestFastifyApplication } from "@nestjs/platform-fastify";
import { AppModule } from "../src/app.module";           // the real module: APP_PIPE, APP_FILTER, interceptors
import { configureApp } from "../src/configure-app";      // whatever main.ts calls, never a copy
const mod = await Test.createTestingModule({ imports: [AppModule] }).compile();
const app = mod.createNestApplication<NestFastifyApplication>(new FastifyAdapter());
configureApp(app); await app.init(); await app.getHttpAdapter().getInstance().ready();
// V342: null on an optional, NOT NULL field must be a 400, never a 500
const res = await app.inject({ method: "PATCH", url: `/products/${id}`, payload: { name: null } });
expect(res.statusCode).toBe(400);
expect(res.headers["content-type"]).toMatch(/application\/json/);
```

- **Rendered-body round trip** (V339, V347–V349): seed `10.10`, `0.10`, `1000.00`, `-0.00`,
  `9007199254740993.00`, an id above 2^53, `…10:00:00.123456+03:00`; GET the list, the detail, the
  export and the webhook payload; parse the **text** with the client's parser and compare digits,
  scale, offset and precision. Run twice, under `TZ=UTC` and `TZ=Pacific/Kiritimati` in the test
  process environment.

## Class variants

### V339. Numbers on the wire (`wire-format-scan` §1–§2)

- ids above 2^53; BigInt in a response; Decimal `10.10`, `0.10`, `1000.00`, `-0.00`, `9007199254740993.00`; `stripTrailingZeros` paths; DRF `COERCE_DECIMAL_TO_STRING = False`; pydantic v1 → v2 Decimal; list, detail, CSV export, webhook payload and cached response; money nested in arrays; `null` money; Go decode through `any` without `UseNumber()`
- pass: the rendered digits and scale equal the seed on every variant (a `bigint` read only through a guarded mapper is the control, `precedents/backend.md` B-D5)

### V347. Time binding (`wire-format-scan` §6)

- no offset, `Z`, `+03:00`, `+0300`, date-only, epoch int, µs and ns precision; pydantic `datetime` vs `AwareDatetime`; `LocalDateTime` in a request body for an instant; .NET `DateTime` vs `DateTimeOffset`; `@Type(() => Date)` / `z.coerce.date()` with no strict ISO check; calendar fields (`dob`, `due`, `valid_until`) typed as instants; Go `time.Parse` with no zone; server under `TZ=UTC`, `Pacific/Kiritimati`, `Asia/Kathmandu`
- pass: one stored instant per input regardless of server `TZ`, or 422 for naive input; `2026-02-30` → 400; date-only strings unchanged (dates kept as strings with a strict validator are the control, B-D12)

### V348. Rounding and money in carriers: rendering and carriers (`wire-format-scan` §4–§5; minor units, mixed currencies and the rounding point in code → § Code quality V83)

- a serializer or field setting that rounds differently from the compute (`DecimalField` places, `quantize` with no rounding argument, `setScale(n)` with no mode); ties `x.xx5` positive and negative; the rendered amount vs the amount sent to the PSP stub
- `float(`, `Number(`, `.toNumber()`, `doubleValue()` of an amount inside `queue.add(`, `.delay(`, `apply_async(`, `publish(`, `emit(`, a cache `set(` or an outbound body; `double` amounts in Avro, Protobuf or JSON Schema; payloads already in the queue
- pass: rendered == charged at every tie; the raw broker payload, cache value and outbound body hold a string decimal or integer minor units

### V349. Time serialization and zone configuration: time serialization (`wire-format-scan` §7)

- the configured mapper bean **and** hand-built `new ObjectMapper()`; `ADJUST_DATES_TO_CONTEXT_TIME_ZONE`; `LocalDateTime`, `OffsetDateTime`, `Instant`, `java.util.Date`; cursor fields; `DjangoJSONEncoder` on cursor keys; `USE_TZ = False`; `TimeZone.setDefault(`; Rails `Time.now` vs `Time.current`; US and EU DST gap and overlap dates
- pass: the same instant and the contracted offset and precision out; identical responses under two server zones
