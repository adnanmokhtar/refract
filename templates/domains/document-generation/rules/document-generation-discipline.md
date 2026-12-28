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

The program that draws the page is a browser fed with customers' text.

- **Cut its network outside the browser** (container or network rule), scripts off, no app secrets. An `<img>` in a customer's name can otherwise read `169.254.169.254` or `file:///app/.env`.
- **User text is a value, never template source.** Escaping does not cover a link target, style or image address.
- At the time limit kill the browser process: closing the tab may not stop it.
- **An issued document is stored and served again, never drawn again.** Number, date, data and template version are saved at issue; a mistake gets a new document.
- Each download checks this person.

How: `ai/patterns/document-pipeline.md`. Check: `/audit-document-pipeline`.
