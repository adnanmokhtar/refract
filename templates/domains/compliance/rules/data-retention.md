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

> **Hard rule.** Personal data has a reason, an end date and a way out. Something deletes it when the date comes, the person can get a copy and have it erased, and everyone we sent it to is told.

Which laws apply, and each period, is a decision for the owner or their lawyer. Write it down with its source; never invent one. Tax records run from about 5 to 10 years by country.

## Must

- **List every personal field** in `ai/compliance/pii-inventory.yaml`, in the change that adds it: why we hold it, on what legal basis, until when, counted from which date, who exports it, who erases it. Free text counts: people type card and id numbers into notes.
- **Run the deletion**: a scheduled job per kind of data, in batches, safe to run twice, counting rows. Alert when it did not run or removed nothing where something was due.
- **Really delete.** Hiding a row (`deleted_at`) is a pause. Clear the personal fields at once; remove the row when the pause ends.
- **Keep what the law makes you keep, and only that**: the invoice stays, the phone number on it goes when its own reason ends. Record what was kept, why and until when.
- **Export and erase everywhere**: tables, files, search, cache, queues, warehouse, vendors. A new table joins both in the same change.
- **Answer in time**: one month under GDPR, 45 days under California's law. Check who is asking first: an export sent to a stranger is a breach.
- **List every outside service that gets personal data**, with purpose, country and contract, before the first call.
- **Backups end too.** Give them their own period, and after a restore run the erasures again.
- **Record who looked** at someone else's personal data, and why. Ids only.

## Must not

- Write personal data in logs, error reports, analytics or URLs: they live by another clock and no erasure reaches them.
- Copy production data into tests or a developer's machine unmasked.
- Collect a field because it may be useful.
- Load a tracker, or send marketing, before consent. Saying no is as easy as yes, and stops it at once.
- Let an admin or a script erase by another path than the one the person uses: it skips vendors and legal holds.
- Let `ON DELETE CASCADE` from the user take the invoices with it.
- Edit or delete events in an event store: encrypt the personal part per person and destroy the key (`ai/patterns/gdpr-export-delete.md`).

Shape: `ai/patterns/gdpr-export-delete.md`. Check: `/compliance-audit`.
