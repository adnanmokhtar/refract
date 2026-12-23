# Algorithms pack — topic specs (AUTHOR mode)

Schema: see `~/.claude/templates/packs/backend/_topics.md`.

This pack is stack-agnostic — algorithms + complexity are language-independent, so every topic triggers `always`. Extraction supplies the *project's* concrete details (its language's standard containers and their costs, its test framework for property/adversarial tests, its hot paths); the reasoning discipline is fixed. Every fallback is the live source.

```yaml
- name: algorithm-designer
  kind: agent
  triggers: { always: true }
  extracts_from: _extracted-codebase.md § Stack (language → standard containers + their documented complexities) + § Conventions (scale / hot-path signals)
  sections: [contract, always, design, judge, review, output]
  fallback: agents/algorithm-designer.md
  cite_evidence: strict

- name: design-algorithm
  kind: command
  triggers: { always: true }
  extracts_from: _extracted-codebase.md § Stack (language + standard libs) + § Conventions (test framework, property library or own fuzzer — the oracle harness)
  sections: [flags, design_a_problem, close_an_audit, closure_table, never, say_at_the_end]
  fallback: commands/design-algorithm.md
  cite_evidence: strict

- name: analyze-complexity
  kind: command
  triggers: { always: true }
  extracts_from: _extracted-codebase.md § Modules (production roots, entry points, collection-scale data) + § Stack (analyzer pins, property harness)
  sections: [read, ask, refute, report]
  fallback: commands/analyze-complexity.md
  cite_evidence: strict

- name: complexity-derivation
  kind: skill
  triggers: { always: true }
  extracts_from: _extracted-codebase.md § Stack (the language's container/op complexity guarantees)
  sections: [steps, output]
  fallback: skills/complexity-derivation/SKILL.md
  cite_evidence: strict

- name: complexity-scan
  kind: skill
  triggers: { always: true }   # every repo loops over data; a repo with no data-sized loop reports each class with its counts
  extracts_from: _extracted-codebase.md § Stack (languages, analyzer pins) + § Modules (request, job and consumer roots)
  fallback: skills/complexity-scan/SKILL.md   # source-as-fallback; ships scripts/ and references/

- name: algorithm-contract-scan
  kind: skill
  triggers: { always: true }   # sorts, indexes and draws exist everywhere; GE classes print N/A from group 0b when no geo code exists
  extracts_from: _extracted-codebase.md § Stack (languages, geo and property-test libraries) + § Data layer (unique constraints)
  fallback: skills/algorithm-contract-scan/SKILL.md   # source-as-fallback

- name: numeric-stability-scan
  kind: skill
  triggers:
    grep_evidence: "^\\s*(?:import|from)\\s+(?:numpy|scipy|pandas|polars|statsmodels|sklearn|torch|jax|numba|mpmath|statistics)\\b|[\"'](?:mathjs|simple-statistics|ml-matrix|@tensorflow/tfjs[\\w-]*)[\"']|gonum\\.org/v1/gonum|\\bBF\\.RESERVE\\b|\\bBloomFilter\\b|\\bHyperLogLog\\b|\\bPFADD\\b|\\bCountMinSketch\\b|-ffast-math|fastmath\\s*=\\s*True"
    OR_codebase_section: "the project computes statistics, scores, simulations or linear algebra, or uses a probabilistic structure (signal-gated: group G prints the gate)"
  extracts_from: _extracted-codebase.md § Stack (numeric libraries, build flags) + § Modules (analytics, scoring, ML)
  fallback: skills/numeric-stability-scan/SKILL.md   # source-as-fallback

- name: sublinear-structures
  kind: pattern
  triggers: { grep_evidence: "\\bBF\\.(?:RESERVE|ADD|EXISTS)\\b|\\bBloomFilter\\b|\\bbloom-filters\\b|\\bpybloom|\\bpyprobables\\b|\\bHyperLogLog\\b|\\bPF(?:ADD|COUNT)\\b|\\bpf(?:add|count)\\(|\\bCountMinSketch\\b|\\bCMS\\.\\w+|\\bTDigest\\b|\\bCuckooFilter\\b" }   # library- and command-anchored; the old word list (`count.?min`, `sketch`, `streaming`) matched UI and counters
  extracts_from: _extracted-codebase.md § Stack (streaming / large-scale / cardinality signals) + the library's probabilistic-structure options
  sections: [when_to_use, structures, sizing, detectors, routed, closure_verbs]
  mirror_existing: true
  fallback: ai-patterns/sublinear-structures.md

- name: numerical-methods
  kind: pattern
  triggers: { grep_evidence: "^\\s*(?:import|from)\\s+(?:numpy|scipy|pandas|polars|statsmodels|sklearn|torch|jax|numba|mpmath|statistics)\\b|[\"'](?:mathjs|simple-statistics|ml-matrix|@tensorflow/tfjs[\\w-]*)[\"']|gonum\\.org/v1/gonum|org\\.apache\\.commons\\.math3?|MathNet\\.Numerics|\\buse\\s+(?:ndarray|nalgebra|statrs)\\b|\\bnp\\.linalg\\b|\\b(?:pvariance|pstdev|logsumexp|log_softmax|lstsq)\\s*\\(" }   # numeric libraries and anchored calls (numeric-stability-scan group G); the old word gate matched 30 % of a CRUD repo
  extracts_from: _extracted-codebase.md § Stack (numeric / scientific libs + float precision) + § Modules (hot numeric paths)
  sections: [gate, regimes, detectors, routed, closure_verbs]
  mirror_existing: true
  fallback: ai-patterns/numerical-methods.md   # source-as-fallback

- name: algorithm-principles
  kind: rule
  triggers: { always: true }
  extracts_from: _extracted-codebase.md § Stack (standard containers + their complexities) + § Conventions
  sections: [must, must_not, enforcement]
  fallback: rules/algorithm-principles.md
  mirror_existing: true
```
