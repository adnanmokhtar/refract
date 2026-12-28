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
name: settings-config-discipline
description: Settings & configuration discipline
kind: rule
---

# Settings and configuration

- **Every key is declared once**: type, default, levels, who may set and see it. No write permission declared means nobody. A stored `"false"` counts as true.
- **One function works out the value in force**, never `??` at the place of use. An organisation's policy is a ceiling for its users.
- **Checked on write and on read.** For a security key an unreadable value means the strict choice, plus an alert.
- **Tenant in every read, write and cache key; the cache is cleared after the commit.**
- Secrets are encrypted, never sent back, cached or logged.
- **A new key keeps today's behaviour for existing customers.** A strict default can lock them all out.

How: `ai/patterns/layered-settings.md`. Check: `/audit-settings`.
