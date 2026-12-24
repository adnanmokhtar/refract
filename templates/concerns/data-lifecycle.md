---
name: data-lifecycle
description: Cross-cutting retention and deletion rules; how long data lives on each surface, and who deletes it
kind: rule
concern: C11
---

# Data Lifecycle / Retention

## Hard rule

Every store has an **owner, a stated lifetime, and code that enforces it**. A surface that cannot say how long its data lives and who deletes it has a finding. C7 Compliance asks which law applies; this asks whether the deletion exists and runs.

## What to look for, by surface

| Surface | The fault |
|---|---|
| `analytics` | raw events with no expiry, kept after consent ends |
| `ab-testing` | exposure rows of finished experiments never dropped |
| `ai` | prompts kept whole with no limit; embeddings outlive their source row |
| `feature-flags` | evaluation logs without bound; targeting lists hold deleted users |
| `forms` | abandoned drafts never expire; attachments left after the submission is deleted |
| `i18n` | old catalog versions pile up; no rule for text users contributed |
| `media-processing` | copies survive the original; originals with location data kept |
| `multi-tenant` | no tenant deletion path, or one that misses tables |
| `notifications` | message bodies kept whole; dead device tokens never removed |
| `public-api` | request bodies logged and kept; usage of revoked keys kept forever |
| `scheduling` | repeating events expanded without bound, never trimmed |
| `search` | deleted documents still in the index; query logs hold user text |
| `webhook` | full payloads kept long after replay is possible |
| `_database` | `deleted_at` set and never purged; archives with no drop; rows orphaned by a missing cascade |

**N/A, with the reason**

| Surface | Reason |
|---|---|
| `rate-limiting` | counters expire by design |
| `caching` | the caching domain already requires an expiry |

## The usual miss, by kind of project

- **`server`**: soft delete written, hard delete never
- **`browser`**: data left in local storage after logout
- **`mobile`**: cloud backups and keychain entries survive logout or uninstall
- **`cli`**: a cache or credential file with no limit and no `--purge`

## Fixes

State the retention · add the expiry job · cascade the delete · remove orphans · drop partitions · redact in place · name the owner. A policy with no job is the finding again.
