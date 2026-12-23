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

# Payment idempotency

> **Hard rule.** A person pays once for one thing, whatever is retried, double-clicked or redelivered. The server computes the amount, in integer minor units with a currency (`THR-MONEY`). Card numbers and security codes never touch our systems.

## Must

- **Save an attempt row before calling the provider, and send its id as the idempotency key.** A retry of that attempt reuses the key; another card or amount is a new attempt. A random key per call protects nothing, and a key made only from the order replays the first decline.
- **Allow one open attempt per order**, held by a unique key or lock: two tabs with two cards are two valid charges to the provider.
- **Our own paying endpoints take an `Idempotency-Key`**, stored per caller with a hash of the body (`THR-TOKEN-TTL`). Same key, same body: same answer. Another body: refused.
- **Treat a timeout as unknown, not failed.** Ask the provider, or retry with the same key (`THR-RES-RETRY`) while the provider still holds it (Stripe v1: at least 24 hours). After that the same key charges again: ask first. "Failed, try again" is how people pay twice.
- **Store a verified webhook under a unique `(provider, event_id)`, then process it from a job** (webhook domain). Each effect must survive a repeat, because a crash can come between store and effect.
- **Move status only from allowed states.** `WHERE status <> 'paid'` lets a late "succeeded" turn a refunded order back to paid.
- **Compare amount, currency and account of every success with the order** before fulfilling. Fulfil on the webhook or a server-side lookup, never on the browser's return.
- **Limit a refund to captured minus refunded and pending, under a lock**, with its own row and key.
- **Collect cards only in the provider's hosted fields.** Keep the token, brand, last four digits and expiry.
- **Compare with the provider daily**, by amount, refunds, disputes and fees included, and alert when the job itself did not run.

## Must not

- Take amount, currency, discount or order owner from the client.
- Charge, refund or capture on a GET.
- Log a full provider response, or keep card fields under any name.
- Mark an order paid by hand without who, why and a record.
- Delete charges with a customer: disputes arrive months later. Mask the person, keep the transaction.

## Should

- Put the provider behind one interface, and keep its codes: declined, needs authentication, our mistake and outage need different answers.
- Tell the buyer what to do next. For lost, stolen or suspected-fraud codes say only "declined".
- Limit attempts per card, person and address: open payment forms are used to test stolen cards.

Example: `ai/patterns/payment-integration.md`. Try it: `/replay-charge`. The books: ledger domain.
