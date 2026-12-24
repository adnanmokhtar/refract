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
name: flag-discipline
description: Feature flag discipline
kind: rule
---

# Feature flags

> **Hard rule.** A flag is a fork in the code with an owner and an end date. When the flag service is down, the flag gives the safe answer. A flag never decides who may see or do something.

## Must

- **Give each flag an owner, an end date and a kind** (release, experiment, off switch) when it is made, in one list. Code and list must agree.
- **Write the default at each call**, and make it the known, old behaviour. When the service fails, many clients return the default without an error, also before they have loaded: wait for the load at start-up, and count defaults.
- **Think about the off switch twice.** Switched off in an incident, then the process restarts while the service is down: a default of "on" turns it on again. Keep the last known values on disk or in your own database.
- **Ask once and pass the answer on**: per request, before a loop, into the job's payload. Two answers in one order mix old and new prices.
- **Pick the group by a stable id**: the tenant where people share work, else the user. Never session, IP or a random number.
- **Check the flag on the server too.** Hiding the button leaves the address open.
- **Make the way back real**: data written by the new path must be readable by the old one, or switching off breaks it.
- **Grow in steps** (1, 5, 25, 50, 100 percent) and look at errors and the business number before each. A step too small to show an error proves nothing.
- **Remove it within 14 days of 100 percent**: the losing branch, the `if`, the tests, then the entry in the list. An off switch stays, and is tried from time to time.
- **Test on, off, and service down.**

## Must not

- Use a flag for sign-in, permission, tenant separation, privacy law or a security setting. Those hold when the flag service does not.
- Use a flag for what a customer bought: that is plan data in your database.
- Ask for a flag inside a transaction or per row when the client goes over the network.
- Use an old key again: old clients and old numbers still know it.
- Ship the server key to the browser, or a flag name or rule that tells what is not public yet.
- Send an email address or a name to the flag service when an id does.
- Let anyone change production flags without a record: it is a deploy.

Shape: `ai/patterns/feature-flag.md`. Check: `/flag-audit`. Experiments: `.claude/rules/ab-testing-discipline.md`.
