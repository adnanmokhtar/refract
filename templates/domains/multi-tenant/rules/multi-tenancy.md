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

> **Hard rule.** Tenants share tables, so every read and write names the tenant, and the tenant comes from the server's own context, never from the request. No context means an error, never "all rows". One leak is a security incident.

## Must

1. **Every tenant table has `tenant_id NOT NULL REFERENCES tenants(id)` with an explicit `ON DELETE`: `CASCADE` for ordinary tenant data, `RESTRICT` for append-only ledger, audit and event tables**, which offboarding erases by destroying their key (precedence A13).
2. **The filter is added in one place** (base repository, ORM scope), for select, update, delete, count and join. A filter typed by hand in each method is missed once, and that is the leak.
3. **Raw SQL, bulk updates, upserts and inserts name the tenant themselves**: many ORM scopes do not reach them.
4. **Foreign keys between tenant tables carry the tenant**: `(tenant_id, parent_id)` to `(tenant_id, id)`. A plain key accepts another tenant's parent.
5. **Uniqueness is `(tenant_id, natural_key)`**: a global one stops tenant B using a name, and tells B that A has it.
6. **List indexes start with `tenant_id`.**
7. **Queues, schedules, webhooks and sockets enter the context again** from a trusted envelope or a verified signature. It never crosses a process by itself.
8. **Cache, search, file, lock and rate-limit keys are built by one helper that adds the tenant.**
9. **Work across tenants lives in separately named admin repositories** that feature modules cannot inject.
10. **Every new tenant repository has a two-tenant test**: seed A and B, act as A, see and change nothing of B.

## Must not

- Take the tenant from a body, query, path or header. A header or subdomain may *select* one only after membership is checked for the signed-in user.
- Answer 403 for another tenant's record: answer as if it did not exist.
- Add an "internal" method that skips the filter to a normal repository.
- Rely on database row policies instead of the app's filter. Use them as a second layer, where the engine has them.
- Hold tenant data in a module-level variable or singleton: the next request reads it.
- Fall back to a default tenant.

## Should

- Set the context with the platform's own request-local storage and freeze it.
- Keep global tables (countries, currencies) out of the scoped base, on a written list.
- Put the tenant id in every log line.

Examples: `ai/patterns/tenant-context.md` (context), `ai/patterns/tenant-data-access.md` (data access). Check: `/tenant-leak-audit`.
