---
name: authorization
description: Cross-cutting authorization rules; at which layer the check lives, and whether every actor path crosses it
kind: rule
concern: C8
---

# Authorization

## Hard rule

Every path that reaches data for someone crosses a permission check, and every check sits at **one layer**. The project records which one in `ai/architecture.md` as `AUTHZ_LAYER: controller | service | repository | policy-object`. A finding is a departure from that layer; no recorded layer is one finding, not many. C1 Security asks whether it can be exploited; this asks where the check is and whether every path crosses it.

## What to look for, by surface

| Surface | The fault |
|---|---|
| `background-jobs` | the guard was on the route that queued the job; the job reads the row with no tenant or owner filter, or a retry runs as nobody |
| `data-pipeline` | reads every tenant and writes derived rows with no scope |
| `event-sourced` | a projection or replay grants what the original command refused |
| `file-upload` | the upload is checked, the download link is unsigned or guessable |
| `analytics` | anyone who can query the store sees every tenant |
| `notifications` | the recipient id comes from the caller, unchecked |
| `compliance` | an export or deletion request is not checked against who asked |
| `multi-tenant` | role and tenant are checked at different layers, so the right tenant with the wrong role reads |

**N/A, with the reason**

| Surface | Reason |
|---|---|
| `i18n` | catalogs are global; a locale is not a permission |

## The usual miss, by kind of project

- **`server`**: a guard on the route, none on the job that does the same write
- **`browser`**: the button is hidden, the endpoint is open. Report "the server does not check", never "add a client check"
- **`mobile`**: the screen is hidden, the sync still pulls the data; links and push payloads enter past the guard
- **`cli`**: a secret in a world-readable file

## Fixes

Move the check to the layer · carry the actor in the payload · scope in the repository · sign the link · record the layer · apply it again on replay. A second check at a second layer is not a fix.
