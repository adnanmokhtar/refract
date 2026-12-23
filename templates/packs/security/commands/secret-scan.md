---
description: "Use when a key, token or password may have leaked, before a repo goes public, or when asked to scan code and git history for secrets. Says which are real, how to rotate each, and how to clean history. Not a full security review (/security-audit)."
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task]
---

# /secret-scan

Finds leaked secrets and closes them: rotate first, clean second. Removing a secret from the code does not take it back.

## Phase 1 — Understand

Scope: working tree · staged · last 90 days · **whole history** (always on the first audit, and before a repo goes public).

## Phase 2 — Organize

Run the `secret-scan-method` skill. It owns the scanners, the shapes, and what is real and what is a test value. Read the allow-lists too: an entry with no reason is an open finding.

## Phase 3 — Retrieve

For each hit: `path:line`, kind, first commit and date, whether it is in the current code, whether it reached an image, a bundle or a release. **Never print the value.**

## Phase 4 — Generate

Each row gets one verb:

- `rotate-now`: real, in the code or recent history.
- `rotate-and-scrub`: real, deeper in history.
- `whitelist-with-reason`: a test value or public key, with its reason in the allow-list.
- `flag-ambiguous`: random-looking, kind unknown. A person decides. Never critical.

**Halt:** a critical row needs path, line, kind and its rotation line below.

### Rotation

| Leak | Do |
|---|---|
| AWS key | delete in IAM, read CloudTrail for the window |
| Stripe, other payment key | roll in the dashboard, read the API log |
| GitHub, npm token | revoke, read the audit log, check recent releases |
| Database password | change in the database, then the secret store, restart the apps |
| Token signing key | change; everyone signs in again |
| OAuth client secret | change at the provider, deploy |
| Encryption key | new key, encrypt the data again in steps |
| SSH or TLS private key | replace the pair, remove the public half everywhere |
| AI provider key | revoke, read usage for the window, set a spend limit |

### Clean the history

Only after rotation, and only with the team's agreement: it rewrites everyone's history.

1. `git log --all --full-history --source -- <path>`: where it reaches.
2. `git filter-repo` on the file or the string.
3. The owner force-pushes every branch and tag; everyone clones again.
4. Pull the images, bundles and releases that carried it.

This command prepares these steps and does not run them. Rotation and the push belong to the owner.

## Phase 6 — Validate

The old value is refused at the provider. The apps run on the new one, under the right variable name. The logs show no stranger in the window. A new scan is clean.

## Output format

```
## /secret-scan complete
Scope: whole history · gitleaks 8.30.1
CRITICAL — rotate immediately:
- src/config/aws.config.ts:12  AWS key, AKIA…[redacted], since a3f4d21 (2025-09-14), still in the code
  rotate-and-scrub: IAM delete → CloudTrail → filter-repo
Ambiguous (1) · Whitelisted (3) · NOT-RUN: none
Report: ai/audits/secret-scan-<date>.md
```

End with a numbered list: rotations still open first, then clean-up, then prevention: ignore rules for `.env*`, `*.pem`, `*.key`; a gitleaks hook before commit and in CI; a secret manager. Log each rotation where the project keeps incidents.
