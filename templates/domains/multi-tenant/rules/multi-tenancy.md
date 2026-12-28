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
name: multi-tenancy
description: Multi-tenancy rules
kind: rule
---

# Multi-tenancy rules

- **One place adds the tenant filter; no context is an error, never "all rows".** A `tenant_id` filter typed by hand is missing on the one query that leaks.
- **Raw SQL, bulk updates, upserts and joins name the tenant themselves**: many ORM scopes miss them.
- The tenant comes from the session. A header only *selects*, after a membership check.
- Unique and foreign keys carry the tenant, or another's parent is accepted.
- One helper puts it in cache, search, file and lock keys; jobs, events and sockets enter the context again.
- `ON DELETE CASCADE` for ordinary data, `RESTRICT` for append-only ledger, audit and event tables.
- A two-tenant test per repository, reads **and** writes.

How: `ai/patterns/tenant-context.md`, `ai/patterns/tenant-data-access.md`. Check: `/tenant-leak-audit`.
