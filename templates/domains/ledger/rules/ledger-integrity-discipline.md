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
name: ledger-integrity-discipline
description: Ledger & money-movement integrity discipline
kind: rule
---

# Ledger and money movement

> **Hard rule.** Money moves only as a posting whose debits and credits are equal per currency, written in one transaction, in integer minor units (`THR-MONEY`), under a unique idempotency key. A posted entry is never changed or deleted: it is reversed by a new posting.

A ledger fault raises no error. The books just stop matching the bank.

## Must

- **Post through one service.** Feature code never writes ledger tables: each extra writer skips a check.
- **Commit all legs and the cached balance together.** A crash between two transactions invents or destroys money.
- **Let the database refuse** what must not happen: unbalanced legs, a second posting for one cause, an edit of a posted row. Code checks miss imports, scripts and the next service.
- **Unique `(tenant_id, idempotency_key)`, the key taken from the cause** (event id, order and leg), not generated at the call. "Look, then insert" loses to two retries at once. The same key with different amounts is an error, not a replay.
- **Lock, read, check, post, in one transaction** for any account that may not go below its limit. A correct balance read without the lock still lets two debits pass.
- **Lock accounts in one fixed order** when a posting touches several, or two transfers deadlock. Under `SERIALIZABLE`, retry the whole transaction on a serialization failure.
- **Take the tenant from the session and check that every account in the posting belongs to it.** Account ids in a request are only claims.
- **Exchange through a clearing account per currency**: each currency balances by itself. Record rate, source and time on the posting.
- **State each account's normal side and its limit**: what may go negative, and how far.
- **Compare on a schedule**: cached balance with its entries, and entries with the bank or provider. A difference is alerted and explained, then corrected by a documented posting.

## Must not

- Use float, or `toFixed` and `parseFloat`, in money arithmetic: the fractions never match the statement.
- Decide a debit from a cache, a replica or an unlocked `SUM`.
- Recompute a reversal from today's fees or rates: mirror the original legs.
- Write the difference into the books to make a comparison pass: that hides its cause.
- Delete entries when a user or tenant is deleted: keep the record, mask the person.
- Swallow a forbidden edit silently in the database: raise an error, so the caller knows.

## Should

- Keep `effective_at` (business date) apart from `created_at`, and close past periods.
- Store the outside reference and `reverses_posting_id` on each posting.
- Alert on a balance under its limit and on any difference.

Example: `ai/patterns/double-entry-ledger.md`. Check: `/audit-ledger`.
