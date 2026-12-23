---
description: "Use when asked to check, audit or review dependencies or packages before a release: known vulnerabilities that really reach this project, licences, abandoned or hijacked packages. Saves a report with a fix per row. Not to upgrade one package (/upgrade-dep)."
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task]
---

# /dependency-vuln-check

The full dependency review: vulnerabilities, licences, maintainers, versions too old to patch, signs of tampering. It reads and reports; it upgrades nothing.

USE: weekly, before a release, after an advisory, before buying a codebase. NOT: in place of the CI check.

## Phase 1 — Understand

Production or all? Direct or with transitive (default: all)? Threshold (default: high and above).

## Phase 2 — Organize

| Look at | How | Finding when |
|---|---|---|
| **Known vulnerabilities** | the `deps-audit` skill: it runs the scanners, reads the advisory, checks reach, EPSS and CISA KEV | the installed version is in the advisory's range |
| **Licence** | each package's licence file against the project's own; a licence that **changed** since last time | copyleft (GPL, AGPL) or source-available (BUSL) in a project that cannot take it. Anything but MIT, BSD, Apache, ISC needs an ADR |
| **Maintainer** | last commit, open issues, number of maintainers | no commit for 18 months; one maintainer behind something critical |
| **Version drift** | major versions behind | only when the old line gets no patches, or blocks the fix of an open row |
| **Tampering** | new owner, release days old, a name one letter from a known one, an install script that was not there, a package from a URL | any of these |

## Phase 3 — Retrieve

The manifest and lockfile, the project's licence, the allow-lists (`.snyk`, `.npmrc`, overrides) with their reasons, the last report. No network: follow `deps-audit` § Offline mode and mark what did not run.

## Phase 4 — Generate

Each row: manifest `path:line`, `package@version`, advisory id, class **copied from the record**, fixed version, how it is reached, and one verb:

- `block-merge`: critical or high, in production, reachable.
- `fix-now`: a safe upgrade exists.
- `fix-scheduled`: needs a major version; ticket and date.
- `accept-with-justification`: no patch; exposure written down, date to look again.
- `dismiss-false-positive`: not reached, or test only; one reason.

**Halt:** open the advisory again for each critical and high row. Package, range and id match, or the row goes. No "probably affected". No row without an id. Rows below the threshold are one line with their ids.

```
## Dependency vuln audit — <date>
### Scope
Direct 42 · transitive 910
### CVE findings
| Verb | Package | Advisory | Class (from the record) | Fix | Reached by |
|---|---|---|---|---|---|
| block-merge | follow-redirects@1.15.5 (package.json:31) | CVE-2024-28849 | credential header kept across a redirect to another host | 1.15.6 | <http client>, <file:line> |
### License findings
### Maintainer health
### Version drift
### Supply-chain markers
### Accepted, with date
```

## Phase 6 — Validate

After the fixes: lockfile committed, audit run again, tests of the code that uses the package pass. An upgrade can change behaviour: test it.

## Output format

```
## /dependency-vuln-check complete
Scope: all · prod and dev
CVEs: 1 critical / 2 high / 4 medium · Licences: 1 · Abandoned: 2 · Drift: 1 · NOT-RUN: <what>
Report: ai/audits/dep-vuln-<date>.md
```

## What to do next

End with one numbered list ([`review-action-plan.md`](../../../snippets/review-action-plan.md)): **MUST FIX** (`block-merge`) → **SHOULD FIX** (`fix-now`, `fix-scheduled`) → **OPTIONAL** (accepted), each with `path:line`, the id, the exact version or override, and the test to run. Clean: "No findings above threshold — clear to proceed."
