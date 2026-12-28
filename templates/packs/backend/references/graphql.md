# GraphQL servers: Apollo Server and Mercurius

Rows were run on Apollo Server 5.5.1 and Mercurius 16.12.0 with `graphql` 16.14.2, and `dataloader` 2.2.3. Apollo Server 5.5.1 does not accept `graphql` 17. Read the installed versions first.

**One `null` can wipe the answer.**

| Schema and resolver | Response (both servers) |
|---|---|
| `order: Order` whose non-null `total: Money!` resolves `null` | 200, `data.order: null` and one error |
| `orders: [Order!]!` where **one** item resolves `null` or throws | **200, `data: null`**: every other row is lost |

A `!` promises the field never fails. Over a nullable column, an outbound call or a per-row permission check, make it nullable.

**Errors and status.**

| Case | Mercurius | Apollo Server |
|---|---|---|
| resolver throws a plain `Error` | 200, raw message | 200, raw message (stack hidden in production) |
| unknown field | 400 | 400 `GRAPHQL_VALIDATION_FAILED` |
| variable of the wrong type | 400 | **400 `BAD_USER_INPUT`**; version 4 answered 200 |

200 with `errors[]` is correct. What the project owes is one mapping from domain and ORM errors to `extensions.code`, in `formatError` (Apollo) or `errorFormatter` (Mercurius), and alerts that read `errors[]` rather than the status.

**DataLoader scope.** One `new DataLoader(batchFn)` at module scope serves request B the value cached for request A, before a write or for another user (run). Build loaders in the per-request `context`.

**Types.** `Float` for money and `Int` for a 64-bit id lose digits: a custom scalar sent as text. Input objects refuse unknown fields, unlike most REST validators.

**Limits.** A client writes the query, so cap depth, cost, aliases and batched operations; a limit per request counts one.

**Schema as contract**: print it (`printSchema`, or introspection on a local server) and compare with the committed file with a GraphQL diff tool; `oasdiff` does not read it.
