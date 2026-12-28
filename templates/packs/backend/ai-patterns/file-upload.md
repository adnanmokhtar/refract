---
name: file-upload
description: "Receiving files: size, type from the bytes, storage key, serving, and what a signed link or multipart upload moves out of your hands."
kind: pattern
pack: backend
---

# Pattern: File upload

> **Hard rule:** the size is capped before reading, the type is read from the bytes, the server names the object, and nothing is served until it was checked.

1. Cap at the gateway and in the app: `413`. Stream; never hold the whole file.
2. Compare the first bytes (about 4 KB) with an allowed list: `415`. The header and the file name are the client's word.
3. Store under a generated key, outside the web root.
4. Scan files other users will open, before they are marked available.
5. Serve from another origin, with the checked type, `Content-Disposition: attachment` and `X-Content-Type-Options: nosniff`.
6. A form field that decides anything (owner, kind, size) may arrive after the file: do not depend on its place.
7. "Complete" is set after the received bytes match the declared size, never in a `finally`. Completing twice is one effect.

## The three upload shapes — and what each one moves

| | Through the app | Signed link, then confirm | Multipart or tus |
|---|---|---|---|
| Fits | small files, must refuse first | most files the app need not read | large files, weak networks |
| Size | before reading | in the signed policy, not at confirm | per part, and in total at the end |
| Type check and scan | before storing | after: the object is `quarantined` until then | after joining |
| Left behind | nothing | files never confirmed | also unfinished parts |

With the last two the server still names the key when it signs, and both of these are required: a storage rule that deletes unconfirmed objects and unfinished parts, and a row written when the link is signed, so a broken confirm shows in a count.
