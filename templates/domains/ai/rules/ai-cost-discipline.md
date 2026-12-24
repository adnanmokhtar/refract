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
name: ai-cost-discipline
description: AI cost discipline
kind: rule
---

# AI calls: cost and prompts

> **Hard rule.** Every model call has an output cap, a bounded input, a deadline and a limit on retries, and leaves one row with the tokens the provider reported and the cost at that day's price. The bill grows in silence: one uncapped list, multiplied by every message.

## Must

- **Set the output cap** on every call, sized to the task, room for hidden reasoning included. Then read the stop reason: an answer cut at the cap is not an answer.
- **Bound every list before it enters the prompt**: history, products, search hits, retrieved text. The budgets live in the prompt builder, not at each call.
- **Write the cost once, when the call returns**: input, output, cached and reasoning tokens from the response, times a price table with a date. Reports add rows up; they never price old rows again.
- **Store money exactly** (`NUMERIC` with six or more decimals, or integer micro-units). Rounding to cents loses the whole cost of small calls.
- **Take the cheapest model that passes the evals.** A dearer one has a decision record with the cost before and after.
- **Limit spend per tenant**: warn, then stop, checked **before** the call. A dashboard stops nothing.
- **Retry in one layer only** (`THR-RES-RETRY`), and record failed and abandoned calls too: a refused call is usually free, a timed-out or abandoned one may be billed.
- **Build every prompt in one builder**, fixed text first, outside text last and marked as data.
- **Run `/prompt-eval` before a prompt or model change merges.**

## Must not

- Send passwords, tokens, payment data, or personal data the task does not need: they land in the provider's logs.
- Log whole prompts at `info`.
- Let tokens live only in logs. Logs rotate.
- Trust a token count from the client, or estimate it from characters.
- Price an unknown model at zero: fail, or alert.
- Write a price or a model id outside its one module. Both change; the row's date proves which was live.
- Bill by message count. Calls differ in cost many times over.

Shapes: `ai/patterns/ai-cost-tracking.md`, `ai/patterns/prompt-builder.md`. Check: `/token-audit`. Agents, retrieval, evals and gateways: the ai-engineering pack's rules, when it is installed.
