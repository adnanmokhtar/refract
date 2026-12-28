---
track: security
purpose: Security review, secret hygiene, auth/authorization correctness.
essentials:
  agents: [security-auditor]
  commands: [security-audit]
  skills: [secret-scan-method]
  rules: [security-principles]
  ai-patterns: [auth-flow]
---

# Security — essentials manifest

`/setup-project --minimal` copies the files above; standard mode copies the whole pack.

- `security-audit` works alone: its page holds the question for every class. The detector skills add a search script and stack notes per class.
- `secret-scan-method` is the one detector here: a leaked key is the commonest accident.
- The five specialist agents come when their signal is found; `zero-trust` and `tenant-isolation` with multi-tenant, payment or compliance signals.

Image scans, SBOM and signing belong to the devops pack.
