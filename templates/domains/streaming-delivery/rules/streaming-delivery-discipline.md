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
name: streaming-delivery-discipline
description: Must / must-not for serving adaptive media streams (HLS / DASH / CMAF) and for encrypted-segment delivery + decryption (AES-128 / SAMPLE-AES / CENC-DRM / clear-key). Covers manifest + byte-range correctness, entitlement-gated key/license delivery, server-side-decrypt cleartext containment, and key management.
kind: rule
---

# Streaming delivery and segment decryption

- **Every key, licence and playback link checks this viewer's right to this title**: paid, country, age, screens. "Signed in" is not a right.
- **The title comes from the server's record of the key id**, or a right to title A opens B's key.
- **Segments are signed too, checked by the CDN before its cache answers.** A signature on the manifest does not reach the relative addresses inside it.
- Playback tokens are short and renewed while playing, so a cancelled viewer stops.
- Keys: `no-store`, never logged. Decrypted bytes: that viewer only.
- No `IV` in an HLS key tag, or all following segments share it.
- Clear-key is not protection.

How: `ai/patterns/adaptive-streaming-delivery.md`, `ai/patterns/encrypted-segment-delivery.md`. Check: `/audit-streaming-delivery`.
