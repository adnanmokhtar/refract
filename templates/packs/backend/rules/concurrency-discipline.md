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
description: "Independent outside calls in a request, batch or job run together under a limit that names its reason."
kind: rule
pack: backend
severity: must
applies-to: backend-track, every-code-writing-task-in-backend
---

# Concurrency discipline

> **Hard rule.** Independent outside calls in a request, batch or job run together, with a limit. One by one, unlimited, or in parallel inside a transaction: refused at review.

- **One batch call beats many parallel ones**; then parallel with a limit; then sequence. A call that needs the last one's result stays in sequence, with a comment that says so.
- **The limit names its reason**: the smallest of the connection pool, the provider's rate limit and open files. The client decides how many: cap the list in its validator too.
- **Decide what one failure does**: stop all, or keep the good ones and say which failed.
- **Time**: a timeout per call, below the request's own; cancel the rest after a hard failure.
- **Never in parallel**: queries on one transaction; writes to one key; a database write and its cache write.
- **Leave alone** three or fewer known calls. A set too big for memory is streamed; a limit does not shrink it.

Converting old code: `ai/patterns/parallel-io.md`.
