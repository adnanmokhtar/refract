---
name: async-job-offload
description: "Moving slow or unreliable work out of a request: when it earns a queue, the 202 and status contract, end states and expiry. Not for quick work the user must have at once."
kind: ai-pattern
pack: backend
---

# Pattern: Async job offload

> **Hard rule:** work that does not fit this service's own time budget, or leans on an unreliable upstream, is queued: `202`, a job id and a `Location` to its status. The status has an end state, and the same key never makes a second job.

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
- Results expire; after that the status is `410`. Large results are a signed link.
- On shutdown finish or hand back running jobs; a job run again does no harm. Retries and dead letters: distributed-systems pack. Proof: `job-lifecycle-scan`.
