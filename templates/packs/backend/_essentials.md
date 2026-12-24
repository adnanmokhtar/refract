---
track: backend
purpose: Server-side API/service development — design, implement, debug, and test endpoints.
essentials:
  agents: [api-architect, api-reviewer, bug-investigator]
  commands: [add-feature, add-endpoint, fix-bug, backend-audit, backend-fix]
  skills: [endpoint-test-method, parallelize-independent-ops, api-consistency-audit, validation-boundary-scan, edge-error-scan, http-contract-scan]
  rules: [backend-principles, concurrency-discipline]
  ai-patterns: [api-contract, error-handling, request-validation, parallel-io, rate-limiting]
---

# Backend — essentials manifest

Files listed above are the minimal subset copied when `/setup-project --minimal` is used. Standard mode copies the whole pack.

- **agents**: design, review, root cause.
- **commands**: the two ways to create, the bug fix, and `backend-audit` with `backend-fix`: the audit's report is the fix command's input, so they ship as a pair.
- **skills**: the three detectors whose faults every API can have (`http-contract-scan` reads `validation-boundary-scan`'s `scripts/dto-types.py`, so they travel together), the endpoint test, the naming audit and the parallel rewrite. In a minimal install `/backend-audit` marks the other three detectors `not run (detector absent)` and its verdict stays unverified.
- **rules**: both are short and always useful; `concurrency-discipline` does nothing on a language with no concurrent I/O.
- **ai-patterns**: the five every endpoint needs. The rest are copied by signal or in standard mode. Migration safety belongs to the database pack; without it the floor is `rules/migration-backend.md`.
