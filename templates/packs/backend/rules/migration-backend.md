---
paths:
  - "**/migrations/**"
  - "**/migrate/**"
  - "**/alembic/versions/**"
  - "**/prisma/migrations/**"
  - "**/db/migrate/**"
  - "ai/migration/**"
  - "**/*.{ts,tsx,mts,cts,js,jsx,mjs,cjs,vue,svelte,astro}"
  - "**/*.{py,pyi,rb,php,go,rs,java,kt,kts,scala,groovy,cs,fs,vb,swift,m,mm,dart}"
  - "**/*.{ex,exs,erl,hrl,clj,cljs,cljc,hs,ml,elm,lua,pl,pm,r,R,jl,zig,nim,cr,c,h,cc,cpp,cxx,hpp}"
  - "**/*.{sql,prisma,graphql,gql,proto}"
  - "**/*.{html,htm,css,scss,sass,less,styl,pcss}"
  - "**/*.{erb,haml,slim,hbs,handlebars,ejs,njk,liquid,twig,cshtml,razor,jinja,jinja2,j2,mustache,pug,mjml,tex}"
  - "**/*.{yml,yaml,json,jsonc,json5,toml,ini,cfg,conf,properties,xml,env,plist,gradle}"
paths-origin: pack-default-464c2c64
name: migration-backend
description: Backend-specific extensions to migration-discipline — the V1→V2 transposition-trap fingerprints, the port audit axes, and the primitive classes the parity validator counts. Stack examples are illustrative; substitute equivalents from your project's `_extracted-idioms.md`.
kind: rule
pack: backend
severity: must (when a migration layout is detected)
applies-to: backend-track, v1-to-v2-ports
extends: migration/rules/migration-discipline.md
---

# Backend extensions to migration discipline

> **Hard rule.** Code carried from V1 keeps V1's behaviour and takes V2's shape. Code that was right in V1's structure and wrong in V2's is a defect of the port, however well it worked.

Ships only where a migration layout is found. General port rules: `migration-discipline.md`. New code: `backend-principles.md`.

## Backend Transposition Trap fingerprints

Where V2's structure forbids it, each of these is a finding: business logic in a handler (judge what it does, not its length) · SQL built from strings · `SELECT *` for a few fields · a query per row · an outside call in the request where V2 has a queue · a query with no tenant filter · the database used from a controller · a hand-built `Authorization` header between services · a `catch` that hides the failure.

## DI markers

A service-registration marker (decorator, annotation, provider entry, container call) inside the domain or pure-application layer. Read this project's own syntax in `.claude/_extracted-idioms.md § DI / module wiring` and its layers in `.claude/_extracted-codebase.md § Layering`. Neither exists: that is the finding; do not guess from another framework.

## Backend audit axes

Count each on both sides and list every gap. `scripts/validate-migration-artifacts.sh § extract_inventory_primitives` counts the first nine; V2 with under 70% of V1's is drift, and fails a PARITY verdict.

| Counted | List for each |
|---|---|
| `route_handler` | method, path, middleware, statuses |
| `dto_class` | field, type, default, required |
| `auth_guard` | login, role, tenant, rate limit; a guarantee, never softened |
| `validator` | type, length, allowed values |
| `service_method` | what the handler calls |
| `exception_throw` | type, status, body |
| `db_query` | the query, read or write |
| `event_emit` | queue, cache, log, file |
| `unique_guard` | V1's unique key or check → V2's constraint and its conflict answer (`DATA-1`, `DATA-2`); never softened |
| not counted: **tenant isolation** | filter in every query, cache key, event |
| not counted: **transaction boundaries** | begin, commit, rollback, undo |

A green count says nothing about the last two: check them by hand and say so.

## Before writing (Phase 3)

Read V2's best endpoint, two services of the module with their base class, one or two request types with shared validators, and the last migrations. Follow their shape.
