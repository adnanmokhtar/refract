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
name: rate-limit-discipline
description: Rate limiting / quotas / throttling discipline
kind: rule
---

# Rate limits

- **One store shared by all instances, counted and expired in one atomic step.** Memory counters multiply the limit; `INCR` then `EXPIRE` can block a caller for ever.
- **Count the key, user or tenant**; for strangers the address, through your own proxies. Anyone can write `X-Forwarded-For`.
- **Sign-in, reset and codes: by address and by account**, before the password hash. Slow down or challenge; a lock lets a stranger shut someone out.
- **Costly calls also get a cap on how many run at once.** Batch items count.
- **Store down: decided per route.** Sign-in, payment and codes fall back to a strict local limit or refuse; never a bare `catch { allow }`.
- 429 with `Retry-After`. Not for billing.

How: `ai/patterns/rate-limiter.md`. Prove: `/probe-limits`.
