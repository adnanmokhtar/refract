# Node: what the framework does by default

Read the major version and, for Nest, the adapter in the bootstrap. Row by row: default, then what clears it.

**Nest.** `@Post` answers 201 unless `@HttpCode`. A `@Res({ passthrough: true })` handler that sets no status keeps 201. `@HttpCode(204)` with a returned object sends no body. A returned `null` is an empty 200 on Express and the text `null` on Fastify. A wrong method is 404 on both. Moving from Express to Fastify changes the body limit (100 KB to 1 MiB), the empty JSON body (accepted to 400) and XML (accepted to 415).
**Express 5.** `/:id?`, `/*` and `/:id(\d+)` throw at boot; `/*splat` and `/o{/:id}` are the new syntax. The default query parser reads `?filter[status]=x` as one flat key, so `req.query.filter` is undefined and the list is unfiltered; `app.set('query parser', 'extended')` clears it. Writing to `req.query` is lost. Routing ignores case, so a `req.path` compare can be bypassed. `express.json()` leaves `req.body` undefined for other types. OPTIONS lists `Allow` while the method itself is 404.
**Fastify 5.** `onRequest` hooks run before the body is parsed. A hook or error handler inside a registered plugin misses sibling routes unless wrapped in `fastify-plugin`; one added to the root instance reaches all. An unknown content type is 415 unless `addContentTypeParser('*')` accepts it. Express-only imports (`multer`, `express` types, `@nestjs/platform-express`) do not work under this adapter.
**Koa.** No 405 unless `router.allowedMethods()` is mounted.
**Outbound.** `fetch` and axios follow a 301, 302 or 303 on POST as a GET without the body. `redirect: 'manual'`, `redirect: 'error'` or `maxRedirects: 0` clears it. 307 and 308 keep the method.
**Spec.** `@ApiPropertyOptional()` over a validator that refuses the absent key means the spec says optional and the server says 400.
