---
paths:
  - "**/*.{ts,tsx,mts,cts,js,jsx,mjs,cjs,vue,svelte,astro}"
  - "**/*.{py,pyi,rb,php,go,rs,java,kt,kts,scala,groovy,cs,fs,vb,swift,m,mm,dart}"
  - "**/*.{ex,exs,erl,hrl,clj,cljs,cljc,hs,ml,elm,lua,pl,pm,r,R,jl,zig,nim,cr,c,h,cc,cpp,cxx,hpp}"
  - "**/*.{sql,prisma,graphql,gql,proto}"
  - "**/*.{html,htm,css,scss,sass,less,styl,pcss}"
  - "**/*.{erb,haml,slim,hbs,handlebars,ejs,njk,liquid,twig,cshtml,razor,jinja,jinja2,j2,mustache,pug,mjml,tex}"
  - "**/*.{yml,yaml,json,jsonc,json5,toml,ini,cfg,conf,properties,xml,env,plist,gradle}"
  - "**/migrations/**"
  - "**/migrate/**"
  - "**/alembic/versions/**"
  - "**/prisma/migrations/**"
  - "**/db/migrate/**"
paths-origin: pack-default-6d96769b
name: database-principles
description: Database Principles
kind: rule
pack: database
severity: must
applies-to: database-track, every-code-writing-task-in-database
---

# Database Principles

> **Hard rule.** The schema changes only through reviewed migrations, never `synchronize`, `db push` or `create_all` in production. Every list has a `LIMIT`. Every rule the data must keep lives in the database: a check in code loses the race. No network call inside a transaction.

## Must

- **Schema:** 64-bit or UUID v7 keys; real foreign keys with `ON DELETE` stated and an index that starts with them (Postgres makes none); unique in its true scope (tenant, letter case, soft delete); `NOT NULL` by default; CHECK for states and ranges; instants with a zone; money per `THR-MONEY` (DATA-9).
- **Queries:** bound parameters; tenant and soft-delete filters on every custom one; one read for a list, never one per row.
- **Contended values:** an atomic update, row lock or version check, locks in one order, the whole transaction retried. Every statement uses the transaction's own handle.
- **Connections:** one bounded pool per process, `pool × instances` under the server's limit; statement, lock and idle-in-transaction timeouts all set. A read that must see a fresh write goes to the primary.
- **Migrations:** the engine's lock named, a lock timeout set, indexes built online, breaking changes split across releases, a real `down`.
- **Personal data** has a declared retention period and an erasure path that works. **A backup counts once a restore was tested.**

Method: the matching `ai/patterns/` file.
