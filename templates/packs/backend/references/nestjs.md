# NestJS Clean Architecture rules

> **Framework**: NestJS 10+ on Node 20+, TypeScript 5+. Docs: https://docs.nestjs.com/
> **Substitution**: replace `<Module>`, `<UseCase>`, `<Repo>` and `Tokens.X` with the project's own names from `_extracted-idioms.md`.
> The faults a scan looks for (what the pipe skips, filters, status codes, schedules) are in each detector's `references/node.md`. This page is how to build.

## Layer imports (strict)

- `core/` imports nothing from NestJS, the ORM or any framework.
- `application/` imports `core/` only and talks to ports (interfaces) in `core/ports/`.
- `infrastructure/` implements those ports: the repository pattern, one repository per aggregate, the ORM only here.
- `adapters/` (controllers, processors) import `application/`, never `infrastructure/`.
- `<module>.module.ts` is the only place that binds ports to adapters.

## Dependency injection

- Tokens are `Symbol('NAME')` in the module's `tokens.ts`; providers use `{ provide: Tokens.X, useClass: Y }`; controllers inject with `@Inject(Tokens.X)`.

## DTOs

- One class per body. An interface, a `type`, `Dto[]`, `Partial<Dto>` or `Dto | null` is not validated: use `PartialType(Dto)`, or `new ParseArrayPipe({ items: Dto })`.
- A validator on every field; `@ValidateNested()` with `@Type(() => Child)` on every nested one; a `Parse*Pipe` on every named primitive.
- Boolean query field: `@Transform(({ value }) => value === 'true')`, with `enableImplicitConversion` off.
- One pipe: `new ValidationPipe({ whitelist: true, forbidNonWhitelisted: true, forbidUnknownValues: true, transform: true })`.
- Never return the ORM entity: map to an output class.

## Errors

- Domain errors extend one `DomainError` in `core/errors/`; one global filter turns them into a status.
- The filter keeps `HttpException.getStatus()`, then any `statusCode` from 400 to 599, before its 500 arm (edge-error-scan §1).
- It answers through `HttpAdapterHost.httpAdapter.reply(ctx.getResponse(), body, status)`, so it works on both adapters (edge-error-scan §3).

## Nest 11 and 12

Read the installed version from the lockfile first. Read from the published packages 11.2.7 and 12.1.3; other pairs: read the installed package.

| Behaviour | 11 | 12 |
|---|---|---|
| Modules | CommonJS | ESM: a CommonJS tool that `require()`s `@nestjs/*` breaks |
| 400 body | `message: string[]` | `errorFormat` option: `'list'` (default) or `'grouped'` |
| Standard Schema | none | `@Body({ schema })` checks nothing until `StandardSchemaValidationPipe` is registered |
| A plain error with `statusCode`, default filter | kept | 500, unless it is a `FastifyError` or has the `http-errors` shape |
| Same on both | `forbidUnknownValues` is false unless passed; conversion runs before validation; Express 5 route syntax; `@Cron` overlaps without `waitForCompletion` and uses the process zone without `timeZone` | |

## Express to Fastify adapter

Run on Nest 12.1.3, both adapters.

| Request | Express | Fastify |
|---|---|---|
| 200 KB JSON body | 413 (limit 100 KB) | 201 (limit 1 MiB) |
| JSON type, empty body | 201, `{}` | 400 |
| `text/plain` body | `@Body()` is `undefined` | `@Body()` is the string |
| `application/xml` body | 201, `undefined` | 415 |
| `{"__proto__": …}` | 201 | 400 |
| Filter calls `res.status().json()` | works | throws: every error becomes 500 |
| Handler returns `null` | 200, empty | 200, `null` |

Also: `@Res()` is a different object, middleware reading `res.locals` or `req.route` breaks, and `FileInterceptor` needs Express (use `@fastify/multipart`). Prove a move by sending the same requests to both adapters and comparing status and body.

## Resilience, streaming and conditional requests

- **Rate limit**: `@nestjs/throttler` with Redis storage; the default store counts per process, so each replica has its own quota. `ai/patterns/rate-limiting.md`.
- **Two writers**: compare `If-Match` with the entity's `@VersionColumn`: mismatch 412, missing 428. `ai/patterns/conditional-requests.md`.
- **Streaming**: return `new StreamableFile(readable, { type })`, or `@Sse()` with an `Observable`; stop the work when the client leaves. To set a header, `@Res({ passthrough: true })`. A bare `@Res()` whose handler returns a value hangs, and skips interceptors (edge-error-scan §5). `ai/patterns/response-streaming.md`.
- **Slow work**: enqueue with `@nestjs/bullmq`, answer 202 with `Location: /jobs/:id`, run it in a `@Processor()`, make the submit idempotent by a client key. `ai/patterns/async-job-offload.md`.

## Pagination

- Keyset: `WHERE (created_at, id) < (:c, :i) ORDER BY created_at DESC, id DESC LIMIT :n`; read `limit + 1` for `hasMore`; the cursor is opaque.
- `limit` has a default and `@IsInt() @Min(1) @Max(100)`. The order always ends in a unique column. `ai/patterns/pagination.md`.

## Tests

- Use-cases with fake ports; repositories against the real database engine; controllers end to end through the real bootstrap, so the pipe and the filter run.
- Every input DTO has a test that refuses a bad payload. No test calls a real outside service.
