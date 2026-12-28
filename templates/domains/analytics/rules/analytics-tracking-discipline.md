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
name: analytics-tracking-discipline
description: Product analytics & event-tracking discipline
kind: rule
---

# Product analytics

- **One facade, one typed plan.** Properties are named, never `{ ...object }`. Look at what the SDK adds by itself: page URL and referrer (tokens, emails), autocapture, replay of form fields.
- **Consent gates loading the SDK, not only its events**: loading alone writes cookies and sends a page view.
- **Money and conversion events** go from the server, through the outbox, with a stable key made from the record (`order:<id>:placed`).
- User, tenant and role come from the session; the vendor gets a random id, not your row number.
- Tracking returns at once, never awaited in a request or transaction.
- Analytics is no audit log and no source for revenue.

How: `ai/patterns/event-tracking.md`. Check: `/audit-tracking-plan`.
