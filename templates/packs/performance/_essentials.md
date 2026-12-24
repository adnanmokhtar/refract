---
track: performance
purpose: Identify and fix performance bottlenecks at the request and query level.
essentials:
  agents: [performance-optimizer]
  commands: [perf-audit]
  skills: [request-path-scan, profile-endpoint]
  rules: [performance-principles]
  ai-patterns: []
---

# Performance: essentials manifest

`/setup-project --minimal` copies only the files above; standard mode copies the whole pack.

- `perf-audit` finds, `request-path-scan` proves most of its server rows, `profile-endpoint` measures one route, `performance-optimizer` ranks, and `performance-principles` is the pack's only rule.
- In a minimal install the audit still asks every question on its own page. A row whose detector is missing is marked `not run (not installed: /setup-project --refresh adds it)` when it needs that detector's proof.
- Standard mode only: `perf-fix`, `profile-perf`, `bundle-perf`, `caching-architect`, `memory-growth-scan`, `caching-scan`, `memory-leak-hunt`, `load-test`; and, for a project with a screen, `web-vitals-field`, `inp-responsiveness`, `lazy-loading`.
