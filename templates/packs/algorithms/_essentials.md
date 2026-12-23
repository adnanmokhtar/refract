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

`/setup-project --minimal` copies only the files listed above; standard mode copies the whole pack.

- `algorithm-designer`, both commands, `complexity-derivation` and the rule are the working core.
- `complexity-scan` is essential because every project loops over data. It carries `algo-sites.py` and the fix table for all classes.
- `algorithm-contract-scan` and `numeric-stability-scan` are standard only: what they look for depends on the product. Without them, on a large tree, `/analyze-complexity` still asks their classes by reading.
- The two patterns wait for a signal: a numeric or a sketch library.
