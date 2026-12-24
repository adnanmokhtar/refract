---
name: file-upload
kind: pattern
pack: backend
---

# Pattern: File upload

> **Hard rule:** the size is capped before reading, the type is read from the bytes, the server names the object, and nothing is served until it was checked.

## Rules

1. Cap at the gateway and in the app: `413`.
2. Read the first bytes and compare with an allowed list: `415`. The header and the file name are the client's word.
3. Stream; never hold the whole file in memory.
4. Store under a generated key, outside the web root. Never the client's name or path.
5. Scan files other users will open, before they are marked available.
6. Serve from another origin, with the checked type, `Content-Disposition: attachment` and `X-Content-Type-Options: nosniff`.
7. A form field that decides anything (owner, kind, size) may arrive after the file: do not depend on its place.
8. "Complete" is set after the received bytes match the declared size, never in a `finally`. Completing twice is one effect.

```ts
const head = await peek(part.file, 4100);
const kind = await fileTypeFromBuffer(head);
if (!kind || !ALLOWED.has(kind.mime)) throw new UnsupportedFileError();    // 415
const key = `${tenantId}/${newId()}.${kind.ext}`;                          // ours, not the client's
await storage.put(key, limitBytes(part.file, MAX_BYTES), kind.mime);       // streamed, 413 over the cap
```

## The three upload shapes — and what each one moves

| | Through the app | Signed link, then confirm | Multipart or tus |
|---|---|---|---|
| Fits | small files, must refuse first | most files the app need not read | large files, weak networks |
| Size | before reading | in the signed policy, not at confirm | per part, and in total at the end |
| Type check and scan | before storing | after: the object is `quarantined` until then | after joining |
| Left behind | nothing | files never confirmed | also unfinished parts |

With the last two, both are required: a storage rule that deletes unconfirmed objects and unfinished parts, and a row written when the link is signed, so a broken confirm shows in a count.

## Detectors (cite-or-halt)

1 no size cap · 2 type trusted from header or name · 3 whole file in memory · 4 client's name used as path · 5 served from the app's origin without the headers · 6 no scan on shared files · 7 nothing clears unconfirmed uploads · 8 the client names the key when the link is signed.
