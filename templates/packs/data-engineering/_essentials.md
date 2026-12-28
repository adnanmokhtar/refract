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

- `/audit-data-quality` holds every class on its own page and works with no skill installed.
- `grain-probe`'s script needs `incremental-load-scan` beside it; without that it says `NOT-RUN` and the files are read by hand.
