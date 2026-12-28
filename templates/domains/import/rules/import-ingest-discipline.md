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
name: import-ingest-discipline
description: Bulk import & data-ingest discipline
kind: rule
---

# Importing files of data

- **The tenant is from the session, in the row and in the unique key** (`ON CONFLICT (tenant_id, sku)`), and ids in the file are looked up inside it. Else one customer's file changes another's product.
- **Each row passes the same service as the form**: checks, field permissions, calculated values, history, events.
- Every refused row is reported by number, column and reason.
- "All or nothing" checks every row before writing the first.
- **Say what a repeat, an empty cell and a missing column do.** A missing row deletes nothing. "+5 stock" twice is +10.
- A streamed job, limits before reading, XLSX's unpacked size too.
- Cells given back are guarded against formulas.

How: `ai/patterns/bulk-import.md`. Try a file: `/dry-run-import`.
