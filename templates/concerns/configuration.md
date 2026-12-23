---
name: configuration
description: Cross-cutting configuration rules; same value in every environment, one precedence order, and a named owner for who may change it
kind: rule
concern: C6
---

# Configuration

## Hard rule

A value that differs between environments is declared once, resolved in one written order, and validated when set. A value changed at run time names who may change it and where that is recorded.

## What to look for, by surface

| Surface | The fault |
|---|---|
| `admin` | the admin list is in code in one environment and in the database in another |
| `analytics` | a production key in a client bundle; sampling differs silently |
| `audit-log` | what is auditable is code in one module and config in another |
| `event-sourced` | replay switched on by a flag nobody owns |
| `file-upload` | virus scan off in staging, so its path is never tried |
| `forms` | staging accepts what production rejects |
| `i18n` | the list of locales is kept in two places |
| `import` | dry run by default in one environment only |
| `integrations` | a sandbox endpoint left on; tenant keys falling back to a global one |
| `ledger` | rounding or precision set per deployment, so balances differ |
| `moderation` | thresholds tuned in production and recorded nowhere |
| `multi-tenant` | no written order between tenant and global values |
| `payment` | test keys reachable from live code; capture mode differs |
| `public-api` | documented limits are not the enforced ones |
| `reporting` | timeouts and row caps differ, so a report safe in staging stalls production |
| `scheduling` | default time zone in config, database and client |
| `subscriptions` | price ids in code; trial length in two places |
| `workflow` | the transition table is config here and code there |

## The usual miss, by kind of project

- **`server`**: `process.env` read deep in a service
- **`browser`**: a secret in the bundle. It is public: move the decision to the server
- **`mobile`**: remote config that can break a shipped build, with no off switch
- **`cli`**: an undocumented variable. Order: flags, environment, file, default

## Fixes

Declare once · write the order · validate at start · move secrets to the server · name the owner · stop when a value is missing.
