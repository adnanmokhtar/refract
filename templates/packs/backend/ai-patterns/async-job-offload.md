---
name: async-job-offload
description: 'Pattern: Async Job Offload (202 Accepted + status URL, job-status state machine, result TTL)'
kind: ai-pattern
pack: backend
---

# Pattern: Async job offload

> **Hard rule:** work that does not fit this service's own time budget, or leans on an unreliable upstream, is queued: `202`, a job id and a `Location` to its status. The status has an end state, and the same key never makes a second job.

**Not for** quick work, work the user must have before the next step, or plain telemetry.

**The budget is yours, never copied.** Time: the route's p99 goal, less the rest of the handler, less room for the tail. Capacity: request slots ÷ mean work time must stay above peak calls per instance. On one event loop, CPU work blocks everyone. No numbers: write `budget: NOT DERIVED` and queue only for an unbounded input, an outside dependency, or work that must survive a deploy.

```
POST /reports        Idempotency-Key: 9f1c…
→ 202  Location: /jobs/4271   { "jobId": "4271", "status": "queued" }
GET /jobs/4271
→ 200  Retry-After: 5         { "status": "running" }
→ 200                         { "status": "succeeded", "result": { "downloadUrl": "…" } }
→ 200                         { "status": "failed", "error": { "code": "…", "message": "…" } }
```

- `queued → running → succeeded | failed | cancelled`. An end state never changes. A job that dies sets `failed`; nothing stays `running` for ever.
- The same key returns the first answer as it was, status included.
- The payload is an id, not the record. If the record is gone when the job runs, the job ends quietly, once.
- Results expire; after that the status is `410`. Large results are a signed link, not the body.
- On shutdown finish or hand back running jobs; a job run again must do no harm. Retries and dead letters: distributed-systems pack.

## Detectors

1 slow or unreliable work inside a request (give the measure and the budget) · 2 a submit with no key · 3 a `202` with no status address · 4 a result that never expires. Proof: `job-lifecycle-scan`.
