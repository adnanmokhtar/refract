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
name: flag-discipline
description: Feature flag discipline
kind: rule
---

# Feature flags

- **A flag never decides permission, tenant, legal duty, security or a paid plan.** Those hold when the flag service does not.
- **The default at each call is the old, safe behaviour**: a client that has not loaded, or lost the service, returns it with no error.
- Ask once per request and hand the answer on, into the job's payload too: two answers in one order mix old and new prices.
- Groups come from a stable id, the whole tenant where people share data.
- What the new path writes, the old path can read; else there is no way back.
- Owner, end date and kind in one list; at 100 percent the losing branch goes.

How: `ai/patterns/feature-flag.md`. Check: `/flag-audit`.
