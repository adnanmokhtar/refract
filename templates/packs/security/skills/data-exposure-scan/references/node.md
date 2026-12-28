# data-exposure-scan: Node and TypeScript

- Express with no error handler and `NODE_ENV` unset prints the stack. Fastify's default sends `err.message` on a 500.
- In Nest the `@Catch()` filter is usually sound and the leak is an earlier `catch` (1c). Check text passed through translation arguments too.
- **Over-returning.** Nest `ClassSerializerInterceptor` with `@Exclude()`; Prisma `select` / `omit`; MikroORM `hidden: true`, `lazy: true`. Projection-first code has no 4c line and can be clean: read the 4e controllers typed `Promise<unknown>` and the `fields:` lists that select a hash.
- **Redaction.** pino `redact` walks the object, not the message text. winston and morgan have none built in.
- **Headers.** Express `x-powered-by`, Next `poweredByHeader`. Fastify sends none.
- **Caching.** Next `force-static`, `revalidate`, `force-cache` or `unstable_cache` with a session read and no user id in the key.
- **Compare.** `crypto.timingSafeEqual` throws on a length mismatch: compare digests.
- **GraphQL.** `introspection: false`, no landing page, `blockFieldSuggestions`.
