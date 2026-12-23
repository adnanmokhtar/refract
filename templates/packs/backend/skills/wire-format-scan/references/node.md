# Node: what changes a value

**JSON.stringify** (Nest, Express, Koa, Fastify without a response schema): a `Date` is UTC with milliseconds; a `BigInt` throws, so 500; `JSON.parse` turns 9007199254740993 into …992.
**Fastify response schema**: `integer` cuts 12.7 to 12; `boolean` turns `"no"` into true; `string` turns `null` into `""`; an object into `[object Object]`; unlisted fields are dropped; a missing required field is a 500.
**Nest** `ClassSerializerInterceptor` with `excludeExtraneousValues: true` drops every field without `@Expose`.
**tRPC**: no `.output()` returns every field of the row; with it, a wrong value is a 500.
**pg driver**: `int8` and `numeric` arrive as strings, so `'100' + '200'` is `'100200'`. ORMs differ by version and option: read the column mapping. Drizzle `mode: 'number'` loses digits past 2^53. Prisma `Decimal` and decimal.js print `10.1` for 10.10.
**Money**: `Number(x)`, `parseFloat(x)`, `.toNumber()` or `+x` in a mapper, a queue payload or a provider call. `toFixed(2)` rounds the binary value, so 1.005 gives 1.00.
**Dates**: `@Type(() => Date)` and `new Date("2026-02-30")` roll to 2 March. `new Date("2026-03-29T10:00")` uses the server's zone; a date alone is UTC midnight. A calendar day (birthday, due date) kept in a `Date` moves a day for users west of UTC: keep the text `YYYY-MM-DD`.
