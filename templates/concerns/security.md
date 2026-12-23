---
name: security
description: Cross-cutting exploitability rules for the surfaces the security pack does not reach
kind: rule
concern: C1
---

# Security

## Hard rule

Input is validated **on the far side** of each trust boundary, and every secret has a known place, readers and rotation. C8 Authorization asks at which layer the check is. The security pack covers request-shaped surfaces; these five it does not reach.

## What to look for, by surface

| Surface | The fault |
|---|---|
| `data-pipeline` | the widest credential in the system; a bad transform leaks through a lawful output |
| `event-sourced` | secrets or personal data in events that can never be deleted |
| `ledger` | a balance worked out by the client or from a changeable column; rounding that can be exploited |
| `real-time` | permission checked on connect and never again; no check per message |
| `scheduling` | guessable booking links; calendar feeds with no token |

## The usual miss, by kind of project

- **`server`**: checked on the client and trusted on the server
- **`browser`**: a token in `localStorage`, readable by any script
- **`mobile`**: an API key in the binary
- **`cli`**: a secret as an argument, visible in `ps`

## Fixes

Validate on the server · narrow and rotate the credential · check each message · put a token on public links · keep secrets out of permanent stores.
