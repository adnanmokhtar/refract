---
description: "Reviews all packages before a release or a purchase: known vulnerabilities that really reach this project, licences, abandoned or hijacked packages. Saves a report with one action per row. Not to upgrade a package (/upgrade-dep)."
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task]
---

# /dependency-vuln-check

The full dependency review. It reads and reports; it upgrades nothing. Default: production and dev, direct and transitive, high and above; rows below that are one line with their ids.

| Look at | Finding when |
|---|---|
| **Known vulnerabilities** | the `deps-audit` skill: scanners, the advisory's own record, reach, EPSS, CISA KEV, offline mode |
| **Licence** | copyleft (GPL, AGPL) or source-available (BUSL) in a project that cannot take it, or a licence that **changed** since last time. Anything but MIT, BSD, Apache, ISC needs an ADR |
| **Maintainer** | no commit for 18 months; one maintainer behind something critical |
| **Version drift** | only when the old line gets no patches, or blocks the fix of an open row |
| **Tampering** | a new owner, a release days old, a name one letter from a known one, an install script that was not there, a package from a URL |

Read the allow-lists too (`.snyk`, `.npmrc`, overrides): an entry with no reason is a row.

Each row: manifest `path:line`, `package@version`, advisory id, class **copied from the record**, fixed version, how it is reached, and one verb:

- `block-merge`: critical or high, in production, reachable.
- `fix-now`: a safe upgrade exists.
- `fix-scheduled`: needs a major version; ticket and date.
- `accept-with-justification`: no patch; exposure written down, date to look again.
- `dismiss-false-positive`: not reached, or test only; one reason.

**Halt:** open the advisory again for each critical and high row. Package, range and id match, or the row goes. No "probably affected", no row without an id.

Save `ai/audits/dep-vuln-<date>.md`: scope, the rows by kind, supply-chain settings, accepted rows with their date.

## Output format

```
## /dependency-vuln-check complete
Scope: all · prod and dev
CVEs: 1 critical / 2 high / 4 medium · Licences: 1 · Abandoned: 2 · Drift: 1 · NOT-RUN: <what>
- block-merge  follow-redirects@1.15.5 (package.json:31)  CVE-2024-28849  credential header kept across a redirect  → 1.15.6  <http client>, <file:line>
Report: ai/audits/dep-vuln-<date>.md
```

## What to do next

One numbered list ([`review-action-plan.md`](../../../snippets/review-action-plan.md)): **MUST FIX** (`block-merge`) → **SHOULD FIX** (`fix-now`, `fix-scheduled`) → **OPTIONAL** (accepted), each with `path:line`, the id, the exact version or override, and the test of the code that uses it. Clean: "No findings above threshold — clear to proceed."
