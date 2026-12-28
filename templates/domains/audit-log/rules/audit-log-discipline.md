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
name: audit-log-discipline
description: Audit-log discipline
kind: rule
---

# Audit log

- **The row commits with the change**, or as an outbox row in it, awaited, never caught and passed over.
- **A refusal or failure gets its own transaction**: the business one rolls back and takes the row along.
- Every path writes it: page, API, job, script, admin panel. Reading the log is recorded too.
- **The app role may only `INSERT` and `SELECT`, and does not own the table**: an owner grants itself back what you revoke.
- Actor, time and tenant come from the server; the IP only through a trusted proxy.
- No secrets, no whole records; a person by id.
- Never `UPDATE` or `DELETE`: a correction is a new row. `logger.info` is no audit log.

How: `ai/patterns/audit-trail.md`. Check: `/audit-trail-verify`.
