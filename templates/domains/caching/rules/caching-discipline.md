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
name: caching-discipline
description: Caching discipline
kind: rule
---

# Caching

The key is the wall between customers.

- **Everything that changes the value is in the key**, from the session: tenant, the reader's role or permissions, language, currency, flags, a version of the value's shape. Guarding the endpoint does not help.
- **Clear after the commit**, never inside it, and clear the lists, counts and totals the record feeds, on every node and the CDN.
- Every entry ends, with jitter (`THR-CACHE-TTL`); one caller loads a hot key.
- Cache down: a short timeout, then the source **with a cap**, or the database falls too.
- An error is never stored as "not found".
- Never cache "allowed", and never decide money, stock or a limit from a cached value.

How: `ai/patterns/cache-aside.md`. Check: `/probe-cache`.
