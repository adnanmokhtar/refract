# Express

Read the major version first. What breaks between 4 and 5 (route syntax, query parser, error forwarding): `http-contract-scan` and `edge-error-scan`, `references/node.md`.

- **4**: a rejected `async` handler is not caught; `express-async-errors` or a wrapper on every route. **5** forwards it to the error middleware. `res.json(status, body)` is gone in 5.
- The error middleware takes four arguments, or Express treats it as an ordinary one, and is registered last. `if (res.headersSent) return next(err)` first.
- `express.json({ limit })` per route; a webhook route takes `express.raw()` before the global parser, or its signature cannot be checked.
- `app.set('trust proxy', <hops>)`: without it every caller has the proxy's address; `true` lets the client name its own.
- `express-rate-limit` counts per process until it has a store (`rate-limit-redis`); its `standardHeaders` option picks which draft of the `RateLimit` headers it writes.
- `ETag`: Express adds a weak one to `res.send` and answers 304 by itself; `If-Match` on writes is yours.
- Streaming: `if (!res.write(chunk)) await once(res, 'drain')`; cancel the source on `res.on('close')`.
- **Routes and spec**: no command lists routes; read the routers and their mount paths. The spec is whatever the project uses (`swagger-jsdoc`, `zod-to-openapi`, `tsoa`); with none there is nothing to compare.
