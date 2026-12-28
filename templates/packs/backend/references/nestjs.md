# NestJS

How to build here. What the pipe skips, filters, status codes and schedules: each detector's `references/node.md`. Read the versions and the adapter from the lockfile and bootstrap first.

**Layers and dependency injection.** `core/` imports no framework or ORM and holds the ports in `core/ports/`; `application/` imports `core/` only; `infrastructure/` implements the ports (repository pattern, one repository per aggregate); controllers and processors import `application/`, never `infrastructure/`. Tokens are `Symbol('NAME')`, bound only in `<module>.module.ts` and injected with `@Inject(Tokens.X)`. The project's own layout wins (`_extracted-idioms.md`).

**DTOs.** An interface, a `type`, `Dto[]`, `Partial<Dto>` or `Dto | null` is not validated: use a class, `PartialType(Dto)`, or `new ParseArrayPipe({ items: Dto })`. A nested one needs `@ValidateNested()` and `@Type(() => Child)`; a named primitive a `Parse*Pipe`. One pipe: `new ValidationPipe({ whitelist: true, forbidNonWhitelisted: true, forbidUnknownValues: true, transform: true })`, `enableImplicitConversion` off, so a boolean query field needs `@Transform(({ value }) => value === 'true')`.

**Errors.** One global filter. It keeps `HttpException.getStatus()`, then any `statusCode` from 400 to 599, before its 500 arm, and answers through `HttpAdapterHost.httpAdapter.reply(ctx.getResponse(), body, status)`, so it works on both adapters.

**Routes and spec.** `SwaggerModule.createDocument(app, config)`, written to a file from a script that builds the app; its `paths` are the route list.

## Nest 11 and 12

Read from the published packages 11.2.7 and 12.1.3; other pairs: read the installed package.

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

## Hooks for the patterns

- `@nestjs/throttler` counts per process until it has Redis storage.
- Streaming: return `new StreamableFile(readable, { type })`, or `@Sse()` with an `Observable`. To set a header, `@Res({ passthrough: true })`; a bare `@Res()` whose handler returns a value hangs, and skips interceptors.
- Tests go through the real bootstrap, so the pipe and the filter that ship are the ones that run.
