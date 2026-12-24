---
name: logging
description: Cross-cutting rules for what is written to logs; content, correlation, volume and cost
kind: rule
concern: C5
---

# Logging

## Hard rule

For every log line: **what is in it, who can read it, what it costs, how it joins the rest of the request**. No personal data, secret, token or user text goes in whole; the log store is no more open than the database; busy paths are sampled; every boundary carries a correlation id. C3 Observability asks whether you can tell it broke.

## What to look for, by surface

| Surface | The fault |
|---|---|
| `file-upload` | file names logged unescaped, so lines can be forged; full storage paths |
| `media-processing` | location data and signed links in tool output |
| `multi-tenant` | no tenant id on the line, or one tenant's support staff reading another's |
| `notifications` | whole message bodies and recipients |
| `rate-limiting` | one line per refusal, so a flood floods the log bill |
| `scheduling` | subjects and attendees, with health or legal context |
| `search` | whole user queries |

## The usual miss, by kind of project

- **`server`**: request and response bodies logged whole
- **`browser`**: an auth response in `console.log`
- **`mobile`**: a token in the device log, personal data in a crash report
- **`cli`**: secrets printed by a verbose flag and kept by CI

## Fixes

Redact · sample · add the correlation id · escape user text · narrow access · stop logging bodies.
