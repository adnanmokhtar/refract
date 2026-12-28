---
name: rate-limiting
description: "Limits per caller, 429 and its headers, what happens when the counter store is down, and shedding load. Open it for any open or costly endpoint."
kind: ai-pattern
pack: backend
---

# Pattern: Rate limiting and load shedding

> **Hard rule:** every open or costly endpoint has a limit per caller, answers `429` with `Retry-After`, and counts in a shared store. A limit on work in progress protects the whole service.

Costly: login, search, export, report, bulk, upload, model calls. **Not for** private calls with their own budget, or files a CDN serves.

- **Per whom**: address when not logged in (the real one, behind the proxy), user, API key, or tenant plus route. One counter for all tenants lets one of them block the rest. People and automation are two classes.
- **How**: sliding window by default; token bucket when callers rightly come in bursts. A fixed window lets twice the limit through at its edge.
- **Where**: one atomic step in the shared store, with an expiry, on the store's clock. A counter in memory is wrong with two instances.
- **Store down**: allow or refuse, decided per route and written down; refuse for login. Count each time it happens.

`Retry-After` is the standard one; get it right first, on `429` and `503`. `RateLimit-Policy: "default";q=100;w=60` and `RateLimit: "default";r=0;t=30` are still a draft and replace the older `RateLimit-Limit`, `-Remaining`, `-Reset`: send both until no client reads the old. Body: the project's error shape.

**Quota** (per day or month, by plan) is counted apart: `429`, or `402` when paying lifts it.

**Shedding.** Many callers, each within their limit, can still sink you. In front of costly work: a cap on what runs, a cap on what waits, then `503` with `Retry-After`. Take the cap from a real number (pool, downstream) and cite it. Health checks pass; background work is refused first.

Ready parts: `@nestjs/throttler`, `express-rate-limit`, `@fastify/rate-limit` (each needs its Redis store), DRF throttles, `slowapi`, `rack-attack`, Laravel `throttle`, Bucket4j, `Microsoft.AspNetCore.RateLimiting` and `x/time/rate` (one process only).
