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

> **Hard rule.** One party runs the billing, the provider or you, never both. Access is worked out on the server from the subscription as it is now. Each period is paid once. A failed renewal starts reminders and a grace time, not a lockout.

Money, keys and provider calls: payment domain. Receiving events: webhook domain. This file adds what repeats.

## Must

- **If the provider bills, copy its state.** On each event fetch the subscription and store what it says: events arrive late and out of order. A local `status = 'active'` is overwritten by the next one, or hides that nobody pays.
- **Map every provider status**, first payment not finished and paused included. Unknown: no change, and an alert.
- **Decide access in one function**: status, plan, end of paid time, grace. Not from a token or the browser: both are old after a downgrade.
- **Keep access through the grace time**, tell the customer at each step, and end it when grace ends.
- **If you bill yourself: one row per subscription and period, one success allowed.** Each new try is a new payment attempt with its own key. A key made from the period alone returns the first decline for ever.
- **Move up now, move down at the end of the paid time**, unless the product owner says otherwise. Store the planned change, show it, and make sure something applies it.
- **Work out part periods in whole minor units with one written rounding rule.** What is left in the customer's favour becomes credit; it is not cut to zero.
- **Say when a trial ends and what it will cost before it converts.** The "trial will end" event comes days early: it is a reminder, not the start of payment.
- **Never edit an issued invoice.** Correct it with a credit note. Tax is fixed when issued.
- **Count usage once**, by an id per event, into the period it happened in; decide what late usage does.
- **Record revenue changes once per change**, by the change's id. "Subscription, period and type" loses a second upgrade in one month.
- **Stop billing when the account is deleted.**
- **Compare with the provider daily**: status, plan, period, amount; and find paying customers without access.

## Must not

- Lock everyone out because the provider is unreachable: use the last known state for a while.
- Hold trials to one per email: addresses are free. Add card, company or phone.
- Change an existing customer's price without the notice and consent their terms ask for.
- Make leaving harder than joining. Several countries forbid it.

## Should

- Keep plan contents in data, by version, so old customers keep what they bought.
- Ask the provider for a preview and show exactly that before a change.
- Test with the provider's clock tool, not by waiting a month.

Example: `ai/patterns/subscription-lifecycle.md`. Try it: `/simulate-renewal`.
