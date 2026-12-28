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
name: data-pipeline-discipline
description: Data pipeline (ETL / batch / backfill / CDC / warehouse load) discipline
kind: rule
---

# Data pipelines: load, sync, backfill

A wrong pipeline is green while the number is wrong for weeks.

- **A second run changes nothing**: upsert on a unique key with the tenant in it, or replace a whole day in one transaction. Many warehouses accept a primary key and do not enforce it.
- **Save the place after the data**, from the last row read, never the clock.
- **Read by (changed at, id) and a little behind**: on time alone, rows at a batch edge vanish, and late commits are never seen.
- `updated_at` never shows a delete.
- Bad rows are set aside with a reason; too many stop the run.
- Check before publishing; backfill beside the live table.

How: `ai/patterns/batch-pipeline.md`. Check: `/audit-pipeline`.
