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

> **Hard rule.** Whoever gets the key gets the film. Each key, licence and signed playback link is given only after checking that this viewer may watch this title now. Keys live in a key service, never in the repo, manifest, log or a public file. Decrypted video never lands where others can fetch it.

Covers everything from the manifest to the player. Making the segments belongs to the media-processing domain.

## Must

- **Check the right to this title on every key, licence and playback token**: paid, in this country, of age, within the number of screens. "Signed in" only proves who asks.
- **Take the title from the server's own record of the key id**, not from a second parameter the caller can change: a right to title A must not open B's key.
- **Fetch keys from a key service when needed**, one per title at least, over TLS, answered with `no-store`.
- **Protect the segments too.** Signed cookies or signed addresses from a private origin, checked by the CDN before it answers from cache. A signature on the manifest does not pass to the relative addresses inside it.
- **Keep playback tokens short, tied to viewer and title**, and renew them while playing. That is how a cancelled subscription stops; changing the key would stop everyone.
- **Answer `Range` correctly** or let a CDN do it, else seeking downloads from the start.
- **Cache by kind**: segments long, since they never change; a live playlist for less than one segment; keys and decrypted bytes never.
- **Allow the player's origin on manifest, segments and key**, named exactly when cookies are used. Missing on the key alone breaks only encrypted titles.
- **Give each segment its own IV.** In HLS leave `IV` out, so the sequence number is used: an `IV` in the tag applies to all segments that follow.
- **If the server decrypts**, stream the bytes to that viewer only, marked `private, no-store`. Encrypt again before storing.
- **Limit and record key requests**: one account asking for the whole catalogue is copying it.

## Must not

- Log a key, a token or a licence body.
- Use clear-key, or one key built into the app, and call it protection.
- Enforce country, screens or age in the player.
- Put `EXT-X-ENDLIST` on a live playlist that goes on, or leave it off a finished one.

## Should

- Say honestly what each scheme gives. With AES-128 a paying viewer can save the key; only DRM makes that hard, and none stops a camera.
- Use DRM when contracts ask for it, and allow high quality only where the device keeps keys in hardware.
- Watch start time, stalls and refused keys by title and country.

Examples: `ai/patterns/adaptive-streaming-delivery.md`, `ai/patterns/encrypted-segment-delivery.md`. Check: `/audit-streaming-delivery`.
