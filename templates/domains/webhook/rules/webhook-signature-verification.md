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

> **Hard rule.** Nothing in an incoming webhook is believed before its signature is checked, over the exact bytes received, in constant time. A forged one gets 401 and leaves no trace but a log line. A true one is stored, answered at once, and processed once.

## Must

- **Keep the raw bytes** for this route before any parser. Parsing and writing JSON again changes them, and no signature matches.
- **Follow the provider's own scheme**, best with its library. Most sign the body with a shared secret; Twilio signs the address and form fields; some use a public key.
- **Compare with the platform's constant-time function**, checking the length first: Node's throws on a different length, and the caller gets a 500.
- **Check the signed time** where there is one, so an old message cannot be sent again. That is the first guard against webhook replay; the event id is the second.
- **Store the event under a unique key, then answer 2xx, then work from the stored row.** A crash must leave a row still marked "not done". Recording it as seen and then failing loses it for ever.
- **Choose the key with care**: provider, account and event id. Where one id returns with a new state, as WhatsApp delivery notices do, add the state.
- **Answer 5xx only when it could not be stored.** Then the provider's retry helps. Not all retry: GitHub does not.
- **Expect any order.** For state, ask the provider what is true now, or compare times.
- **Find the tenant from our own record of the provider's account**, after checking. An id used to choose the secret is only a hint until the signature fits that secret.
- **Accept two secrets while changing them.** One per environment, from the secret store.
- **Limit body size** before reading.
- **Compare with the provider's list regularly**: some events never arrive.

## Must not

- Skip the check in development or behind a flag. Sign the fixture.
- Log secrets, full signatures or bodies with personal data.
- Do slow work before answering: the provider gives up, sends again, and the load doubles.
- Let one bad event in a batch stop the rest.
- Take a test event for a live one: check the provider's live flag.

## Sending webhooks

- Sign body and time, with a secret per customer, and give every event an id that stays the same on retries.
- Refuse addresses inside your own network, checked again at sending; do not follow redirects.
- Retry with growing gaps, stop after a written limit, tell the customer, let them send again.

Example: `ai/patterns/webhook-receiver.md`. Try it: `/simulate-webhook`.
