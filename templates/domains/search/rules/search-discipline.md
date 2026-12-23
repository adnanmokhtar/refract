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

> **Hard rule.** The search index is a copy that knows nothing of tenants or permissions. Every query, suggestion and count is limited to what the caller may see, by a filter built from the session. The index is updated after the commit, by a worker. If the engine is down, the page still works.

## Must

- **Send every query through one client that adds the tenant filter** as its own condition, not by joining text with the caller's filter. A quote or bracket in user text can otherwise open it. Direct use of the engine's library elsewhere is a leak waiting.
- **Apply the other limits too**: role, owner, unpublished, deleted. Suggestions, facet counts, "popular searches" and similar items leak as well as results do.
- **When the browser asks the engine directly**, use the engine's scoped keys with the tenant filter inside and an expiry. Never an admin key.
- **Index from the outbox or a committed event.** Inside the request, a slow engine slows every save; before the commit, a rollback leaves a ghost.
- **Have the worker read the row again** and write by a stable id, so repeats and wrong order end right. Gone or hidden: delete from the index.
- **Wait for the engine's real answer.** Many accept a write first and refuse it later.
- **Send a list of chosen fields.** Not the whole record: costs, notes and personal data end up in a store with weaker access.
- **Set a timeout and a fallback**: a simple, limited database search, or a clear "search is not available". An empty list says "nothing exists". The fallback has the same filters, and a cap, or it takes the database down too.
- **Limit page size and depth** (`THR-PAGINATION`), query length, and facets to a named list.
- **Be able to rebuild from the database** into a new index, then switch. Writing over the old one keeps deleted items for ever.
- **Index and query each language with its own analysis.** In Arabic, forms of alef, ta marbuta and diacritics must match.

## Must not

- Put user text into the engine's query language or a pattern with a leading wildcard.
- Spread ranking numbers through feature code: keep them in one file.
- Log raw queries where they hold names or phone numbers.
- Decide money, stock or permission from the index: it is late.

## Should

- Put searches across tenants in a separately named admin service, with a record of who used it.
- Check a ranking change against a fixed list of real queries.
- Watch delay from save to visible, failed writes, empty results and fallback use. Compare counts with the database daily.
- Start with the database's own text search; add an engine when it is measured too little.

Example: `ai/patterns/search-indexing-strategy.md`. Check: `/search-audit`.
