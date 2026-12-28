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
name: workflow-discipline
description: Workflow / state-machine discipline
kind: rule
---

# Workflow and state machine

- **Moves are one table, (state, event) → state, made by one function.** `status = 'shipped'` in a script, import or bulk update skips check, history and messages.
- **The current state is checked in the same statement or under a lock, and changed rows are counted.** Read, check, save lets two approvals through.
- **A repeat is recognised by its own id first**: the row may have moved on.
- **State, history and outbox messages commit together.**
- **No state claims what has not happened**: "paid" waits for the money.
- A waiting state has an owner and a limit, counted from entry.
- A new state reaches every reader first: filters, reports, screens.
- Payment and delivery: two statuses.

How: `ai/patterns/state-machine.md`. Check: `/audit-state-machine`.
