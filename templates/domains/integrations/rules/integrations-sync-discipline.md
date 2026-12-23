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
name: integrations-sync-discipline
description: Third-party integration & external-sync discipline
kind: rule
---

# Third-party integration and external sync

> **Hard rule.** Vendor credentials are encrypted, belong to one tenant and are never logged. Every vendor call goes through one client with a timeout, bounded retries and a circuit breaker. Every synced write is an upsert on the vendor's id. Everything a vendor sends is checked before use.

## Must

- **Encrypt tokens, keys and signing secrets at rest** (secrets manager or encrypted column) and decrypt only at the call: a database dump must not open every tenant's vendor account.
- **Find the connection by the session's tenant**, never by an id from the request alone: login does not stop tenant A naming tenant B's connection.
- **Refresh before expiry, once per connection**: many jobs refreshing together rotate the refresh token and leave all but one with a dead one. Save the new access token, expiry and rotated refresh token together.
- **A refused refresh (`invalid_grant`) marks the connection `needs_reauth`, commits that, and tells the tenant.** Endless 401 answers tell nobody.
- **One client per vendor**: timeout `THR-RES-TIMEOUT`, retries `THR-RES-RETRY` with jitter, `Retry-After` obeyed, breaker per vendor, and per tenant when the vendor limits by account. Feature code never calls the vendor's URL or SDK directly.
- **Retry a create only with an idempotency key the vendor honours**: a timeout does not say whether it was made.
- **Upsert on `(tenant_id, provider, external_id)`, backed by a unique key**, and ignore an update older than the row: deliveries repeat and arrive out of order.
- **Record an event as processed in the same transaction as its effect**: marked first and then failed is lost for good.
- **Compare with the vendor on a schedule and repair**: webhooks get dropped. Keep `last_synced_at` per connection.
- **Verify a webhook's signature on the raw body first**, then parse it and every API response with a schema.
- **Call vendors from a job**, not while a user waits, unless the answer is what the user asked for (a payment, an address lookup).

## Must not

- Hold a database transaction open across a vendor call: a slow vendor drains the pool.
- Treat a failed or partial listing as "deleted at the vendor": one bad page wipes local rows.
- Log a token, an `Authorization` header or a raw payload. Log connection id, operation, attempt, status.
- Drop an event that fails: park it where it can be replayed.

## Should

- Throttle before the vendor's limit, sharing the count between processes.
- Alert on an open breaker, failed refreshes, rising 429 answers and the number of rows each comparison repaired.
- Write connect, refresh failure, reauthorise and revoke to the audit log.
- On disconnect, revoke the token at the vendor and delete it here.

Example: `ai/patterns/third-party-integration.md`. Check: `/audit-integration`.
