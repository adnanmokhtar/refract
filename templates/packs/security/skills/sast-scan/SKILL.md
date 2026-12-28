---
name: sast-scan
description: "Runs the static security analyzers a project already has (semgrep, bandit, gosec, brakeman, ESLint security rules) and sorts real hits from false ones. Says which tool ran, which did not, and what suppressions hide."
kind: skill
pack: security
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: sast-scan

Two outputs: a **tool ledger** and a **triage**. "The tool flagged it" is not a finding, and "the tool found nothing" does not clear a class.

1. `bash <this skill's base directory>/scripts/sast-scan.sh <root>`: languages (1), frameworks (2), what the project already runs (3), suppressions (4, 5), hidden characters in files an agent loads (6). No Bash: every analyzer row is `NOT-RUN (no shell)`.
2. Commands per language, and how each passes falsely: [`references/analyzers.md`](references/analyzers.md). Prefer the project's own configured tool; its `no-restricted-*` rules about tenants, raw SQL, HTML or secrets are security rules too.
3. **Install and download nothing.** Only the project's tool, a binary on PATH, or a local image with `--pull=never`. Output goes to a scratch folder; never write config into the repo.
4. One ledger row per language found: `RAN` (version, exit code, **files scanned**, hits), `SKIPPED`, or `NOT-INSTALLED` with its install command. Zero files scanned is NOT-RUN. A row that did not run is a `COVERAGE:` gap for `/security-audit`.

Lanes, as the ledger numbers them: 1 semgrep · 2 JavaScript, TypeScript · 3 Python · 4 Go · 5 Java, Kotlin · 6 Rails · 7 PHP (Psalm `--taint-analysis`; PHPStan does not fill it) · 8 .NET (off by default) · 9 secrets (`secret-scan-method`'s result) · 10 suppressions.

**Lane 10.** List each suppression on a security rule **with the triage of the hit it hides**. One with no reason is read in full. Another kind of rule → `suppression-scan`; without that pack list it as `quality-class`, unrated.

## Triage

- The tool's severity is only an input: name the source, the sink, and what stands between. A false positive carries its reason with a line; "looks fine" is not one.
- Tests and fixtures → `note (test code)`, except a live key or a helper production imports. `scripts/`, `tools/`, `.claude/` → `note (tooling)` once nothing deployed runs it.
- **One finding per sink:** two tools on one line are one row, listed under the detector that owns the class (`injection-scan`, `file-access-scan`, `xss-scan`, `data-exposure-scan`, `ssrf-scan`, `secret-scan-method`, `logic-race-scan`, `deps-audit`, `iac-scan`).
- **Filed here:** weak hash or cipher, TLS check off, weak random, unverified token signature; direction and hidden characters in code (CWE-1007), critical in a file an agent loads every session. A right-to-left mark inside Arabic or Hebrew text is fine.
- Thousands of ESLint hits: `python3 <base directory>/scripts/triage-eslint.py "$SCAN"` groups them. Object-key **reads** close as one class after a look at those that decide permissions; read every write and call.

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

Each class ends `checked`, `checked (manual)`, `N/A (<reason>)` or `blocked (<reason>)`. A critical or high row needs a second reader ([`finding-verification.md`](../../../../snippets/finding-verification.md)); alone, do that pass last and tag it `self-verified`.
