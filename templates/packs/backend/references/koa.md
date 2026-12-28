# Koa

Rows were run on Koa 3.2.1 with `@koa/router` 15.7.0; **guide** is the v2 to v3 migration guide. Read the installed version from the lockfile. Koa ships no body parser and no validator.

| Code | Result |
|---|---|
| `app.use(async (ctx, next) => { next() })`, not awaited, before async routes | every async route answers **404**; an async throw crashes the process |
| `ctx.body` set inside a `setTimeout` or a `.then` not returned | **404**: the chain ended first |
| `ctx.status = 200` with no body | 200 `OK` as text |
| `ctx.body = null` | **204** |
| JSON `POST` with no parser mounted | `ctx.request.body` is `undefined`; destructuring it is a 500 |
| `throw new Error(…)`, or an `Error` with `status = 422` | 500 or 422, `text/plain`, message hidden |
| `ctx.throw(422, 'bad qty')` | 422 `text/plain` `bad qty`: 4xx messages are shown |
| `?filter[status]=paid&t=1&t=2` | `{ "filter[status]": "paid", "t": ["1", "2"] }`: brackets are **not** nested, so `ctx.query.filter.status` filters nothing |
| wrong method | 405 with `Allow` only with `router.allowedMethods()` mounted; else 404 |
| `ctx.redirect('back')` on 3 | 302 to the literal `back`; use `ctx.back()` |

- **The first middleware is the error boundary**: `try { await next() } catch (err) { ctx.status = err.status ?? 500; ctx.body = toEnvelope(err) }`. An error thrown before it gets Koa's plain text.
- v3 also drops generator middleware, changes `ctx.throw(status, error, props)` and parses queries with `URLSearchParams` (guide): test query parsing again on upgrade.
- **Routes and spec**: `router.stack` holds each path and method; there is no built-in spec.
