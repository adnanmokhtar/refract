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
name: event-sourcing-discipline
description: Event sourcing discipline
kind: rule
---

# Event sourcing

> **Hard rule.** The event log is the truth and only grows. What is written stays readable for ever, in the shape it was written. Everything else can be thrown away and built again from it.

Use it only where history itself is the product. If not, a table with an audit log costs far less.

## Must

- **Append only**, enforced by the database: the application's role may insert and read. An owner can grant itself back what you revoke, so the application must not be the owner.
- **Check the version on every append**: unique (stream, version), and the version you decided on. On a clash load again and decide again; do not resend the old events.
- **Name what happened**, in the past, with meaning: `OrderCancelled` with its reason, not `OrderUpdated`.
- **Put in the event what a reader will need** (the price then, the carrier's name then), and the tenant, the time, who, what caused it. A later look-up gives today's answer.
- **Keep every old shape readable.** A new optional field is fine. A renamed, removed or re-meant field is a new version, with a pure function that turns old into new on reading. Test it on real old events.
- **Make each view repeatable**: write by key, save its position in the same transaction, use the event's time.
- **Give readers an order with no holes.** A serial number is taken before commit: a slow transaction can appear behind a reader that has gone past, and is never read.
- **Prove a rebuild** for each view in a test, and know how long it takes.
- **Version the snapshots**; all of them can be deleted.
- **Encrypt personal fields per person** before the first event. Erasing is destroying the key, then clearing views, snapshots and exports.

## Must not

- Edit or delete a stored event, also in a migration, also for privacy.
- Send mail, call a service or read the clock in `apply` or in a view: a rebuild does it again. Things that act on events keep their own record of what they did, and a rebuild never runs them.
- Pass over an unknown event in silence. The position moves on and the view is wrong for ever: stop, or record it and rebuild.
- Answer screens from the log. Read views, and tell the user when one is behind.
- Change two streams in one step because it is easy. Use a process with a way back (`ai/patterns/saga.md`).
- Decide a rule that must hold (a unique email, a balance) from a view that may be behind.

Shape: `ai/patterns/event-store.md`. Rebuild: `/replay-projection`.
