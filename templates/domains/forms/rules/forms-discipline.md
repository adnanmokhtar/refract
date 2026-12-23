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
name: forms-discipline
description: Form handling & submission discipline
kind: rule
---

# Forms and what they send

> **Hard rule.** The form helps the user; the server decides. The server checks every field again, takes only the fields it named, and does the work once however often the button is pressed.

The same rules hold for a server action, a JSON call and a classic form.

## Must

- **Check again on the server** with the same schema the page uses, including rules that need the database. Anyone can send without your page.
- **Name each field you take.** `role`, `tenantId`, `ownerId`, `status` and price come from the session or the database. A hidden or disabled field is still the user's.
- **Check the right to this record**, not only to the form: the id in the address or a hidden field is input.
- **Do it once**: a key made when the form opens, unique per user in the database, saved in the same transaction as the work and passed on to the payment provider. A disabled button does not stop a retry or a second tab.
- **Stop forged posts** where the browser signs in by cookie: the framework's own protection, or a check of `Sec-Fetch-Site` or `Origin`, or a token bound to the session. `SameSite` helps and is not enough alone. An API with only a bearer token does not need it.
- **Tell a missing field from an emptied one.** Missing means "leave it". Treating it as empty wipes data the form did not show.
- **Notice a stale form**: send the version it was opened with; a changed record is a conflict, not an overwrite.
- **Limit** body size, text length, number of items and depth, before working on them.
- **Answer per field**, keep what was typed, and move to the first error. Sending the form must be possible with the keyboard.
- **Limit public forms** by address and by account or email, and add a check for robots. Reset and sign-up forms say the same whether the account exists or not.
- **Read money, dates and digits in the user's way** (`1.234,50`, Arabic digits, time zone) into one exact form.

## Must not

- Put the whole body in the model: `Object.assign(user, body)`, `create({...body})`, `Model(**data)`.
- Show users' HTML unless an allow-list cleaned it at the place it is shown.
- Write the body in a log or error report: it holds passwords and personal data.
- Trust a total the page worked out.
- Check a file here: hand it to `.claude/rules/upload-safety.md`.
- Change anything on `GET`.
- Lose an unfinished long form when the session ends.

Shape: `ai/patterns/form-handling.md`. Check: `/audit-form-handling`.
