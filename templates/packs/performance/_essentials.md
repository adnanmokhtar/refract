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

- `/perf-audit` works alone: its page holds every question. A row that needs the proof of a missing detector is `not run (not installed: /setup-project --refresh adds it)`.
- For a project with a screen, standard mode adds `bundle-perf`, `web-vitals-field`, `inp-responsiveness` and `lazy-loading`.
