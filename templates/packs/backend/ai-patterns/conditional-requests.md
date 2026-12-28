---
name: conditional-requests
description: "Two people editing one record: ETag, If-Match, 412 and 428, and turning them on without breaking clients. Not for create-only records or a single writer."
kind: ai-pattern
pack: backend
---

# Pattern: Conditional requests

> **Hard rule:** a record two people can edit sends an `ETag` and its writes require `If-Match`: a match writes, a stale one is `412`, none is `428`. "Last write wins" needs the product owner's word.

**Not for** create-only records, or one writer; then write down who the writer is and what would change that.

- The tag comes from a version column, not a hash of the body, when there is one. A weak tag (`W/"…"`) serves reads only.
- The check and the write are one statement: `UPDATE … SET version = version + 1 WHERE id = ? AND version = ?`; no row changed means 412. Reading first and writing after leaves the race open.
- Send the new tag with a successful write.

**Turning 428 on is a breaking change** for clients that exist: send tags and honour `If-Match`; count, per client, who sends it; require it when all do, or in a new version. A new route requires it from the start.

**The test:** both read v7, one writes, the other must get 412.
