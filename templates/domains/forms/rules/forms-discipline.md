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
name: forms-discipline
description: Form handling & submission discipline
kind: rule
---

# Forms and what they send

- **The server checks every field again with the same schema and takes only named fields.** Role, tenant, owner, status, price and total never come from the body, a hidden field included.
- **One effect per submission**: a key made when the form opens, unique per user, saved in the work's own transaction and passed to the payment provider. A disabled button stops no retry or second tab.
- **A missing field means "leave it"; an empty one means "clear it".**
- The version it was opened with goes along: a changed record is a conflict.
- Cookie session: a defence against forged posts; `SameSite` alone is not one.

How: `ai/patterns/form-handling.md`. Check: `/audit-form-handling`.
