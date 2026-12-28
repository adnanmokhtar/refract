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
name: scheduling-discipline
description: Scheduling, availability & recurrence discipline
kind: rule
---

# Scheduling, availability and recurrence

- **A future appointment is kept as local time plus IANA zone** (`Africa/Cairo`); the UTC instant is worked out from it. Governments change clock rules: with UTC alone 09:00 becomes 08:00. All-day things are dates.
- **The database refuses the overlap**: an exclusion constraint, or a lock on the resource, then the check. Buffers, live holds and every writer (admin, import, move) meet it.
- **Repeats expand in local time with an RFC 5545 library**, bounded by window and count. Seven days added to an instant drift an hour.
- **Decide the missing and the double hour**: libraries pick silently.
- "Today" is in the resource's zone.
- A reminder checks the booking again before it goes.

How: `ai/patterns/scheduling-availability.md`. Check: `/audit-scheduling`.
