---
description: "Audits video or audio streaming, HLS, DASH, DRM, playback links and encryption keys: who can watch without paying, or why playback stalls, seeks badly or fails in one browser. Follows a stream from manifest to key. Read-only."
allowed-tools: [Read, Grep, Glob, Bash]
---

# /audit-streaming-delivery [<path | stream>]

Can someone watch what they should not, and does it play? Read-only: fetches no real key, decrypts nothing, changes no storage.

List every manifest maker, playback, key, licence and segment route, signing code, CDN and storage setting in the repo, player set-up, and any path that decrypts, downloads or previews. Follow one title of each kind (live, on demand, free, paid): play button, right checked, manifest, segment, key, renewal, end. Write down what each address needs before it answers.

Then put each question to every route. Trailers, previews, downloads, old API versions and admin tools are the ones that go round the check. A finding falls only to the quote that clears it; CDN settings that are not in the repo are Unconfirmed, never assumed.

**!** is a blocker.

**Who can watch**
- W1 ! Does each key, licence and playback route check this viewer's right to **this** title? Safe: the title comes from the key's own record.
- W2 ! Do segments open without a signature, once cached too? Can the next number or folder be guessed?
- W3 ! Can a download, preview, thumbnail or older route give the full title?
- W4 After cancelling, how long does it still play? Is the number of screens checked on the server?
- W5 Is the country taken from a header the viewer can write?

**The key**
- K1 ! A key in the repo, manifest, app, public storage, or a log or trace?
- K2 ! Can the CDN or browser cache a key answer?
- K3 ! Clear-key, or one key for everything, in production?
- K4 The same IV for many segments? One `IV=` in an HLS tag covers all that follow.
- K5 Requests limited and recorded? What is done when a key leaks?

**Decrypted bytes**
- D1 ! Written to storage, a temporary folder, or a shared cache?

**Does it play**
- P1 Ranges: end past the file, last N bytes, start past the file?
- P2 A live playlist cached too long, or a 404 remembered? Finished and live marked right?
- P3 `TARGETDURATION`, `CODECS`, `BANDWIDTH` true? `MEDIA-SEQUENCE` moving?
- P4 Allow rules on manifest, segments **and** key, exact origin with cookies?
- P5 Do relative addresses lose the signature? Does Safari's own player get what it needs?
- P6 What does the viewer see when a key is refused, a token ends in the middle, or the network drops?

## Report

```
## Streaming audit: <NO-GO | GO-UNVERIFIED (n) | GO>   scope=<…>   routes=<n>   files read=<n>/<n>
<route or address>  needs=<what it checks>  cached=<where, how long>  → <OK | FAULT>    ← one row each
Scheme: <none | AES-128 | DRM …>   Key from: <path:line>   Decrypted where: <player | device | server>
<path:line>  <BLOCKER|HIGH|MEDIUM|LOW>  <class | other>  <what someone can take, or what the viewer sees>. Fix: <…>
Unconfirmed: <setting> · <the request that would settle it>
Looked, nothing found: <classes>   Not checked: <class> · <why>
## What to do next
```

NO-GO with any blocker. A line per finding, low ones too, worst first.
