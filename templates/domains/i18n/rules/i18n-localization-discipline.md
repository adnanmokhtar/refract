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
name: i18n-localization-discipline
description: Internationalization & localization discipline
kind: rule
---

# Languages, regions and direction

- **One message per whole sentence, with named values**; glued parts cannot be translated. `alt`, `aria-label`, email, SMS, PDF and server errors count too.
- **The library picks the plural form.** Arabic has six; `n === 1` is wrong.
- **A job writes in the receiver's language and time zone**, not the sender's.
- Notices store the key and values, not finished text.
- Format with language, time zone and currency given; decimals come from the currency (JPY 0, KWD 3).
- The language comes from a fixed list, never into a path, and splits the cache.
- Layout by start and end; phones, codes and names in `<bdi>`.
- A translation is never run as HTML.

How: `ai/patterns/message-catalog.md`. Check: `/scan-i18n-coverage`.
