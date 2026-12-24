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
name: analytics-tracking-discipline
description: Product analytics & event-tracking discipline
kind: rule
---

# Product analytics and event tracking

> **Hard rule.** Every event has a name and typed properties in one tracking plan. Nothing reaches a vendor before consent. No personal data in properties. Who did it comes from the server's session. An event that counts money or a conversion carries a key that makes a second copy harmless. Tracking never delays or breaks the user's action.

## Must

- **One facade** (`analytics.track`) holds the plan check, consent, the property list, identity and the queue. Only it imports a vendor's SDK.
- **Gate the SDK's start, not only its events**: loading it writes cookies and sends a page view by itself. Before an answer, hold or drop; after a "no", stop and clear.
- **Honour an opt-out signal**: Global Privacy Control (`Sec-GPC`) has legal force in some places. Do Not Track is retired, and a stored "no" beats both.
- **Send named properties only**, from the plan. Check what the SDK adds by itself: page URL and referrer (tokens, emails in the query), autocapture, session replay of form fields.
- **Give conversion and money events a stable id** made from the record (`order:<id>:placed`), so a retry counts once. Send them from the server, through the outbox with the record itself.
- **Take user, tenant, role and plan from the session**; the vendor gets a random id made for it, never your row number.
- **Return at once**: a queue with an upper limit and a counter of what it dropped.
- **Sample frequent events** (scroll, polling) and send the rate with them.
- **Add a new version** when an event's meaning changes. A renamed property makes a funnel go flat in silence.

## Must not

- `track(anyString, { ...anything })`.
- Send email, phone, address, name, IP, token, or what a user typed.
- Send health, religion, sexuality or similar facts to a general tool, even as an event name or a page title.
- `await track()` in a request, or inside a transaction.
- Use analytics as the record of who did what. It is sampled, optional and can be deleted: write `.claude/rules/audit-log-discipline.md` rows for that.
- Report revenue from analytics without comparing it with the orders or the ledger.

Shape: `ai/patterns/event-tracking.md`. Check: `/audit-tracking-plan`.
