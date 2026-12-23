---
name: compliance
description: Cross-cutting regulatory rules; which regime binds this surface, and whether the obligation is met at the call site
kind: rule
concern: C7
---

# Compliance

## Hard rule

Where a law or contract applies, the code enforces it at the call site; a policy page is not enforcement. Every surface with regulated data names the regime and the enforcing line. C11 Data lifecycle asks whether deletion runs; this asks which rule applies.

## What to look for, by surface

| Surface | The fault |
|---|---|
| `auth` | no lawful basis for profile fields taken at signup; an MFA reset outside the audited flow |
| `file-upload` | files accepted with no class, so health or card data lands in an ordinary store |
| `ledger` | entries edited instead of reversed; no retention per country |
| `media-processing` | location data kept in image copies; face detection with no consent record |
| `multi-tenant` | tenants from different countries in one region, with no residency setting |
| `real-time` | calls recorded or transcribed with no consent; presence kept as a profile |
| `scheduling` | health context in appointments with no tag |
| `settings` | consent stored without its time and the version of the notice |
| `streaming-delivery` | rights checked on the manifest and not on segments; no country block where the licence needs one |
| `webhook` | more fields sent than the agreement allows |

**N/A, with the reason**

| Surface | Reason |
|---|---|
| `i18n` | no personal data in catalogs |
| `caching` | it inherits the regime of what it caches; review the origin |

## The usual miss, by kind of project

- **`server`**: a policy with no enforcing code
- **`browser`**: analytics fire before the consent answer
- **`mobile`**: an SDK starts before consent
- **`cli`**: telemetry on by default

## Fixes

Tag the regime · gate on consent · record the lawful basis · pin the region · store the notice version · enforce at the call site.
