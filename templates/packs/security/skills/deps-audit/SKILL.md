---
name: deps-audit
description: "Tells whether known package vulnerabilities matter in this project: reads each advisory, checks that the code reaches it, ranks by real attack risk, checks lockfile and install settings. Licences and a saved report: /dependency-vuln-check."
kind: skill
pack: security
allowed-tools: [Read, Grep, Glob, Bash]
---

# deps-audit

A scanner says "an advisory matches a version in the lockfile". This skill says whether **this** project is exposed and what to do.

1. Run **osv-scanner and the package manager's own audit** ([`references/commands.md`](references/commands.md)): each sees what the other cannot. Not installed or no network: `NOT-RUN` with the install line, then § Offline mode. Never install or download.
2. **Open the advisory record** for every id and copy the package, the class and the fixed version from it. Never from memory.
3. Reach: which file imports it, does outside input get there, is the vulnerable option on? Only `govulncheck` answers this by itself.
4. Rank by severity **with** EPSS and CISA KEV: a medium in KEV comes before a theoretical critical. No CVE means no EPSS or KEV: say so.
5. Compare with the last audit in `ai/audits/*-security*.md`: `new since <date>` or `carried`, with its age.

Critical or high, runtime, reachable: fix today. Build-time only: backlog, **unless** it runs in CI with secrets. Vulnerable function never called: risk accepted, naming the import or setting that would change it.

## Reading the output

- **"Fix available" may be a major version:** check before promising one line. A parent that has not released: an override (npm `overrides`; pnpm `overrides` in `pnpm-workspace.yaml` from pnpm 10, or `pnpm.overrides` in `package.json`; Yarn `resolutions`).
- **An advisory with no fixed version may not match.** When a package ships outside the registry, every version matches: read `last_known_affected_version_range` in the OSV record.
- **A CI gate that never fails** is often a threshold (`--audit-level`, `--prod`), not a clean tree.
- `--omit=dev` narrows the scan, not the risk. Merge duplicates by CVE id, or by GHSA id.

## Offline mode

Do not call `npm audit`, `pnpm audit`, `pnpm why`, EPSS or KEV. `osv-scanner scan source --offline` works only with a database already on disk; else the row is **NOT-RUN (offline: no local advisory DB)**, never clean. Still report, from the lockfile (`python3 -I <base directory>/scripts/read-pnpm-lock.py pnpm-lock.yaml '<name regex>'` for pnpm): the versions of the framework, parsers, sanitizers and every earlier finding; each override against what it was meant to force; every package from a URL or tarball; and the settings below.

## Supply-chain settings

How fast a hijacked release reaches the lockfile. Read the key **the installed manager version** honours: npm `min-release-age` (11.10 and later, `.npmrc`), pnpm `minimumReleaseAge`, `trustPolicy: no-downgrade`, `blockExoticSubdeps` (`pnpm-workspace.yaml`), Yarn `npmMinimalAgeGate`, uv `exclude-newer`, Dependabot `cooldown`, Renovate `minimumReleaseAge`. Also: no committed lockfile, no frozen flag in CI, install scripts allowed for all. Low, Hardening, with the value to set.

## Halt conditions

- A row needs the advisory id, re-read, the fixed version, the consumer (`path:line` or "transitive via X") and one sentence on exposure.
- No "critical, fix today" without the reachable path.
- No `audit fix --force` across a major without a test plan.

## Output

```
Dependency audit — 1 finding
CRITICAL: follow-redirects@1.15.5  CVE-2024-28849  proxy-authorization header kept across a cross-domain redirect
  Fixed: 1.15.6   Used: transitive via <http client>, runtime, reachable
  Surface: outbound calls through a proxy to a host the user influences.
  Action: override to 1.15.6; run the outbound tests.
```
