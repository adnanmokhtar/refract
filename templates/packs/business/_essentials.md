---
track: business
purpose: Translate business ideas into actionable specs, audit the business rules the code must obey (money, tax, ledger, reports, lifecycles, cycles), and close what the audit finds.
essentials:
  agents: [business-analyst, business-auditor, workflow-integrity, domain-model-auditor]
  commands: [analyze-task, expand-task, audit-business, business-fix, suggest-metrics, suggest-features]
  skills: [check-business-coverage]
  rules: [business-completeness]
  ai-patterns: [missing-counterparts]
---

# Business — essentials manifest

What `/setup-project --minimal` copies from this pack; standard mode copies all of it. The five other detectors (`pricing-rule-scan`, `tax-invoice-scan`, `ledger-scan`, `report-scan`, `lifecycle-scan`) are signal-gated and stay out of `--minimal`: a project with no money, tax, ledger, report or status surface does not receive them, and `/audit-business` still asks their questions from its own page.

Beside other packs: this one owns the money rule, the tax policy, the ledger limits, what a figure means and the status graph; other detectors read them. Float arithmetic is code-quality's, columns database's, the wire backend's, races and access security's, a screen's own states ui-ux's.
