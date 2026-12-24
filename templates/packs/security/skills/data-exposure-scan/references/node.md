# data-exposure-scan: Node and TypeScript

- **Error handler.** Express 4-argument `app.use((err, req, res, next) => …)`; Nest `@Catch()` filter; Fastify `setErrorHandler`; Next.js route `catch` and `error.tsx`. In Nest the filter is usually sound and the leak is an earlier `catch` (1c). Check text passed through translation arguments too.
- **Debug.** Express with no handler and `NODE_ENV` unset prints the stack. Fastify's default sends `err.message` on a 500.
- **Over-returning.** `res.json(user)`; Nest `ClassSerializerInterceptor` with `@Exclude()`; Prisma `select` / `omit`; MikroORM `hidden: true`, `lazy: true`. Projection-first code has no 4c line and can be clean: read the 4e controllers typed `Promise<unknown>` and the `fields:` lists that select a hash.
- **Redaction.** pino `redact: { paths: ['req.headers.authorization', '*.password'] }` walks the object, not the message text. winston and morgan have none built in.
- **Headers.** `app.disable('x-powered-by')` or `helmet()`; Next `poweredByHeader: false`. Fastify sends none.
- **Caching.** Next `force-static`, `revalidate`, `force-cache` or `unstable_cache` with a session read and no user id in the key.
- **Served folders.** `express.static(dir)`, `useStaticAssets`, `ServeStaticModule`, `@fastify/static`; Next, Vite and CRA `public/`; Angular `assets`; SvelteKit `static/`.
- **Compare.** `crypto.timingSafeEqual` on buffers of equal length; compare digests, so a length mismatch does not throw.
- **GraphQL.** `introspection: false`, no landing page, `blockFieldSuggestions`.
