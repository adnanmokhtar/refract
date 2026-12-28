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
name: job-design
description: Job design rules
kind: rule
---

# Background jobs

A job will run twice, run late, or run after its record is gone.

- **Queue only what is committed**: an outbox row in the same transaction. `save()` then `queue.add()` loses jobs, or runs them for orders that do not exist.
- **Every outside call carries a key made from the business act, the same on every try.** The try number in it makes each retry a new charge.
- Set tries, backoff and a time limit (`THR-RES-RETRY`): defaults run from never to for ever.
- The lock or visibility time outlasts the work.
- Catching the error and returning marks lost work done.
- The payload holds ids and the tenant; its old shape still waits in the queue.

How: `ai/patterns/queue-producer-consumer.md`. Look: `/inspect-queue`.
