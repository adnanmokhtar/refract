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

> **Hard rule.** The key is the wall between customers: whatever changes the value is in the key, taken from the session. A cached value has an end, a write clears it, and the system still answers when the cache is empty or down.

## Must

- **Put everything that changes the value in the key**: tenant, the reader's role or permissions, language, currency, flags, and a version of the value's shape. A key with only an id gives the first reader's view to all the others. Guarding the endpoint does not help.
- **Take tenant and permissions from the session**, never from the request: a caller could name another tenant's entry.
- **Build keys in one place**, used by read, write and clear. Two spellings make a copy nobody clears.
- **Give every entry an end** with some randomness (`THR-CACHE-TTL`), so entries written together do not expire together.
- **Clear after the commit**, never before or inside it: a reader in between puts the old value back. Clear the lists, counts and totals the record feeds, on every node and at the CDN.
- **Guard costly keys**: when one expires, one caller loads and the others wait briefly or get the old value.
- **Survive an outage**: a short timeout on each cache call, then read the source, with a cap on how many do so at once. Without the cap a cache failure becomes a database failure.
- **Keep "not found" for seconds only**, and never keep an error as an empty answer.
- **Show the age** of a cached total or report where people decide by it.
- **Measure** hits, misses, load time and errors per kind of key.

## Must not

- Cache "allowed" or "denied" where another person, or the same person after losing the right, can meet it. Cache the roles, clear them on change, decide on each request.
- Put secrets in a shared cache, or personal data under a key without its owner.
- Tell a user "saved" when only the cache has it.
- Decide money, stock or a limit from a cached value: read the source inside the transaction.
- Let a CDN or browser keep a signed-in answer: `Cache-Control: private` or `no-store`. `Vary` alone is easy to miss.
- Clear with `KEYS pattern*` in Redis: it stops the server while it looks.
- Keep sessions, locks, queues or rate limits in an instance that may evict them. They are not a cache, and each needs its own answer to "what if it is down".

Shape: `ai/patterns/cache-aside.md`. Check: `/probe-cache`.
