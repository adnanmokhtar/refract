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
name: data-retention
description: Data retention
kind: rule
---

# Personal data: keep, show, delete

- **A new personal field joins `ai/compliance/pii-inventory.yaml`, the export and the erasure in the same change.** Free text counts: people type card and id numbers into notes.
- Which law applies, and each period, is the owner's or lawyer's decision, written with its source. Never invent one.
- **`deleted_at` is a pause, not a deletion.** A watched job clears the fields when the date comes.
- Erasure reaches files, search, cache, queues, warehouse, vendors, and runs again after a restore.
- Keep what the law makes you keep and only that: the invoice stays, its phone number goes. No cascade from the user takes the books.
- None in logs, error reports, analytics or URLs.

How: `ai/patterns/gdpr-export-delete.md`. Check: `/compliance-audit`.
