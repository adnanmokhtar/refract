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

The files above are what `/setup-project --minimal` copies. Standard mode copies the whole pack.

- **agents:** `security-auditor` reviews broadly (OWASP Top 10:2025). The five specialists (`auth-reviewer`, `api-security-reviewer`, `tenant-isolation-reviewer`, `llm-security-reviewer`, `data-privacy-reviewer`) come when their signal is found.
- **commands:** `security-audit` is the entry point: its page holds the question for every class, so it works with no detector installed. `security-fix`, `security-live-scan`, `secret-scan`, `dependency-vuln-check` and `threat-model` come with the full pack.
- **skills:** `secret-scan-method` finds the most common accident. The other detectors each own one class, with a search script and stack notes, and open for proof or when asked for by name. `secret-scan-method` and `threat-model-method` do the work inside `/secret-scan` and `/threat-model`.
- **rules:** `security-principles` is the only rule.
- **ai-patterns:** `auth-flow` is what most apps need. `zero-trust` and `tenant-isolation` come with multi-tenant, payment or compliance signals.

Image scans, SBOM and signing belong to the devops pack.
