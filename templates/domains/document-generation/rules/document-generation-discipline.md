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
name: document-generation-discipline
description: Document generation discipline (PDF / DOCX / print)
kind: rule
---

# Making documents (PDF, DOCX, print)

> **Hard rule.** The program that draws the page is a browser fed with customers' text. It gets no network, no local files and no scripts, data goes in as values and never as template, and an issued document is stored and served again, never drawn again.

## Must

- **Cut the network outside the browser**: a container or network rule that lets nothing out, plus a filter on page requests that allows only bundled files. Chrome has no "disable network" flag. An `<img>` in a customer's name can otherwise read `169.254.169.254`, an inside service or `file:///app/.env`.
- **Turn scripts off** in the page (`setJavaScriptEnabled(false)`) and keep Chrome's own sandbox on. `--no-sandbox` is only for a container that is already closed.
- **Use fixed, reviewed templates with automatic escaping.** Data goes in as values. Escaping protects text, not a link target, a style or a script: allow only `https:` links, and no user values in CSS.
- **Bundle fonts and images** and check the text you print: a font without Arabic prints boxes. Set language, direction, time zone and currency; never take the server's.
- **Draw in a job**, except something small with a short limit. The request returns a status.
- **Limit before and during**: rows and image sizes before drawing; time, memory and pages while drawing. At the limit kill the browser process: closing the tab may not stop it.
- **Freeze what was issued**: number, date, data and template version are saved at issue, and the file is stored with its hash. A new template never changes an old invoice. A mistake is fixed by a new document that points to the old one.
- **Add money in whole minor units** from the saved lines, and compare with the ledger's total.
- **Store privately under the tenant.** On every download check that this person may read this document, then give a link that ends soon (`THR-TOKEN-TTL`). Record who made it and who took it.

## Must not

- Build a template from user text: `compile(userText)`, `renderString(...)`, `+ name +`. That runs code on the server.
- Switch escaping off for a user's field (`{{{ }}}`, `|safe`, `|raw`).
- Open an address the user gave (`page.goto(url)`).
- Use `new Date()` or a live price while drawing an issued document.
- Send an open link by email, or name files by a number one can count.
- Share one browser context between tenants.
- Start new work on `wkhtmltopdf`: it is archived and gets no security fixes.

Shape: `ai/patterns/document-pipeline.md`. Check: `/audit-document-pipeline`.
