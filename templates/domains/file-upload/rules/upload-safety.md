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
name: upload-safety
description: Upload safety rules
kind: rule
---

# File uploads

- **Storage enforces the size**, not the form: a signed form with `content-length-range`, or a `PUT` signed with its exact length.
- **"Arrived" is not "ready".** Type is read from the bytes, malware scanned where others open the file; "too big to scan" and "error" are not "clean".
- **Move the file after the check** to a place the signed request cannot write, or the user swaps it.
- Our own key, never the user's file name; an upload id from the client is checked to be theirs.
- Private bucket; a short link (`THR-TOKEN-TTL`) after checking tenant and right each time.
- Served from another domain, `nosniff`, as a download: HTML and SVG run script.

How: `ai/patterns/presigned-upload.md`. Try it: `/upload-test`.
