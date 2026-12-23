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

# Documentation — essentials manifest

`/setup-project --minimal` copies only the files listed above. Standard mode copies the whole pack.

- `doc-writer` writes any doc; `api-documenter` is a specialty.
- `add-adr` and `add-runbook` start both habits on day one, in the project's own folders.
- `doc-refresh` and the seven skills it uses need docs to check, so they stay out. `doc-principles` names them "when installed", and `/add-runbook` checks its commands by hand without them.
- `adr-template` is needed before the first ADR.
