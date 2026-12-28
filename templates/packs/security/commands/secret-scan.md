---
description: "Finds leaked keys, tokens and passwords in the code and its whole git history, says which are real, how to rotate each and how to clean up. For a suspected leak or before a repo goes public. Not a full review (/security-audit)."
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task]
---

# /secret-scan

Find leaked secrets and close them: **rotate first, clean second**. Removing a secret from the code does not take it back.

Scope: working tree · staged · last 90 days · **whole history** (always on the first audit, and before a repo goes public). Run the `secret-scan-method` skill: it owns the scanners, the shapes, and what is real. An allow-list entry with no reason is an open finding.

For each hit: `path:line`, kind, first commit and date, whether it is in the current code, whether it reached an image, a bundle or a release. **Never print the value.** One verb each:

- `rotate-now`: real, in the code or recent history.
- `rotate-and-scrub`: real, deeper in history.
- `whitelist-with-reason`: a test value or public key, with its reason in the allow-list.
- `flag-ambiguous`: random-looking, kind unknown. A person decides. Never critical.

A critical row carries its rotation: revoke or roll at the provider, then read the provider's log for the window. A database password changes in the database, then the secret store, then the apps restart. A token signing key signs everyone out. An encryption key means encrypting the data again, in steps. A key pair: remove the public half everywhere.

**Clean the history** only after rotation and with the team's agreement, because it rewrites everyone's: `git log --all --full-history --source -- <path>` shows the reach; `git filter-repo` on the file or string; every branch and tag force-pushed; everyone clones again; images, bundles and releases that carried it are pulled. **This command prepares these steps and does not run them.** Rotation and the push belong to the owner.

Closed when the old value is refused at the provider, the apps run on the new one, the logs show no stranger in the window, and a new scan is clean.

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

End with a numbered list: rotations still open first, then clean-up, then prevention (ignore rules for `.env*`, `*.pem`, `*.key`; a gitleaks hook before commit and in CI).
