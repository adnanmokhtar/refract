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
name: moderation-discipline
description: Content moderation & trust-safety discipline
kind: rule
---

# Content moderation

- **Only the author sees content until a verdict**: feed, search, notifications, previews and the direct media URL included. A scanner error holds it.
- **Every edit is scanned again**, and a verdict applies only to the version it judged.
- **Media is matched against known-illegal hashes**, which no "safe" score overrides. A match is blocked, kept as evidence and reported, never just deleted. What must be reported, and how long kept, is counsel's answer in writing.
- Every action, automatic too, has actor or rule version, reason, record, and an appeal someone else decides.
- Reports open a review, never remove by count. The target never learns who reported.

How: `ai/patterns/moderation-pipeline.md`. Check: `/audit-moderation`.
