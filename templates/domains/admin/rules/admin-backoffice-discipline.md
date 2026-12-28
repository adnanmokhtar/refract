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

- **One named capability per action** (`refunds.issue`), checked in the handler. `is_admin` alone lets a support intern delete a tenant.
- **The audit row commits with the change** and names the staff member even while they act as a user. No row, no action.
- **Acting as a user** is a new, short, narrow session with a banner, never the user's cookie; it cannot change password, MFA, payout or consent.
- Reach across tenants is a capability, never a missing `WHERE`.
- Bulk is capped; above the cap a second person approves the **frozen ids**, not a filter that can match more by then.
- Generated panels and SQL consoles use the same wrapper, or are read-only.

How: `ai/patterns/admin-action.md`. Check: `/audit-admin-surface`.
