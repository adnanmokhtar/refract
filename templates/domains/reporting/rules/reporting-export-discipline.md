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
name: reporting-export-discipline
description: Reporting & export discipline
kind: rule
---

# Reports and exports

> **Hard rule.** Every report query is limited to the caller's tenant and permissions, taken from the session. A large export runs as a job, reads row by row, and writes to a private file. The numbers match the books, and say when they were taken.

## Must

- **Put tenant and permission in the query itself**, summary tables and views included. Endpoint access alone still lets one forgotten filter export another customer's data.
- **Run anything that can grow in a job** and answer with its id. A slow request times out, the user presses again, and three workers build one file.
- **Make a repeated request find the same job**, by a unique key of tenant, **user's visible columns and scope**, filters and time. A key without permissions hands a manager's file to a clerk.
- **Read in pages by key or a database cursor**, constant in memory. A deep `OFFSET` rereads all it skips and repeats rows when data moves.
- **Keep it off the main database's working connections**: a replica or warehouse where there is one; always a separate small pool and a statement timeout.
- **Read a long export at one moment**, and print it on the file. A page read later otherwise shows a different world.
- **Bound the dates**, with a default and a maximum. Days start and end in the business's time zone, as `>= start` and `< next start`.
- **List the columns.** `SELECT *` publishes the next one added. Mask or leave out personal and cost columns by permission.
- **Stop spreadsheet formulas**: text that begins with `=`, `+`, `-` or `@` runs when a colleague opens the file.
- **Add money as integers per currency** (`THR-MONEY`); never add two currencies.
- **Record who exported what**: columns, filters, row count, moment.
- **Give out the file from private storage**: check permission on click, then sign a short link (`THR-TOKEN-TTL`). Delete files on a schedule.
- **Limit exports running at once per tenant** (rate-limiting domain).

## Must not

- Take the tenant from the request.
- Send a partial file as if it were complete.
- Show a cached or replica number as live.
- Define one figure twice: two screens will disagree.

## Should

- Prepare heavy dashboard figures ahead, show "as of", and have a way to rebuild them.
- Say what each figure counts: refunds, cancellations, tax, tests.
- Compare totals with the source regularly.
- Write CSV as UTF-8 with a byte-order mark if people open it in Excel; keep long ids and phone numbers as text.
- Check permission again when a scheduled report is sent: people leave.

Example: `ai/patterns/report-generation.md`. Check one: `/profile-report-query`.
