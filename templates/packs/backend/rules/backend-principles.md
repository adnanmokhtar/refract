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
description: "What every backend handler, service and job keeps: layers, input, permission, answers, lists, repeats, outside calls."
kind: rule
pack: backend
severity: must
applies-to: backend-track, every-code-writing-task-in-backend
---

# Backend Principles

> **Hard rule.** Every HTTP, webhook and queue handler validates its input with a schema and checks login, then permission on the record, before any logic. No outside call inside a database transaction.

- **Layers**: handler → service → repository. The service owns the transaction; domain code imports no framework.
- **Input**: bind only listed fields (SEC-01). `id`, role, tenant, owner and price never come from the client, nor from a header. Every size is bounded.
- **Permission**: closed by default; proved by a `403`, not a `401`.
- **Answers**: one success shape, one error shape, typed errors mapped in one place; no stack, SQL or path in them.
- **Lists**: a default and a maximum, an order that ends in a unique column, no N+1 query.
- **Twice is once**: a unique key in the database (DATA-1); a retried write, webhook or message replays its stored result (API-7).
- **Outside calls**: a timeout (`THR-RES-TIMEOUT`); retries per `THR-RES-RETRY`.
- **More than one process**: no request or user state in memory (PERF-6); open and costly routes limited in a shared store (RES-1).
- **Running it**: settings checked at boot; logs with a request id and no secrets; OBS-1 signals; clean shutdown.
- **Two writers**: `ETag` with `If-Match`, or a version column. A write plus an event: an outbox.

How: the matching `ai/patterns/` page.
