---
paths:
  - "**/*.{ts,tsx,mts,cts,js,jsx,mjs,cjs,vue,svelte,astro}"
  - "**/*.{py,pyi,rb,php,go,rs,java,kt,kts,scala,groovy,cs,fs,vb,swift,m,mm,dart}"
  - "**/*.{ex,exs,erl,hrl,clj,cljs,cljc,hs,ml,elm,lua,pl,pm,r,R,jl,zig,nim,cr,c,h,cc,cpp,cxx,hpp}"
  - "**/*.{sql,prisma,graphql,gql,proto}"
  - "**/*.{html,htm,css,scss,sass,less,styl,pcss}"
  - "**/*.{erb,haml,slim,hbs,handlebars,ejs,njk,liquid,twig,cshtml,razor,jinja,jinja2,j2,mustache,pug,mjml,tex}"
  - "**/*.{yml,yaml,json,jsonc,json5,toml,ini,cfg,conf,properties,xml,env,plist,gradle}"
paths-origin: pack-default-4a839a9c
name: backend-principles
description: Backend Principles
kind: rule
pack: backend
severity: must
applies-to: backend-track, every-code-writing-task-in-backend
---

# Backend Principles

> **Hard rule.** Every HTTP, webhook and queue handler validates its input with a schema, checks login then permission before any logic, and leaves business logic to services. No outside call inside a database transaction.

- **Layers**: handler → service → repository. Services own the transaction; domain code imports no framework.
- **Input**: decode, validate, normalize, authorize, in that order. Bound every size. Bind only listed fields (SEC-01): `id`, role, tenant, owner and price never come from the client, nor from a header.
- **Permission**: closed by default, checked per record; proved by a `403`, not a `401`.
- **Answers**: one success shape, one error shape, typed errors mapped in one place. A create answers `201` with `Location`. No stack, SQL or path to a client.
- **Lists**: default and maximum size, an order ending in a unique column. No N+1 query.
- **Twice is once**: unique keys in the database (DATA-1); a retried write, webhook or message replays the result stored with its key (API-7).
- **Outside calls**: a timeout always (`THR-RES-TIMEOUT`); retries per `THR-RES-RETRY`.
- **Limits**: open and costly endpoints are rate-limited in a shared store (RES-1). No request or user state in process memory (PERF-6). No blocking or heavy work on the event loop.
- **Running it**: settings checked at boot; structured logs with a request id, no secrets; OBS-1 signals per endpoint; clean shutdown.
- **Two writers**: `ETag` with `If-Match`, or a version column. Database write plus event: an outbox.

How, with one example each: `ai/patterns/`.
