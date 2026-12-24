---
name: presigned-upload
description: "Pattern: direct upload to storage by a signed request, checked and moved before anyone can read it"
kind: ai-pattern
---

# Pattern: presigned upload

**Use it** for user files above a few megabytes, or many of them: the bytes never pass through your server. **Not** for a small avatar, where a limited stream through the server is simpler, and not where content must be changed before it is stored at all. For hours of video or bad networks use parts that can resume.

```ts
const LIMITS = {
  "product-image": { max: 25 * MB, types: ["image/jpeg", "image/png", "image/webp"] },
  "invoice":       { max: 50 * MB, types: ["application/pdf"] },
} as const;

// 1. Ask. Permission on the thing the file belongs to, not only a session.
async function start(session: Session, dto: { purpose: Purpose; ownerId: string; type: string; size: number; name: string }) {
  await requireCan(session, "attach", dto.purpose, dto.ownerId);
  const limit = LIMITS[dto.purpose];
  if (!limit.types.includes(dto.type) || dto.size > limit.max) throw new UploadRefused();
  const id = newId();
  const key = `incoming/${session.tenantId}/${id}`;                 // our name, no extension
  await uploads.insert({ id, tenantId: session.tenantId, ...dto, key, status: "waiting" });
  return { id, ...(await createPresignedPost(s3, {
    Bucket: INCOMING, Key: key, Expires: 300,
    Conditions: [["content-length-range", 1, limit.max], ["eq", "$Content-Type", dto.type]],
    Fields: { "Content-Type": dto.type },
  })) };
}

// 2. Storage says "arrived" (event, may come twice), or the client does. Both only queue the check.

// 3. Check, in a worker with limits.
async function check(id: string) {
  const u = await uploads.find(id);
  if (!u || u.status !== "waiting") return;                         // second event
  const head = await s3.head(INCOMING, u.key);                      // pin this version
  if (!head) return;
  const file = await downloadLimited(INCOMING, u.key, { ifMatch: head.etag, max: LIMITS[u.purpose].max });
  const real = await detectType(file);                              // by bytes
  if (!real || !LIMITS[u.purpose].types.includes(real)) return refuse(u, "type");
  const scan = await scanner.scan(file);                            // "clean" | "infected" | "unknown"
  if (scan === "unknown") throw new ScanUnavailable();              // try again; never let it through
  if (scan === "infected") return refuse(u, "infected");
  const finalKey = `files/${u.tenantId}/${u.id}`;
  await s3.put(PRIVATE, finalKey, file, { contentType: real });     // the bytes we checked, where the user cannot write
  await uploads.markReady(u.id, { key: finalKey, type: real, size: head.size });   // WHERE status = 'waiting'
  await s3.delete(INCOMING, u.key);
}

// 4. Read.
async function link(session: Session, id: string) {
  const u = await uploads.findFor(session.tenantId, id);
  if (!u || u.status !== "ready" || !(await can(session, "read", u))) throw new NotFoundError();
  return signGet(PRIVATE, u.key, { expiresIn: 300, disposition: attachment(cleanName(u.name)) });
}
```

## The choices

- **Event or call from the client.** The event survives a closed tab. Use both: the call makes it feel fast. A sweep picks up what neither reported.
- **Images.** Making a new image from the pixels also drops hidden content. Set your own pixel limit; the default in `sharp` is about 268 million. SVG: refuse it, or show it only through `<img>`.
- **Malware scan.** A scanner in your own network, or your cloud's. On AWS that is GuardDuty Malware Protection for S3; Macie looks for personal data, not malware.
- **Files many people see.** A CDN in front of the private bucket, with origin access control and signed links or cookies.
- **Large files.** Parts, each signed, and a storage rule that removes unfinished ones. Check the total size at the end: no single rule limits it.
- **Encryption.** S3 encrypts new objects by itself since January 2023. Choose your own key when a contract asks for it.

## What goes wrong

| Seen | What it does |
|---|---|
| signed `PUT` with no length | someone stores 5 GB per link |
| ready when the client says "done" | others open it before the check |
| checked in place | swapped after the check |
| variant key made by `replace()` that finds nothing | every size writes over the same file |
| `files/<id>/url` checks only a session | another tenant's documents |

Rule: `.claude/rules/upload-safety.md`.
