---
name: deps-audit
description: "Use when asked if packages have known vulnerabilities that matter here: reads each advisory, checks whether the code reaches it, ranks by real attack risk, and checks lockfile and install settings."
kind: skill
pack: security
allowed-tools: [Read, Grep, Glob, Bash]
---

# deps-audit

A scanner says "an advisory matches a version in the lockfile". This skill says whether **this** project is exposed and what to do.

## Procedure

1. Run **osv-scanner and the package manager's own audit**: commands in [`references/commands.md`](references/commands.md). Each sees what the other cannot. Not installed or no network: `NOT-RUN` with the install line, then § Offline mode. Never install or download.
2. **Open the advisory record** for every id and copy the package, the class and the fixed version from it. Never from memory: a wrong class sends the reader to the wrong code.
3. Ask whether it is reachable: which file imports it, does outside input get there, is the vulnerable option on? Only `govulncheck` answers this by itself.
4. Rank by severity **with** EPSS (chance of attack in 30 days) and CISA KEV (attacked already). A medium in KEV comes before a theoretical critical.
5. Compare with the last audit in `ai/audits/*-security*.md`: `new since <date>` or `carried`, with its age.
6. Check that the fix stays inside the declared range. A fix in a major version needs a test plan. A parent that has not released: use an override (npm `overrides`; pnpm `overrides` in `pnpm-workspace.yaml` from pnpm 10, or `pnpm.overrides` in `package.json`; Yarn `resolutions`).

| Case | Verdict |
|---|---|
| Critical or high, runtime, reachable | fix today |
| Medium, runtime | this sprint |
| Build-time only | backlog, **unless** it runs in CI with secrets: an install script or build tool is real risk |
| Vulnerable function never called, or its option is off | risk accepted: name the import or setting that would change it |

## Reading the output

- **"Fix available" may be a major version.** Check before promising one line.
- **An advisory with no fixed version may not match.** When a package ships outside the registry, every version matches: read `last_known_affected_version_range` in the OSV record.
- **A CI gate that never fails** is often a threshold (`--audit-level`, `--prod`), not a clean tree. Report what it cannot see.
- `--omit=dev` narrows the scan, not the risk.
- Merge duplicates by CVE id, or by GHSA id when there is no CVE. No CVE means no EPSS or KEV: say so.

## Offline mode

No network: do not call `npm audit`, `pnpm audit`, `pnpm why`, EPSS or KEV. `osv-scanner scan source --offline` works only with a database already on disk; else the row is **NOT-RUN (offline: no local advisory DB)**, never clean. Still report, by reading the lockfile (`python3 -I <base directory>/scripts/read-pnpm-lock.py pnpm-lock.yaml '<name regex>'` for pnpm): the versions of the framework, parsers, sanitizers and every earlier finding; each override against what it was meant to force; every package from a URL or tarball; and the settings below.

## Supply-chain settings

CWE-829/1104. How fast a hijacked release reaches the lockfile. Read the key **the installed manager version** honours: npm `min-release-age` (11.10 and later, `.npmrc`), pnpm `minimumReleaseAge`, `trustPolicy: no-downgrade`, `blockExoticSubdeps` (`pnpm-workspace.yaml`), Yarn `npmMinimalAgeGate`, uv `exclude-newer`, Dependabot `cooldown`, Renovate `minimumReleaseAge`. Also: no committed lockfile, install without the frozen flag in CI, install scripts allowed for all. Low, Hardening, with file, line and the value to set.

## Halt conditions

- A row needs the advisory id, the fixed version, the consumer (`path:line` or "transitive via X") and one sentence on exposure.
- No "critical, fix today" without the reachable path.
- No `audit fix --force` across a major without a test plan.
- No id you did not re-read.

## Output

```
Dependency audit — 1 finding
CRITICAL: follow-redirects@1.15.5  CVE-2024-28849  proxy-authorization header kept across a cross-domain redirect
  Fixed: 1.15.6   Used: transitive via <http client>, runtime, reachable
  Surface: outbound calls through a proxy to a host the user influences.
  Action: override to 1.15.6; run the outbound tests.
```

`/dependency-vuln-check` is the full session (licences, maintainers, saved report). `@security-auditor` needs an advisory id from here for every supply-chain row.
