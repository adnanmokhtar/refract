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

A ledger fault raises no error; the books just stop matching the bank.

- **One posting service writes the ledger**: legs equal per currency, all legs and the cached balance in one transaction, integer minor units (`THR-MONEY`).
- **The database refuses** unbalanced legs, a second posting for one cause, an edit of a posted row, with an error.
- **The unique key comes from the cause** (event, order, leg). The same key, other amounts: an error.
- **Lock, read, check, post in one transaction**, accounts in one fixed order. A balance read without the lock lets two debits pass.
- Every account posted to is the session tenant's.
- A reversal mirrors the original legs, never today's fees.

How: `ai/patterns/double-entry-ledger.md`. Check: `/audit-ledger`.
