---
track: finops
purpose: "Cost as something reviewed: every bill bounded, heard and owned, and a known cost per unit."
essentials:
  agents: [cost-reviewer]
  commands: [cost-review, cost-model]
  skills: [unit-cost-probe]
  rules: [finops-principles]
  ai-patterns: [unit-economics]
---

# FinOps: the minimal set

Copied by `/setup-project --minimal`; standard mode copies the whole pack.

- **Commands:** `/cost-review` holds every class on its own page and works with no other skill installed; `/cost-model` states the expected cost that the rest is measured against. The fix command and the ownership audit come with standard mode.
- **Agent:** `cost-reviewer`, who tries to knock each row down. The other two need a design or a billing export.
- **Skill:** `unit-cost-probe`: the bill reader and the script the six detectors share.
- **Rule:** one page. **Pattern:** the cost tree and its three labels.
