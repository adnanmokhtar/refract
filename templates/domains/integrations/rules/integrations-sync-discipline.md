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
name: integrations-sync-discipline
description: Third-party integration & external-sync discipline
kind: rule
---

# Third-party integration and sync

- **One client per vendor**: timeout (`THR-RES-TIMEOUT`), one retry layer (`THR-RES-RETRY`), breaker. A create is retried only with a key the vendor honours.
- **The connection is found by the session's tenant**, its tokens encrypted.
- **One refresh at a time per connection**: parallel ones rotate the token and leave the rest with a dead one. `needs_reauth` is committed before the throw.
- **Upsert on (tenant, provider, vendor's id), unique**, ignoring an update older than the row; the event is marked done in its effect's transaction.
- No transaction stays open across a vendor call.
- **Webhooks get lost: compare on a schedule.** A failed or partial listing never means "deleted".

How: `ai/patterns/third-party-integration.md`. Check: `/audit-integration`.
