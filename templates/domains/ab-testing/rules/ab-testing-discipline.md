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
name: ab-testing-discipline
description: A/B testing & experimentation discipline
kind: rule
---

# Experiments

- **The arm is a hash of experiment, its own salt and a unit the server knows** (user id, or an id it issued and signed). The client is told its arm, never asked.
- **Record exposure where the arm is shown, in every arm, control too.** Inside the assign function it counts people who saw nothing.
- The arm is part of every cache key in front of a varied page.
- Weights and salt never change in a running test: people move between arms. Start a new one.
- Primary metric, guardrails and sample size are written before launch. Stopping at the first `p < 0.05` ships noise.
- Compare the split with the plan before reading the result.

How: `ai/patterns/experiment-assignment.md`. Check: `/audit-experiment`.
