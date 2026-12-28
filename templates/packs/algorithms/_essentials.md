---
track: algorithms
purpose: "Algorithm design + algorithmic defect audit: choose the right algorithm/data structure for the input scale and prove it; find super-linear work, unbounded recursion, broken input contracts, biased draws, geodesy and float-stability defects with caps resolved and counted proof; close them failing-first."
essentials:
  agents: [algorithm-designer]
  commands: [analyze-complexity, design-algorithm]
  skills: [complexity-derivation, complexity-scan]
  rules: [algorithm-principles]
  ai-patterns: []
---

# Algorithms: essentials manifest

What `/setup-project --minimal` copies; standard mode copies the whole pack.

- `complexity-scan` is here because every project loops over data; it also carries `algo-sites.py` and the fix table for all classes.
- `algorithm-contract-scan` and `numeric-stability-scan` are standard only. Without them, `/analyze-complexity` still asks their classes by reading.
- The two patterns wait for a numeric or a sketch library.
