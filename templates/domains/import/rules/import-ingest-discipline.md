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

> **Hard rule.** An import writes thousands of records at once, so it obeys the same rules as one record typed by hand, stays inside the person's tenant, does no harm when run again, and tells the person what happened to every row.

## Must

- **Run it in a job**, reading the file as a stream. The request saves the file and returns a status to follow.
- **Limit before reading**: bytes, rows, columns, cell length, and for XLSX the unpacked size, because it is a zip.
- **Take the tenant from the session** and put it in the row and in the unique key: `ON CONFLICT (tenant_id, sku)`. Without it one customer's file changes another's product. Look up every id in the file (category, customer) inside the tenant too.
- **Use the same rules as the form**: checks, permissions per field, calculated values, history, events. An import that writes straight to the table is a door past all of them.
- **Check each row and report it** by row number, column and reason. Nothing is dropped in silence.
- **Choose all or part, and mean it.** "All or nothing" needs every row checked before the first is written; stopping at row 9,000 does not take back 8,000.
- **Say what a repeat does**: update by a business key, field by field. Name what an empty cell means (leave or clear), what a missing column means, and that a row missing from the file deletes nothing.
- **Set amounts, do not add them**, unless each row has its own id that is remembered. "+5 stock" twice is +10.
- **Continue after a stop**: position, counts and rejected rows are saved with the batch.
- **Match columns by name**; an unknown or missing one is shown before the start. Find out the encoding and separator: Arabic files from Excel are often Windows-1256.
- **Guard cells you give back**: text that starts with `=`, `+`, `-`, `@`, tab or return runs as a formula when the file is opened.
- **Mark each record with the import** and record who, which file and the counts. That is how it is undone.

## Must not

- Read the whole file into memory, or work through it in the request.
- Trust the file for a tenant, owner, role or status.
- Send ten thousand emails or webhooks because rows changed. Decide it, and tell the person first.
- Overwrite a newer change made by hand without saying so.
- Let one import hold every worker or lock the table others use.
- Keep the file for ever: it is personal data (`.claude/rules/data-retention.md`).

Shape: `ai/patterns/bulk-import.md`. Try a file: `/dry-run-import`. The file itself: `.claude/rules/upload-safety.md`.
