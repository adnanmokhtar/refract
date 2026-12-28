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
name: auth-discipline
description: Auth / identity discipline
kind: rule
---

# Sign-in and access

- **Refuse by default**, by a global guard; a public route says so on itself. One policy decides, no role strings in handlers.
- **Owner and tenant are in the query**, on lists, exports, files, sockets, jobs and nested ids too. "Not yours" answers like "not there": 404.
- **Sign-out, password change, removal and a taken role end the session on the server.**
- Refresh tokens work once; reuse ends the family (`THR-TOKEN-TTL`, `THR-PASSWORD-HASH`).
- Join an OAuth account only on an email the provider calls verified.
- A password change by any path voids open reset links; their host comes from settings, not the request.
- Limits slow down, never lock for good: a lock shuts a user out.

How: `ai/patterns/auth-architecture.md`. Check: `/audit-access-control`.
