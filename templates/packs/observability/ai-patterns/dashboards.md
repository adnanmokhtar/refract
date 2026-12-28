---
name: dashboards
description: 'Pattern: Dashboards-as-Code (tiered taxonomy, RED/USE rows, alert↔panel linkage)'
kind: ai-pattern
pack: observability
---

# Pattern: Dashboards-as-Code

> **Hard rule:** boards live in the repo as code, in three levels that link downwards. Every alert links to the panel that explains it, and every panel answers a question someone asks. A board that exists only in the UI is not done.

```
[All services]      health per service · SLO status · budget left
      ↓ tile links to
[One service]       1 REQUESTS  rate, errors %, p50/p95/p99 per route
                    2 BUSINESS  orders per minute, payment success
                    3 RESOURCES pool used and waiting, queue depth, cache hits, each dependency
                    4 DEPLOY    version per replica, replicas, restarts
      ↓ panel links to
[One instance or dependency]  per replica, per dependency; logs and traces at the same time range
```

Six to nine panels a board; every arrow is a real link in the file.

- The budget panels come from the same spec as the burn alerts (`slo.md`), so the two cannot drift.
- An alert's annotation holds the board, the panel and the time range.
- A panel's title is its question: "Is checkout failing?". No question, no panel.
- A panel's query must match a metric that is really emitted: a renamed metric leaves an empty graph that looks calm.
- Not opened for 90 days: delete it.
- In an incident, link the board at its time range; a screenshot cannot be asked anything.
