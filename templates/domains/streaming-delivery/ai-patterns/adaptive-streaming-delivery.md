---
description: "Pattern: Adaptive streaming delivery (HLS/DASH manifests, byte-range/206 segment serving, ABR ladder, live vs VOD, correct cache + CORS, signed delivery)"
---

# Pattern: Adaptive streaming delivery

To serve HLS or DASH, live or on demand. Not for short clips where one MP4 with range support is enough, for sub-second video (WebRTC), or for a hosted video service: there only the signing part is yours.

The CDN and private object storage serve bytes. Your application decides who may watch and signs.

## The playlists

- Each `EXTINF`, **rounded to the nearest whole number**, must not exceed `TARGETDURATION`, which does not change during a live stream.
- **Live**: no `ENDLIST` until it ends, a window of recent segments, and `MEDIA-SEQUENCE` up by one for each segment removed. Keep removed files for at least the window's length; slow players still ask for them. Upload the segment before the playlist names it, and do not let the CDN remember a 404. A finished one has `ENDLIST` and `PLAYLIST-TYPE:VOD`.
- After a break or an advertisement: `EXT-X-DISCONTINUITY`.
- In the master, `BANDWIDTH` is the peak, and `CODECS` must be true, or players choose what they cannot play. Offer a low quality for phones. Cut all qualities at the same moments.
- DASH says the same with `type="static"` or `"dynamic"`. Live players need a correct clock.

## A playback session

1. Check the right to this title: paid, country from the address, age. Open a session row, refused above the allowed number of screens.
2. Answer with the master address and a **signed cookie for that title's folder only** (`resource: …/v/<folder>/*`, `Path` the same, `Secure`, `HttpOnly`): it covers manifest, playlists and segments, relative addresses included.
3. The player calls `renew` before the cookie ends; that is where a cancelled right or a third screen is noticed.

Player on another site: cookies may be blocked, so put the signature in the path, or write signed addresses into the playlist per viewer (then do not share that playlist's cache).

## Headers

| | `Content-Type` | `Cache-Control` |
|---|---|---|
| HLS playlist, finished | `application/vnd.apple.mpegurl` | minutes |
| live playlist | same | `max-age` about half a segment |
| DASH manifest | `application/dash+xml` | same split |
| segments | `video/mp2t`, `video/mp4` | `public, max-age=31536000, immutable` |

`public` on segments is right only if the CDN checks the signature on every request, cached or not. With cookies: exact `Access-Control-Allow-Origin`, `Allow-Credentials: true`, `Vary: Origin`, on manifest, segments **and** key; missing on the key alone breaks only encrypted titles. Expose `Content-Range` and `Content-Length`.

**Ranges, if you serve bytes yourself**: use the framework's file sender. Else: an end past the file is **cut to the file**, not refused; `bytes=-500` means the last 500; 416 only when the start is past the end; for several ranges a plain 200 is allowed.

Prove: `curl -r 0-99`, `-r -100`, `-r 0-999999999` give 206 with the right `Content-Range`; a segment without the cookie, once cached, is 403; seek, change quality and lose the network in hls.js and in Safari; an hour of live without a stall; Apple's `mediastreamvalidator` finds no errors.
