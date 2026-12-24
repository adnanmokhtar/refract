---
description: "Pattern: Encrypted-segment delivery & decryption — entitlement-gated key/license delivery, per-scheme specifics (HLS AES-128 / SAMPLE-AES / CENC-DRM / clear-key), server-side-decrypt cleartext containment, and KMS-backed key management"
---

# Pattern: Encrypted-segment delivery & decryption

**Use it** when titles are paid, licensed or private, and segments pass through a CDN.

**Not** for public video, and not in place of access checks: with an open key address, encryption only adds a step.

## Choose

| | Gives | Costs |
|---|---|---|
| Signed links only | stops strangers | anyone with a link, until it ends |
| HLS AES-128 | a stolen file is useless without the key | a paying viewer can read the key |
| DRM: Widevine, PlayReady, FairPlay | key stays inside the device's protected part | licence service, device tests, fees |
| Server decrypts and serves | for old encrypted sources | your server carries the video and its risk |

One encrypted copy can serve all three DRM systems (CMAF with `cbcs`). Check older Widevine and PlayReady devices: some know only `cenc`.

## Example: the key endpoint (AES-128)

```ts
// #EXT-X-KEY:METHOD=AES-128,URI="https://api.example.com/keys/7f3c"      no IV: sequence number is used
async function deliverKey(req: Request, res: Response) {
  const session = await playback.verify(req);              // cookie or short token; 401 if none
  const key = await keys.find(req.params.keyId);           // the record says which title it opens
  if (!key || key.titleId !== session.titleId) return res.status(404).end();
  const right = await rights.check(session.viewer, key.titleId, { country: countryOf(req.ip) });
  if (!right.ok) return res.status(403).end();
  await limiter.take(`keys:${session.viewer.id}`);         // many titles in minutes: copying
  audit.add({ viewer: session.viewer.id, title: key.titleId, key: key.id, ip: req.ip });

  const bytes = await kms.unwrap(key.wrapped, { titleId: key.titleId });
  res.set({ 'Cache-Control': 'no-store', 'Content-Type': 'application/octet-stream' });
  return res.end(bytes);                                   // 16 bytes
}
```

- The CDN must not cache this path, whatever its default.
- Safari's own player does not let you add headers to the key request: use a cookie, or a short token in the address (then keep it out of logs).
- Cross-origin: the same allow rules here as on the segments.

## DRM

- The licence request passes through **your** endpoint, which checks the same right, then calls the provider with rules for this viewer: how long, offline or not, which quality on which security level.
- HLS marks FairPlay with `METHOD=SAMPLE-AES` and `KEYFORMAT="com.apple.streamingkeydelivery"`. `SAMPLE-AES-CTR` is for `cenc` content, not FairPlay.
- Packager and licence service know the real key: guard both, and send keys between them through the provider's exchange format, not by hand.
- Separate keys for high quality and for sound, so a weak device never receives the HD key.
- Test on real devices. A browser that plays says little about a television.

## When the server decrypts

```ts
if (!(await rights.check(viewer, seg.titleId)).ok) return res.status(403).end();
res.set({ 'Cache-Control': 'private, no-store', 'Content-Type': 'video/mp2t' });
await pipeline(origin.read(seg), createDecipheriv('aes-128-cbc', await kms.unwrap(seg.key), seg.iv), res);
```

Stream it: no temporary file, no shared cache, no write to a bucket. Do not clear a buffer you just handed to the response; it may not be sent yet.

## Keys

- One per title at least; for live, a new one every so often.
- Wrapped by the key service, used by one role, every use recorded there.
- **A viewer cancels**: their session is not renewed. **A key leaks**: encrypt that title again with a new key and remove the old copies from the CDN. These are different events.

## Prove it

- Key address with no session, another viewer's, one for another title, one just cancelled, from a blocked country: refused each time.
- Ask twice through the CDN: the second is not from cache.
- Search logs and traces of a full playback for the key and token: nothing.
- Download the segments alone: they do not play.
