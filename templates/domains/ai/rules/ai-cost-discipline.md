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

# AI calls

- Every call has an output cap, a deadline and one retry layer (`THR-RES-RETRY`). Read the stop reason: an answer cut at the cap is no answer.
- **Bound every list in the prompt** (history, hits, products) in the one builder: fixed text first, outside text last and marked as data.
- **One row per call, failed and abandoned ones too**, with the provider's token counts and the cost at that day's price. An unknown model is an error, never zero.
- Cost is stored exactly: rounding to cents loses small calls whole.
- The tenant's limit is checked **before** the call. A dashboard stops nothing.
- A prompt or model change runs `/prompt-eval` before it merges.

How: `ai/patterns/ai-cost-tracking.md`, `ai/patterns/prompt-builder.md`. Check: `/token-audit`.
