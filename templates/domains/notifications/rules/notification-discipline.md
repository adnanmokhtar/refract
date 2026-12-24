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

# Notification discipline

> **Hard rule.** Every message goes through one send service. It knows the message's category, checks consent and the suppression list, limits the rate, and queues. No feature code calls a provider. Marketing sent as "transactional" to get past an opt-out breaks the law.

## Categories

| Category | Examples | Opt out |
|---|---|---|
| `transactional` | receipt, password reset, code, security alert | no |
| `account` | renewal, failed payment, plan change | limited, with a warning |
| `marketing` | offers, win-back, recommendations | always; needs consent where the law says so |
| `operational` | digests, reports to staff | yes |

Judge by content, not label: a receipt with offers in it is marketing.

## Must

- **Check consent and suppression again just before sending**, not only when queueing: people opt out in between.
- **Record the send before calling the provider, under a unique key for the event, person and channel.** Most providers have no idempotency key, so a retry after a timeout can send twice. Decide per category: repeat a code, never a promotion.
- **Queue it.** Checkout must not wait for, or fail with, a mail provider. Write the job in the same transaction as its cause.
- **Limit per person and channel, and per tenant per day**: one broken loop can mail someone thousands of times.
- **Marketing mail carries a visible unsubscribe link and the headers `List-Unsubscribe` and `List-Unsubscribe-Post: List-Unsubscribe=One-Click`** (RFC 8058). It works without signing in, at once.
- **Marketing texts need prior consent** (US and EU), and STOP words work.
- **Separate marketing from the rest**: other sending domain, other stream or provider. Complaints about an offer must not stop password resets. SPF, DKIM and DMARC on both.
- **Hard bounces and complaints go on the suppression list by address**, from verified provider webhooks.
- **Put nothing private on a lock screen**: no amount, address or order number in a push or text. Details open after sign-in.
- **Escape user text in HTML mail**, and build links from your own configured host, never the request's.

## Must not

- Fall back to another channel for marketing.
- Send a code or a reset by a channel the person never verified.
- Mark a message delivered because the provider accepted it.
- Skip a security message because a translation is missing: send the default language and alert. Marketing may wait.

## Should

- Respect quiet hours in the person's own time zone.
- Watch delivery, bounce, complaint and unsubscribe rates per template, against the provider's own limits.
- Remove push tokens the provider reports as gone.

Example: `ai/patterns/multi-channel-notify.md`. Try it: `/test-notification`.
