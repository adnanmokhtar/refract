---
track: documentation
purpose: Author and maintain code/architecture documentation, ADRs, and knowledge files.
essentials:
  agents: [doc-writer]
  commands: [add-adr, add-runbook]
  skills: []
  rules: [doc-principles]
  ai-patterns: [adr-template]
---

# Documentation: essentials manifest

`/setup-project --minimal` copies only the files listed above. Standard mode copies the whole pack.

`doc-refresh` and its skills need docs to check, so they stay out; `doc-principles` names them "when installed", and `/add-runbook` then checks its commands by hand. `api-documenter` is a specialty.
