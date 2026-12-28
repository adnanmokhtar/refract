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
name: search-discipline
description: Search discipline
kind: rule
---

# Search

The index is a copy that knows no tenants or permissions.

- **One client sends every query and adds the tenant filter from the session**, as its own condition: joined to the caller's text, a quote opens it. Role, unpublished and deleted limit too, also in suggestions and facet counts.
- A browser that asks the engine gets a scoped key with the filter inside and an expiry.
- Index after the commit, from a worker that **reads the row again** and waits for the real answer: engines accept a write, then refuse it.
- Timeout, then a capped fallback with the same filters. An empty list says "nothing exists".
- Never decide money, stock or permission from the index.

How: `ai/patterns/search-indexing-strategy.md`. Check: `/search-audit`.
