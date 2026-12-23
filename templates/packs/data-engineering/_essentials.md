---
track: data-engineering
purpose: "Data people can trust: stated grain, safe loads, tests that can fail, faithful copies, safe backfills."
essentials:
  agents: [warehouse-modeler, data-quality-auditor]
  commands: [audit-data-model, audit-data-quality]
  skills: [grain-probe]
  rules: [data-engineering-principles]
  ai-patterns: [dimensional-model, data-quality-tests]
---

# Data engineering: the minimal set

Copied by `/setup-project --minimal`; standard mode copies the whole pack.

- **Agents:** `warehouse-modeler` judges the shape and the load, `data-quality-auditor` whether anyone would notice a wrong table. The other two install when there is a model folder or a pipeline.
- **Commands:** the two audits. `/audit-data-quality` holds every class on its own page and works with no skill installed. The builders and the fix come with standard mode.
- **Skill:** `grain-probe`, the count behind every claim of "unique". Its script needs `incremental-load-scan` beside it; without that it says `NOT-RUN` and the page is read by hand.
- **Rule:** one page. **Patterns:** what one row is, and the four floors of tests.
