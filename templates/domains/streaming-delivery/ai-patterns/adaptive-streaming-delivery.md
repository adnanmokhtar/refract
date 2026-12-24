---
description: "Pattern: Adaptive streaming delivery (HLS/DASH manifests, byte-range/206 segment serving, ABR ladder, live vs VOD, correct cache + CORS, signed delivery)"
---

# Pattern: Adaptive streaming delivery

**Use it** to serve HLS or DASH, live or on demand.

**Not** for short clips where one MP4 with range support is enough, for calls and other sub-second video (WebRTC), or for a hosted video service that serves the manifests itself: then only the signing part is yours.

## Shape

```
player → master playlist → playlist of one quality → segments (CDN, private origin)
                                                  ↘ key or licence, if encrypted
```

Let the CDN and object storage serve bytes. Your application decides who may watch and signs.

## The playlists

```m3u8
#EXTM3U
#EXT-X-VERSION:6
#EXT-X-TARGETDURATION:6
#EXT-X-MEDIA-SEQUENCE:0
#EXT-X-PLAYLIST-TYPE:VOD
#EXTINF:6.006,
seg-00000.ts
#EXTINF:4.200,
seg-00001.ts
#EXT-X-ENDLIST
```

- Each `EXTINF`, **rounded to the nearest whole number**, must not exceed `TARGETDURATION`. It does not change during a live stream.
- **Live**: no `ENDLIST` until it ends, a window of recent segments, and `MEDIA-SEQUENCE` up by one for each segment removed. Keep removed files for at least the window's length; slow players still ask for them. Upload the segment before the playlist names it, and do not let the CDN remember a 404.
- After a break or an advertisement: `EXT-X-DISCONTINUITY`.
- In the master, `BANDWIDTH` is the peak, and `CODECS` must be true, or players choose what they cannot play. Offer a low quality for phones. Cut all qualities at the same moments.
- DASH says the same with `type="static"` or `"dynamic"`. Live players need a correct clock.

## Example: open a playback session

```ts
async function play(titleId: string, viewer: Session, res: Response) {
  const right = await rights.check(viewer, titleId, { country: countryOf(viewer.ip) });
  if (!right.ok) return res.status(403).json({ error: right.reason });
  const session = await sessions.open(viewer.id, titleId, right.maxScreens);   // too many: refused here
  const asset = await titles.asset(titleId);

  // One signed cookie covers manifest, playlists and segments under this folder only.
  for (const [name, value] of Object.entries(cdn.signedCookies({
    resource: `https://media.example.com/v/${asset.folder}/*`, expiresIn: PLAYBACK_TTL,
  }))) {
    res.cookie(name, value, {
      domain: '.example.com', path: `/v/${asset.folder}/`, secure: true, httpOnly: true, sameSite: 'lax',
    });
  }
  return res.json({ url: `https://media.example.com/v/${asset.folder}/master.m3u8`, session: session.id });
}
```

The player calls `/sessions/:id/renew` before the cookie ends; that is where a cancelled right or a third screen is noticed. Player on another site: cookies may be blocked, so put the signature in the path, or write signed addresses into the playlist per viewer (then do not share that playlist's cache).

## Headers

| | `Content-Type` | `Cache-Control` |
|---|---|---|
| HLS playlist, finished | `application/vnd.apple.mpegurl` | minutes |
| live playlist | same | `max-age` about half a segment |
| DASH manifest | `application/dash+xml` | same split |
| segments | `video/mp2t`, `video/mp4` | `public, max-age=31536000, immutable` |

`public` on segments is right only if the CDN checks the signature on every request, cached or not. With cookies: exact `Access-Control-Allow-Origin`, `Allow-Credentials: true`, `Vary: Origin`. Expose `Content-Range` and `Content-Length`.

## Ranges, if you serve bytes yourself

Use the framework's file sender. If you must write it: `bytes=0-` and `bytes=500-999` give 206; an end past the file is **cut to the file**, not refused; `bytes=-500` means the last 500; 416 only when the start is past the end; for several ranges a plain 200 is allowed.

## Prove it

- `curl -r 0-99`, `-r -100`, `-r 0-999999999`: 206 with the right `Content-Range`.
- A segment address without the cookie, after it is in the CDN's cache: 403.
- Seek, change quality, and lose the network in hls.js and in Safari.
- An hour of live: no stall, window moves.
- Apple's `mediastreamvalidator` or another checker: no errors.
