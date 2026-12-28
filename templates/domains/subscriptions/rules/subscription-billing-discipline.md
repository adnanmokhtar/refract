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
name: subscription-billing-discipline
description: Subscription billing discipline
kind: rule
---

# Subscription billing

- **The provider or you run the billing, never both.** If the provider does, each event means "fetch and copy": events come late and out of order. An unknown status changes nothing and alerts.
- **One function decides access** from status, plan, paid time and grace; never a token.
- **A declined renewal starts reminders and grace**, not a lockout. When grace ends, access ends.
- **Billing yourself: one success per subscription and period, a new key for each try.** A key from the period alone replays the first decline.
- Upgrades now, downgrades at the period's end.
- An issued invoice is never edited: credit note.
- "Trial will end" is only a reminder.
- Deleting the account stops the billing.

How: `ai/patterns/subscription-lifecycle.md`. Try: `/simulate-renewal`.
