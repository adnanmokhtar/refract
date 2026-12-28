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
name: performance-principles
description: Performance Principles
kind: rule
pack: performance
severity: must
applies-to: performance-track, every-code-writing-task-in-performance
---

# Performance Principles

> **Hard rule.** A change made for speed MUST carry a before and an after from one harness (p50, p95, p99, rate, memory, errors), beyond the noise of three unchanged runs. No better for user and server: revert it.

## Must
- Profile first. "It got slow": compare with the last good state (deploy, migration, data, plan, hit ratio).
- Lists have a maximum page size; deep ones use a cursor.
- Related rows are read in one batch, never per row; a test pins the statement count at two data sizes.
- A row is read once per request, again only inside the transaction that changes it. Select what you return.
- Independent reads run together outside a transaction, capped below the pool.
- Filter, join and sort columns have an index the plan uses. An empty poll is cheap.
- A cache has an expiry or clearing path, a size limit, one load per key, and tenant and user in the key.
- A screen's requests are counted. Hidden tabs do not poll; typing debounces and cancels.
- Input stays within INP 200 ms at the field p75 (`inp-responsiveness`).
- A faster path returns the same answers, no staler.

## Must not
- Hold a transaction or a lock across an outside call.
- Block the event loop: sync I/O, heavy CPU, a regex or log line per item.
- Leave a call without a timeout, or a fan-out or queue without a limit.
- Answer a growing heap with memory or restarts (`memory-growth-scan`).
- Claim capacity from a laptop (`load-test`).
