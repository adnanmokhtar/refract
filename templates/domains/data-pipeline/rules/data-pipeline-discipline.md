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

> **Hard rule.** A run that is repeated gives the same rows. A run that stops goes on from where it stopped. Nothing is lost, doubled or changed in silence, and readers never see a half-loaded table.

A wrong pipeline looks healthy: the job is green and the number is wrong for weeks.

## Must

- **Write so that a second run changes nothing**: update-or-insert on a key that is truly unique (tenant included), or replace a whole day or partition in one transaction. Many warehouses accept a primary key and do not enforce it: check for doubles yourself.
- **Save the place after the data**, best in the same transaction. The other order loses a batch at a crash. One saved place per pipeline and per scope: shared between tenants, it skips the second one.
- **Read only what changed**, ordered by (changed at, id), and compare on both. On the time alone, rows with the same time at the edge of a batch are skipped for ever.
- **Read a little behind**: a long transaction commits rows older than the place you saved. Leave a margin or read an overlap again.
- **Know how a delete arrives.** `updated_at` never shows one. Use a change log, a deleted mark, or a regular comparison of ids.
- **Check each row's shape on arrival** and put bad ones aside with the reason and the run. Stop the run when too many are bad: that is a changed source, not bad rows.
- **Stream in batches**; memory stays flat whatever the size.
- **Put late events in the hour they happened**, by computing that hour again. Say how late is too late, and count those.
- **Check before readers see it**: row count against normal and source, no doubles, no unexpected nulls, freshness, sum of money. A failed check keeps yesterday's table.
- **Backfill beside the live table**, compare, swap, keep the old one.
- **Record each run**: window, rows read, written, set aside, result.

## Must not

- Skip a bad row in a `catch` or a filter with no trace.
- Rebuild everything each time by default. A full run is a named option, and a sound one for a small table.
- Let two runs of one pipeline overlap: a schedule, a retry and a person can all start it.
- Take the clock of the worker as the saved place: use what was read.
- Mix tenants in a shared total, or lose the tenant on the way.
- Copy production personal data to a test system unmasked. Mask before it leaves.

Shape: `ai/patterns/batch-pipeline.md`. Check: `/audit-pipeline`. A file a user uploads: `ai/patterns/bulk-import.md`.
