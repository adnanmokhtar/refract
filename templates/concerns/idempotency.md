---
name: idempotency
description: Cross-cutting replay-safety rules; running it twice must equal running it once, on every surface that can retry
kind: rule
concern: C9
---

# Idempotency

## Hard rule

Anything that can be delivered, retried or clicked twice has the effect of once. The key comes from the business identity, never from the attempt, the time or a new random value.

## What to look for, by surface

| Surface | The fault |
|---|---|
| `admin` | a delete sent twice removes the user created again since |
| `ai` | a call times out here, succeeds there, and is retried: paid twice, done twice |
| `audit-log` | one action recorded twice, so counts lie |
| `caching` | many callers refill one key at once and repeat the write behind it |
| `file-upload` | a resumed upload stores the file again; the check hashes the request, not the content |
| `i18n` | a repeated import adds keys instead of updating them |
| `multi-tenant` | onboarding run again makes a second tenant and orphans the first |
| `settings` | two writers, one change lost, no conflict shown |
| `streaming-delivery` | each retry issues a new licence to revoke |

## The usual miss, by kind of project

- **`server`**: a key made per attempt
- **`browser`**: the button is disabled instead of the request being safe
- **`mobile`**: the key is made again after a restart
- **`cli`**: the command appends instead of updating

## Fixes

A stable key · upsert · record the effect · compare by content hash · one flight at a time · return the same result. Disabling the button is not a fix.
