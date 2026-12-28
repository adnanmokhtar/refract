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
name: media-processing-discipline
description: Media processing & transcode discipline
kind: rule
---

# Media processing: decode, transcode, thumbnails

A decoder is a large C program reading an attacker's file.

- **Decode only in a worker** with no network, root or wide credentials, and hard limits on memory, CPU and time set outside the tool.
- **Leading bytes decide the format**, against an allowlist, and the decoder is told it.
- Check pixels times frames and duration from the header. Headers lie: limit the run too.
- **ffmpeg needs protocol and demuxer whitelists, ImageMagick a deny-first `policy.xml`**: a playlist inside an "mp4" opens local files.
- **Every output is a fresh encode without metadata, video too**; never raw SVG or the original.
- Job key and storage hold the tenant; sizes come from a fixed list.

How: `ai/patterns/media-pipeline.md`. Check: `/audit-media-pipeline`.
