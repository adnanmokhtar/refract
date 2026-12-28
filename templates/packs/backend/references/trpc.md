# tRPC

Rows were run on `@trpc/server` 11.19.0 with zod 4.6.7; **read** is its published source. Read the installed version first.

**Output: nothing checks it unless you ask.**

| Procedure | Result |
|---|---|
| no `.output()`, the row carries `secret` | 200, **`secret` returned** |
| `.output(UserOut)` and a value that does not match | **500** `Output validation failed` |

Declare `.output(Schema)` on every procedure that returns rows. `Decimal` and numbers past 2^53 need the same transformer (`superjson`) on server and client link: test the round trip.

**Input.** The validator's own defaults apply: `z.object` strips unknown keys silently, `z.strictObject` refuses; `z.coerce.boolean('false')` is `true`; `z.stringbool()` reads `"false"` right.

**Errors and status.**

| Case | Answer |
|---|---|
| `throw new Error('db down at 10.0.0.5')` | 500 with the **raw message**, in production too |
| `throw new TRPCError({ code })` | the code decides: the usual names, and `UNPROCESSABLE_CONTENT` 422, `PRECONDITION_REQUIRED` 428, `CLIENT_CLOSED_REQUEST` 499; an unknown code is 500 (read) |
| input refused | 400 (read) |
| a batch (`?batch=1`) whose calls end differently | **207** with per-call results; the shared status when all agree |
| GET to a mutation; `POST` with `text/plain` | 405; 415 |

Map domain and ORM errors to a `TRPCError` code in one middleware or procedure base, and shape the body with `initTRPC.create({ errorFormatter })`. A monitor or retry rule keyed on HTTP status must look inside a 207.

**Routes and spec**: `appRouter._def.procedures` lists the procedures. There is no OpenAPI spec; clients that share the types compile against the router, so an older deployed client is the one a change breaks.
