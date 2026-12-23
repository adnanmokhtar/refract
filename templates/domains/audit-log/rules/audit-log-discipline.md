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

> **Hard rule.** The audit log says who did what to which thing, when, from where, and how it ended. Rows are only ever added. The row and the change it describes commit together or not at all. It holds no secrets. Someone will read it after a breach or in a dispute, when nothing else can be trusted.

## Must

- **Record** sign-in and failed sign-in, MFA and permission changes, exports and bulk reads, admin overrides, acting as a user, deletes and erasures, and reads of the log itself. On every path: page, API, job, script.
- **Fill every field**: actor (and who acts for them), action from a closed list, target type and id, what changed, outcome (`success`, `denied`, `error`), tenant, request id, IP, client. Actor, time and tenant come from the server, never from the request; IP only through a trusted proxy.
- **Write inside the same transaction** as the change, or as an outbox row in it.
- **Write a refusal or a failure in its own transaction**: the business one rolls back, and the row would go with it.
- **Let the app role only `INSERT` and `SELECT`.** The table belongs to another role, since an owner can grant itself back what you revoke; a trigger also refuses `UPDATE`, `DELETE` and `TRUNCATE`.
- **Make a change visible**: each row carries the hash of the one before it, and the newest hash is signed or copied outside the database on a schedule. A chain alone proves little: who can write the table can compute it again.
- **Clean before saving**: no password, token, card number or key. Name a person by id. Hash with a secret key when you must match on an email; a plain hash of one is guessed in seconds.
- **Keep it for the time your law or contract sets**, written in a decision record. Erase a person by destroying what the id points to, or its key; the row stays.
- **Correct with a new row** that names the old one.

## Must not

- `UPDATE` or `DELETE` an audit row, "processed" flags and clean-up jobs included.
- Send it without waiting, or catch its error and go on.
- Use `logger.info` as the audit log. Logs are sampled and rotated.
- Take a gap in a database sequence as proof of deletion: a rolled-back insert leaves one too. Count inside the locked chain instead.
- Leave jobs and admin tools out because they are internal.

Shape: `ai/patterns/audit-trail.md`. Check: `/audit-trail-verify`.
