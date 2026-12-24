---
track: delivery
purpose: Deliver a feature from one page, sized by what it reaches; the tiered run with a locked contract and an independent verdict opens on a person's word.
essentials:
  agents: [product-analyst, requirements-reviewer, architect, architecture-reviewer, test-engineer, plan-critic, implementer, performance-reviewer, operability-reviewer]
  commands: [add-feature]
  skills: [feature-requirements, lane-backend, lane-frontend, lane-mobile]
  rules: []
  ai-patterns: []
---

# Delivery: essentials

`/setup-project --minimal` copies what is listed above, which is the whole pack: `/add-feature` sends to each agent, and a missing writer leaves its step `UNREVIEWED(<role>)`. A lane skill installs only for a stack track the project selected (phase 4.2).

**Not here:** bugs (`/fix-bug`), refactors (`/refactor`), audits, deploys (`/deploy-stage`, a person's act), single files (`/add-endpoint`, `/add-page`, `/add-component`, `/add-screen`).

**Needs:** from the repo baseline, the verifier, `gate-check.py`, `risk-tier.py`, `trace-matrix.py`, `ears-lint.py`, the lock and its hooks. From the always-on packs, `@code-reviewer`, `@doc-writer` and the security lenses. The stack packs' `/add-feature.<stack>` only names a lane; their architects and reviewers are optional readers.
