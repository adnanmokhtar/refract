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
name: public-api-discipline
description: Public / external API contract discipline
kind: rule
---

# Public / external API contract

> **Hard rule.** Whatever a third party can call is a promise. Every response names the fields it sends; the stored record is never sent as it is. A live version only gains things. A change that can break a caller goes into a new version, with a published end date for the old one.

"Public" means called by code we do not release: partners, installed mobile apps, customer scripts. An internal endpoint counts once it can be reached from outside.

## Must

- **Build every response in a mapper that lists its fields.** Otherwise the next column added (cost, password hash, internal note) is published by itself.
- **Put the version in the path or a header**, never "latest": a caller cannot pin what has no name.
- **Treat these as breaking**: a field removed, renamed or retyped; an optional input made required; stricter checks; another status or error code; another default or sort order; a new value in a list of values callers were told is complete.
- **Announce an ending** with the `Deprecation` and `Sunset` headers, a link to the guide, and a message to the keys still using it.
- **Page every list** by cursor, with a server maximum (`THR-PAGINATION`).
- **Use one error shape** (`THR-ERR-ENVELOPE`) with stable codes and a request id. A failure is never a 200.
- **Give keys scopes, an expiry and instant revocation; store only a hash** and show the secret once. Two keys must work side by side during rotation.
- **Check the object belongs to the caller's account** on every id, and answer 404 when not. A valid key proves who calls, not what is theirs.
- **Accept an `Idempotency-Key` on every create or charge.** Reserve it before the work, per account (not per key, or rotation breaks a retry), with a hash of the body.
- **Validate body, query and path before domain code**, and copy named fields only: a caller will send `role`, `status` and `tenantId`.
- **Limit calls per key** (rate-limiting domain).
- **Keep the OpenAPI file true.** CI compares it with the routes both ways and fails on a breaking difference without a new version.

## Must not

- Send personal or internal fields to a key whose scope does not cover them: leave them out, do not send null.
- Put a stack trace, SQL or internal host in an error.
- Accept a key in the URL: it lands in logs and histories.
- Leave a reachable route out of the documents: someone will build on it and nobody will warn them.
- Start a new version for an optional field.

## Should

- Use opaque public ids; counting ids show volume and invite guessing.
- Record key, version, route and status per call, so you know who still uses the old version.
- Apply the same promise to outgoing events (webhook domain).
- Send large exports to a job (reporting domain).

Example: `ai/patterns/public-api-contract.md`. Check: `/audit-api-contract`.
