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

> **Hard rule.** A file from a user is hostile until checked. It lands in a private place, with a limit the storage enforces, under a name we made. Nobody else gets it before its content is checked, and then only by a short link after a permission check.

## Must

- **Send large files straight to storage** with a signed request that fixes the key, the type and the size. On S3 and Google Cloud Storage use a signed form with `content-length-range`; R2 has no signed form, so sign the exact `Content-Length` of a `PUT`. Check size again after.
- **Limit small files that pass through the server** while they stream, not after they are in memory.
- **Keep "arrived" and "ready" apart**: waiting, then checked, then ready. Only ready files can be read by others.
- **Check what it is by its bytes**, against a list per purpose. The name and the type the browser sends are the user's words.
- **Move it after the check** to a place the signed request cannot write. Until that request ends, the user can replace the checked file with another.
- **Scan for malware** when other people will open the file. "Too big to scan", "error" and "timed out" are not "clean": some scanners say OK above their size limit.
- **Hand out by a short link** (`THR-TOKEN-TTL`) after checking tenant and right on each request.
- **Serve from another domain than the app**, with `X-Content-Type-Options: nosniff`, and as a download unless it is an image you made yourself. HTML and SVG can hold script.
- **Limit how many**: signed requests per user, stored bytes per tenant.
- **Clean up**: unfinished uploads after a day, files with no record, the file and its copies when the record goes.
- **Limit the origins** that may upload to the bucket.

## Must not

- Make a bucket with user files public, or keep a permanent link.
- Use the user's file name in a key or a path. Keep it as text, and clean it for the download header.
- Take a key or upload id from the client without checking it is theirs.
- Fetch a file from an address the user gives with no guard: that is a request from inside (`ssrf-scan`).
- Unpack an archive with no limit on size, count and paths.
- Open images, PDF, Office or video in the web process. Do it in a job with limits on pixels, pages, time and memory (`.claude/rules/media-processing-discipline.md` where installed).
- Pass photos on with their place and device data. In `sharp` that data is dropped by default, and `.withMetadata(false)` keeps it.

Shape: `ai/patterns/presigned-upload.md`. Try it: `/upload-test`.
