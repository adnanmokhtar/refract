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
name: payment-idempotency
description: Payment idempotency
kind: rule
---

# Payments

- **Commit an attempt row, then call the provider with its id as the idempotency key.** A random key protects nothing; one made from the order replays its first decline.
- **One open attempt per order**, by unique index: two tabs with two cards are two valid charges.
- **A timeout or unmapped status is unknown, never failed.** "Try again" charges twice.
- Status moves from named states only: `WHERE status <> 'paid'` lets a late success undo a refund.
- Compare amount, currency and account before fulfilling, on the webhook or a server lookup, never on the browser's return.
- Refunds fit in captured minus refunded **and pending**, under a lock.
- Minor units with a currency (`THR-MONEY`).

How: `ai/patterns/payment-integration.md`. Check: `/replay-charge`.
