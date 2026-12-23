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

> **Hard rule.** Every public or costly endpoint has a limit per caller, counted in one store all instances share, in one atomic step, before the work starts. A refused call gets 429 with `Retry-After`. What happens when the store is down is decided per endpoint and written there.

## Must

- **Choose who is counted**: key, user or tenant when known; address only for anonymous traffic. One counter for everyone lets one customer block all others.
- **Count and expire in the same atomic step** (a script or the store's transaction). Read, decide, then write lets parallel calls through. `INCR` followed by a separate `EXPIRE` can leave a counter that never resets, and a caller blocked for ever.
- **Take the address from a trusted proxy only**: use the forwarded header when the direct peer is yours, reading from the right past your own proxies. Anyone can write that header. Count IPv6 by network prefix, since one user owns a whole range.
- **Key on the route's template, not its URL**: `/orders/1` and `/orders/2` are one counter.
- **Limit sign-in, sign-up, password reset, one-time codes and invitations more tightly**, by address **and** by account. By address alone a botnet passes; by account alone a stranger can lock someone out, so slow down or challenge instead of locking.
- **Weigh costly calls**: exports, reports, search, bulk, model calls. Also cap how many run at once per tenant, because ten slow exports fit under any per-minute limit. Count the operations inside a batch or a GraphQL query.
- **Decide the outage.** Sign-in, payment and codes fall back to a strict local limit or refuse; ordinary reads may pass. Either way alert. A bare `catch { allow }` removes protection when it is needed most.
- **Answer 429 with `Retry-After`** and the shared error shape. Send the remaining-quota headers on successes too.

## Must not

- Count in process memory where more than one instance runs, serverless included: the real limit is multiplied, and resets on every deploy.
- Drop, 200 or 500 a refused call.
- Limit after the query or the hash has run.
- Limit provider webhooks so tightly that events are lost (webhook domain).
- Use this counter for billing: that needs exact records (subscriptions domain).

## Should

- Keep limits per plan in the plan's data, not in `if (plan === 'free')`.
- Use a token bucket by default. A fixed window lets twice the limit through at its edge: accept that in writing.
- Be generous per address: offices and mobile networks share one.
- Put a rough limit at the CDN as well, for floods.
- Watch refusals per route, store errors and calls let through. Try a new limit in log-only mode first.

Example: `ai/patterns/rate-limiter.md`. Prove it: `/probe-limits`.
