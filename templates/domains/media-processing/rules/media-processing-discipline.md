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

> **Hard rule.** Bytes a user supplied are decoded only in a worker with no network, no root and hard limits on memory, CPU and time. The bytes decide the format, never the client's type or file name. What you serve is a fresh encode with metadata removed, private, behind a short-lived signed URL.

A decoder is a large C program reading an attacker's file. Scan, size limit and storage of the upload come before this rule (file-upload domain).

## Must

- **Queue the work**; the request returns a job id. One large picture on the request thread stalls everyone.
- **Sniff the leading bytes against an allowlist** and pass that format to the decoder by name, so it cannot guess another.
- **Check size from the header before decoding**: width, height, pixels times frames, duration. A tiny file can unpack to gigabytes. Headers lie, so limit the run too: output size, output length, wall time.
- **Restrict the tool.** ImageMagick: a `policy.xml` that denies every coder and delegate, then allows the few you use. ffmpeg: protocols limited to what reads the input, demuxers to the accepted containers (`-protocol_whitelist`, `-format_whitelist`): a playlist inside an "mp4" can open other local files or addresses.
- **Run the tool with an argument list, never a shell string.**
- **Remove all metadata, video included**: GPS in a phone picture or clip is someone's home. Apply the orientation first, or pictures turn sideways.
- **Draw SVG to pixels in the worker**, or sanitise it and serve it from another origin: served raw it is script on your site.
- **Take sizes from a fixed list**, not from the request: one upload must not start fifty encodes.
- **Key the job by tenant, source hash and variant list**: retries reuse the result, and one tenant never receives another's job.
- **Store under a tenant prefix in a private bucket; check ownership before signing** (`THR-TOKEN-TTL`).

## Must not

- Serve the original as a "variant".
- Give the worker cloud credentials wider than its own prefix, or a route to the metadata address.
- Retry a job killed for a limit: it will be killed again. Mark it failed and say why.
- Leave the worker's scratch files behind after a crash.

## Should

- Limit queued jobs per tenant.
- Pin tool and image versions and update them quickly: decoder faults are frequent and reachable.
- Log source hash, variant, sizes, duration and kill reason; alert on a rise in kills.

Example: `ai/patterns/media-pipeline.md`. Check: `/audit-media-pipeline`.
