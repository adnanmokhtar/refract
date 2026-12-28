---
paths:
  - "**/*.{ts,tsx,mts,cts,js,jsx,mjs,cjs,vue,svelte,astro}"
  - "**/*.{py,pyi,rb,php,go,rs,java,kt,kts,scala,groovy,cs,fs,vb,swift,m,mm,dart}"
  - "**/*.{ex,exs,erl,hrl,clj,cljs,cljc,hs,ml,elm,lua,pl,pm,r,R,jl,zig,nim,cr,c,h,cc,cpp,cxx,hpp}"
  - "**/*.{sql,prisma,graphql,gql,proto}"
  - "**/*.{html,htm,css,scss,sass,less,styl,pcss}"
  - "**/*.{erb,haml,slim,hbs,handlebars,ejs,njk,liquid,twig,cshtml,razor,jinja,jinja2,j2,mustache,pug,mjml,tex}"
paths-origin: pack-default-407ed4eb
name: concurrency-discipline
description: "Backend Rule: independent I/O runs together under a limit, so a request or batch never takes the sum of its calls"
kind: rule
pack: backend
severity: must
applies-to: backend-track, every-code-writing-task-in-backend
---

# Concurrency discipline

> **Hard rule.** Independent outside calls in a request, batch or job run together, with a limit. Waiting for them one by one, starting an unlimited number, and running them in parallel inside a transaction are each refused at review.

- **Ask first**: does this call need the last one's result? Yes: keep it in sequence and say so in a comment. No: run them together.
- **One batch call beats many parallel ones**: `findByIds([...])`, then parallel with a limit, then sequence.
- **The limit names its reason**: the smallest of the connection pool, the provider's rate limit and the open-file limit. Use the helper this project already has. If the client decides how many, cap the list in its validator too.
- **Decide what one failure does**: stop all, or keep the good ones and say which failed.
- **Time**: a timeout per call, below the request's own; cancel the rest after a hard failure.
- **Never in parallel**: queries on one transaction; writes to one key; a race between a database write and a cache write.
- **Leave it alone** when there are three or fewer known calls. Stream a data set too big for memory; a limit does not shrink it.

Converting old code, the limit per kind of resource and the usual traps: `ai/patterns/parallel-io.md`. ESLint `no-await-in-loop` finds candidates in JS and TS only.
