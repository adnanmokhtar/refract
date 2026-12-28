---
name: presigned-upload
description: "Pattern: direct upload to storage by a signed request, checked and moved before anyone can read it"
kind: ai-pattern
---

# Pattern: presigned upload

For user files above a few megabytes, or many of them. A small avatar: a limited stream through the server is simpler. Hours of video or bad networks: parts that can resume.

1. **Ask.** Check the right on the thing the file belongs to, not only a session. Type and size against a list per purpose. Insert `waiting` with our key (`incoming/<tenant>/<id>`, no extension), answer a signed request that fixes key, type and size.
2. **Arrived.** A storage event (may come twice, survives a closed tab) or the client's call; both only queue the check. A sweep picks up what neither reported.
3. **Check**, in a worker with limits: pin the version (`if-match` on the ETag), read the type from the bytes, scan. `unknown` from the scanner throws and is tried again, never let through. Write **the bytes you checked** to a private place the user cannot write, mark ready `WHERE status = 'waiting'`, delete the incoming one.
4. **Read.** Find it inside the tenant, must be ready, check the right, sign for minutes, as an attachment with a cleaned name.

## Facts

- S3 and Google Cloud Storage: a signed form with `content-length-range`. **R2 has no signed form**: sign the exact `Content-Length` of a `PUT`. A signed `PUT` with no length lets someone store 5 GB per link.
- **Parts**: each signed, a storage rule that removes unfinished ones, and the total size checked at the end, since no single rule limits it.
- **Scanners** may say OK above their size limit. On AWS malware is GuardDuty Malware Protection for S3; Macie looks for personal data.
- **Images.** Making a new image from the pixels drops hidden content. Set your own pixel limit; the default in `sharp` is about 268 million. `sharp` drops place data by default, and `.withMetadata(false)` **keeps** it. SVG: refuse, or show only through `<img>`.
- **Archives**: limits on unpacked size, count and paths. Images, PDF, Office and video never open in the web process.
- **A variant's key made by `replace()`** that finds nothing writes every size over one file.
- **Files many people see**: a CDN before the private bucket, with origin access control and signed links or cookies.
- **Limits**: signed requests per user, stored bytes per tenant, origins that may upload.
- **Clean up**: unfinished after a day, files with no record, the file and its copies when the record goes.
- **A file from an address the user gives** is a request from inside (`ssrf-scan`).
