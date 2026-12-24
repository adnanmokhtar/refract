---
name: sast-scan
description: Use when asked to run static security analyzers (semgrep, bandit, gosec, brakeman and others already installed) and sort real hits from false ones. Says which tool ran, which did not, and what suppressions hide.
kind: skill
pack: security
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: sast-scan

Runs the static analyzers that are installed and settles every hit. Two outputs: a **tool ledger** and a **triage**. "The tool flagged it" is not a finding, and "the tool found nothing" does not clear a class.

## Run

1. `bash <this skill's base directory>/scripts/sast-scan.sh <root>`: languages (1), frameworks (2), what the project already runs (3), suppressions (4, 5), hidden characters in files an agent loads (6). No Bash: every analyzer row is `NOT-RUN (no shell)`; do lane 10 and the "filed here" classes by reading.
2. Take the commands for the languages found from [`references/analyzers.md`](references/analyzers.md). Prefer the project's own configured tool.
3. **Install and download nothing.** Only the project's tool, a binary on PATH, or a local image with `--pull=never`. Output goes to a scratch folder; never write config into the repo.
4. One ledger row per language found: `RAN` (version, exit code, **files scanned**, hits), `SKIPPED` (`n/a` only when group 1 shows the language absent), or `NOT-INSTALLED` with its install command. Zero files scanned is NOT-RUN. A row that did not run is a `COVERAGE:` gap for `/security-audit`.

## Lanes

### 1. semgrep
Every language.
### 2. JavaScript, TypeScript
`eslint-plugin-security` and `eslint-plugin-no-unsanitized`. The project's own `no-restricted-*` rules about tenants, raw SQL, HTML or secrets are security rules too.
### 3. Python
bandit, or ruff `S`.
### 4. Go
gosec.
### 5. Java, Kotlin
SpotBugs with FindSecBugs, on compiled classes.
### 6. Rails
brakeman.
### 7. PHP
Psalm `--taint-analysis`. PHPStan does not fill this lane.
### 8. .NET
Roslyn security rules, off by default.
### 9. Secrets
`secret-scan-method`'s. Use its result; do not run gitleaks here.
### 10. Suppressions
What the tools were told not to say: `nosemgrep`, `# nosec`, `# noqa: S`, `#nosec G`, `//nolint:gosec`, `eslint-disable`, `@SuppressFBWarnings`, `@psalm-suppress`, `#pragma warning disable`, ignore files. List each one on a security rule **with the triage of the hit it hides**, for `/security-audit` Phase 6. One with no reason is read in full. A suppression of another kind of rule → `suppression-scan`; without that pack list it as `quality-class`, unrated.

## Triage

1. **Read the function.** Name the source and the sink; check that nothing between them binds, checks or encodes. The tool's severity is only an input.
2. **Finding:** `file:line`, source, fix, severity, OWASP 2025 id, CWE, owner from the table.
3. **False positive:** give the reason with its line: a constant, a check, dead code, encoding on this path. "Looks fine" is not a reason.
4. **Tests and fixtures** → `note (test code)`, except a live key or a helper production imports. **Tooling** (`scripts/`, `tools/`, `.claude/`) → `note (tooling)` once nothing deployed runs it.
5. **One finding per sink.** Two tools on one line are one row; when a detector traced it, this hit is listed under it.
6. **Thousands of hits:** `python3 <base directory>/scripts/triage-eslint.py "$SCAN"` groups ESLint's. Object-key **reads** close as one class after a look at those that decide permissions; read every write and call.

| Hit | Owner |
|---|---|
| SQL, commands, code, templates, XML, deserialization, prototype pollution, slow regex, CSV formulas | `injection-scan` |
| Paths, uploads, archives | `file-access-scan` |
| HTML sinks, CSRF | `xss-scan` |
| Debug mode, stack traces, secrets in logs, timing-unsafe compare (§13) | `data-exposure-scan` |
| Server requests, open redirects | `ssrf-scan` |
| Hard-coded credential | `secret-scan-method` |
| Race | `logic-race-scan` |
| Package manager settings | `deps-audit` § Supply-chain settings |
| Dockerfile, manifest, Terraform, workflow | `iac-scan` |
| **Filed here:** weak hash or cipher, TLS check off, weak random, unverified token signature (CWE-327, 328, 295, 338, 347) | `sast-scan` |
| **Filed here:** direction and hidden characters in code (CWE-1007), and in a file an agent loads (group 6): critical when loaded every session. A right-to-left mark inside Arabic or Hebrew text is fine | `sast-scan` |

## Output

```
sast-scan — <repo>@<sha>   scratch: /tmp/sast-scan.k3J9
Tool ledger: §1 semgrep 1.178.0 RAN exit 0 · 214 files · 14 hits → 2 findings
             §7 psalm NOT-INSTALLED — composer require --dev vimeo/psalm
             §10 5 pragmas + 1 ignore line → 1 hides a real sink
COVERAGE: 1 gap (psalm)
1. app/billing/views.py:71   high  [report-with-fix]  → injection-scan
   bandit B602 behind a bare # nosec — shell=True built from request.GET["dir"]. A05:2025 · CWE-78
   Fix: argument list, shell=False, allow-list; delete the pragma.
False positives (11): src/lib/sql.ts:12 — table name from the TABLES constant (:4)
```

Coverage is `checked`, `checked (manual)`, `N/A (<reason>)` or `blocked (<reason>)`. A critical or high row is confirmed only by a second reader using [`finding-verification.md`](../../../../snippets/finding-verification.md); standalone, do that pass yourself and tag it `self-verified`.
