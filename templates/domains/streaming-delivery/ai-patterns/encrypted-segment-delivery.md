---
description: "Pattern: Encrypted-segment delivery & decryption — entitlement-gated key/license delivery, per-scheme specifics (HLS AES-128 / SAMPLE-AES / CENC-DRM / clear-key), server-side-decrypt cleartext containment, and KMS-backed key management"
---

# Pattern: Encrypted-segment delivery & decryption

When titles are paid, licensed or private, and segments pass through a CDN. It does not replace access checks: with an open key address, encryption only adds a step.

| | Gives | Costs |
|---|---|---|
| Signed links only | stops strangers | anyone with a link, until it ends |
| HLS AES-128 | a stolen file is useless without the key | a paying viewer can read the key |
| DRM: Widevine, PlayReady, FairPlay | key stays inside the device's protected part | licence service, device tests, fees |
| Server decrypts and serves | for old encrypted sources | your server carries the video and its risk |

Say honestly which one you have; none stops a camera. One encrypted copy can serve all three DRM systems (CMAF with `cbcs`). Check older Widevine and PlayReady devices: some know only `cenc`.

## The key endpoint (AES-128)

`#EXT-X-KEY:METHOD=AES-128,URI="https://api.example.com/keys/7f3c"`, no `IV`: the sequence number is used.

In order: playback session (401) → key by id, whose own record names the title, equal to the session's title (404) → the right, checked again now (403) → limit per viewer, since many titles in minutes is copying → audit row → unwrap in the key service → 16 bytes, `Cache-Control: no-store`, `application/octet-stream`.

- The CDN must not cache this path, whatever its default.
- Safari's own player does not let you add headers to the key request: use a cookie, or a short token in the address (then keep it out of logs).

## DRM

- The licence request passes through **your** endpoint, which checks the same right, then calls the provider with rules for this viewer: how long, offline or not, which quality on which security level.
- HLS marks FairPlay with `METHOD=SAMPLE-AES` and `KEYFORMAT="com.apple.streamingkeydelivery"`. `SAMPLE-AES-CTR` is for `cenc` content, not FairPlay.
- Packager and licence service know the real key: guard both, and send keys between them through the provider's exchange format, not by hand.
- Separate keys for high quality and for sound, so a weak device never receives the HD key.
- Test on real devices. A browser that plays says little about a television.

## When the server decrypts

Check the right, then stream origin → decipher → response, marked `private, no-store`: no temporary file, no shared cache, no write to a bucket; encrypt again before storing. Do not clear a buffer you just handed to the response; it may not be sent yet.

## Keys

- One per title at least; for live, a new one every so often. Wrapped by the key service, used by one role, every use recorded there.
- **A viewer cancels**: their session is not renewed; changing the key would stop everyone. **A key leaks**: encrypt that title again with a new key and remove the old copies from the CDN.

Prove: the key address with no session, another viewer's, one for another title, one just cancelled, from a blocked country: refused each time; asked twice through the CDN, the second is not from cache; the key and token appear in no log of a full playback.
