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

# A/B testing and experiments

> **Hard rule.** The arm is a pure function of a hash over experiment, salt and a stable unit the server decided. Exposure is recorded once, where the arm is really shown, for every arm. The sample size is fixed before launch, and the split is checked before anyone reads the result. A broken experiment fails silently: someone ships on noise.

## Must

- **Assign by hash**: `hash(experimentId + salt + unitId)`, so one person sees one arm on every request, device and render, server and client.
- **Take the unit from the server**: the signed-in user id, or an anonymous id the server issued and signed. Tell the client its arm; never ask it.
- **Record exposure where the arm is applied**, control as well as treatment, through the project's tracking layer, once per unit and experiment.
- **Give experiments on one surface or metric one exclusion layer**, so a unit is in at most one of them. Otherwise neither result can be read.
- **Declare before launch**: primary metric, guardrail metrics, smallest effect, sample size, duration.
- **Check the split against the plan** (sample ratio mismatch, SRM) before reading a result. A mismatch makes the result invalid, not "slightly off".
- **Keep a kill switch**: back to control with no deploy.
- **Check consent before enrolling.** No consent: control, no events.
- **Put the arm in the key of every cache** that holds a varied page or response, or one arm is served to everyone.
- **Compute the result by a saved, repeatable query** with the time it was read, inside the tenant.

## Must not

- `Math.random()`, a time seed or a fresh session id in assignment: the person changes arm.
- Read the arm or the unit from a body, query or plain header: anyone can fill one arm.
- Record exposure inside the assign function: it counts people who never saw anything.
- Stop when `p < 0.05` first appears. Repeated looks raise false wins far above the level you set. Use a sequential test if you must look early.
- Change weights or salt in a running experiment: people move between arms. Start a new one.
- Put email, name or free text in experiment events.

A rollout with no comparison is a feature flag, not an experiment.

Shape: `ai/patterns/experiment-assignment.md`. Check: `/audit-experiment`.
