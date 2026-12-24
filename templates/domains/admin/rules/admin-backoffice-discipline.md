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
name: admin-backoffice-discipline
description: Admin / back-office discipline
kind: rule
---

# Admin and back office

> **Hard rule.** An admin action is staff acting on somebody else's data. It checks one named capability, writes its audit row in the same transaction, and names the real staff member, even while acting as a user. Reaching across tenants is a capability of its own, never a missing `WHERE`.

## Must

- **One capability per action** (`refunds.issue`, `tenants.delete`), checked on the server in the handler. A hidden button is not a check.
- **Audit row with the change**: actor, capability, tenant and target, before and after, reason, request id. Same transaction; for an outside effect (refund, email) write the intent first and the outcome after. No row, no action. Store: `.claude/rules/audit-log-discipline.md`.
- **Acting as a user**: a separate short session, its own scope, a banner on every page, an end time. Every row says staff member **and** user. Start and stop are audited.
- **Fresh sign-in plus typing the target's name** before anything that cannot be undone. A live session does not prove intent.
- **A cap on every bulk action**, counted where the targets are resolved, and a second person above it. The second person approves the frozen list of ids, not a filter that can match more by then.
- **Tenant scope by default.** Wider reach needs its capability and a mark in the audit row.
- **Named accounts, MFA, and a session and origin apart from the customer app**, so a script injected there cannot reach admin.
- **Personal data masked in lists**, revealed one field at a time, with a capability and an audit row.
- **One wrapper** (`withAdminAction`) does all this, so a handler cannot forget it. Screens a framework generates (Django admin, AdminJS, Retool, a SQL console) go through it too, or are read-only.

## Must not

- Gate on `is_admin` or `role === 'admin'` alone: a support intern then holds the power to delete a tenant.
- Send the audit row without waiting, or after the response: it is lost exactly when something breaks.
- Reuse the user's own session to act as them, or record them as the actor.
- Let a person approve their own proposal.
- Take scope, tenant or permission from the request body.
- `SELECT *` a customer row into a list: hashes, card data and ids come with it.
- Allow password, MFA, payout or consent changes while acting as a user.

Shape: `ai/patterns/admin-action.md`. Check: `/audit-admin-surface`. How capabilities and re-sign-in work: `.claude/rules/auth-discipline.md`.
