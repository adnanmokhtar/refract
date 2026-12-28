---
track: backend
purpose: Server-side API/service development — design, implement, debug, and test endpoints.
essentials:
  agents: [api-architect, api-reviewer, bug-investigator]
  commands: [add-feature, add-endpoint, fix-bug, backend-audit, backend-fix]
  skills: [endpoint-test-method, api-consistency-audit, validation-boundary-scan, edge-error-scan, http-contract-scan]
  rules: [backend-principles, concurrency-discipline]
  ai-patterns: [api-contract, error-handling, request-validation, parallel-io, rate-limiting]
---

# Backend — essentials manifest

`/setup-project --minimal` copies the files above; standard mode copies the whole pack.

- `backend-audit` and `backend-fix` ship as a pair: one's report is the other's input.
- `http-contract-scan` reads `validation-boundary-scan`'s `scripts/dto-types.py`, so they travel together. The three detectors left out are `not run (detector absent)` in a minimal install, and the audit's verdict stays unverified.
- `parallel-io` also says how to convert a loop. The other patterns come by signal.
- Migration safety belongs to the database pack; without it the floor is `rules/migration-backend.md`.
