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
name: settings-config-discipline
description: Settings & configuration discipline
kind: rule
---

# Settings and configuration

> **Hard rule.** Each setting is declared once: type, default, who may set it, who may see it. One function works out the value in force. A value is checked before it is stored. The tenant is part of every read, write and cache key. Secrets are encrypted and never sent back.

## Must

- **Declare every key in one typed list.** A misspelt key or a stored `"false"` (which counts as true) otherwise fails silently.
- **Resolve in one place, in one order**: system default, then organisation, then user, and only where that level may set the key. A policy set by the organisation is a ceiling: a user's choice cannot loosen it.
- **Validate on write, and again on read**: old rows and hand edits exist. For a security key an unreadable value means the strict choice, plus an alert.
- **Give every key a write permission; none declared means nobody.** Check it against the target organisation or user from the session, not an id in the body.
- **Treat a setting that switches off protection as a dangerous action**: sign-in policy, retention, payout account, webhook address. Ask for the password again, and tell the other admins.
- **Encrypt secrets, show only "set" and when**, and let people replace them, not read them. Keep them out of caches, logs, exports and the change history.
- **Cache with tenant (and user) in the key, and clear it after the commit.** Cleared before, a reader puts the old value back. A copy in process memory needs a message to the other instances, or a short life.
- **Record each change** in the same transaction: key, old and new value (secrets as "changed"), who, when, for whom.
- **Ship a new key with a default, and decide what existing customers get.** Keep today's behaviour for them unless the product owner says otherwise. A strict default switched on for everyone can lock them all out.

## Must not

- Merge levels with `??` where the value is used.
- Read a raw JSON column, or environment variables, all over the code. Read the environment once at start and stop if something is missing.
- Send the whole settings object to the browser. Send the keys marked public.
- Save a whole form over newer changes: save the changed keys, and refuse an old version.
- Store a default as if the user chose it. "Not set" and "set to the default" differ when the default changes.
- Work out old invoices with today's setting: copy tax, price and terms onto the record.

## Should

- Use the flag system for gradual release and experiments, settings for lasting choices.
- Remove a key everywhere when it is retired.
- Show where a value comes from ("set by your organisation").
- Say when a change takes effect for running jobs and open sessions.

Example: `ai/patterns/layered-settings.md`. Check: `/audit-settings`.
