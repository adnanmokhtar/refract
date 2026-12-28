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
name: notification-discipline
description: Notification discipline
kind: rule
---

# Notifications

- **One send service** knows the category, checks consent and suppression, limits, queues. No feature code calls a provider.
- **Category by content, not label**: a receipt with offers in it is marketing, and calling it "transactional" to pass an opt-out breaks the law.
- **Consent and suppression are checked again just before the send**: people opt out in between.
- **Record the send under a unique key (event, person, channel) before the call.** After a timeout it may have gone out: repeat a code, never a promotion.
- Marketing has its own sender, one-click unsubscribe headers, and no fallback to another channel.
- No amount, address or order number on a lock screen.

How: `ai/patterns/multi-channel-notify.md`. Try it: `/test-notification`.
