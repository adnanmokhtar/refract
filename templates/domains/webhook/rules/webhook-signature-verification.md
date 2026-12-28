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
name: webhook-signature-verification
description: Webhook signature verification
kind: rule
---

# Webhook signature verification

- **Nothing is believed before the signature fits the raw bytes received**, by the provider's own scheme, in constant time. Re-serialised JSON never matches. Check the length first: Node's compare throws. No skip in development.
- **Check the signed time** against replay.
- **Store the event under a unique key, answer 2xx, then work from the row.** Marked "seen" before the work, a crash loses it for ever.
- **The key: provider, account, event id, plus the state** where one id returns with a new one (WhatsApp delivery notices).
- 5xx only when it could not be stored. Not all retry: compare with their list.
- The tenant comes from our record of the account.
- Expect any order.

How: `ai/patterns/webhook-receiver.md`. Try: `/simulate-webhook`.
