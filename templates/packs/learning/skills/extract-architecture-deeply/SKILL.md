---
name: extract-architecture-deeply
description: "Maps the architecture the code really has: import graph, layers, boundaries, traced requests, shared concerns, with file:line, into .claude/_refine-extract.md. For /setup-project --refine Phase 2.8, once per project."
kind: skill
pack: learning
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash]
---

# Skill: extract-architecture-deeply

Round one guesses the shape from folder names. This reads the imports and follows real requests.

- Every step, layer, boundary and concern cites `<file:line>`. Edges come from import lines, never from folder names. Middleware counts only where it is registered.
- Something that is not there: `not detected`, with the searches you ran. Never fill in what the framework does by default.

**Inputs:** `entry_surfaces` (optional; else find them); `output_section` (default `## Architecture`).

- **Layers.** Imported by others and importing none is the bottom; the other way round is the entry. A cycle is a finding: list each. Draw what is there, not layers over something else.
- **Boundaries.** Two busy packages with no direct import between them, or two domains from Phase 2.7 that do not import each other: find what joins them (a facade, an event or queue, a translator).
- **At least 3 requests from start to end**: a GET, a POST, a DELETE, or what this project has instead (a queue consumer, a long job, a CLI command). HTTP and queue handlers often differ: keep them apart. Stop at outside libraries, the database (`[DB-WRITE <Entity>]`, `[DB-READ <Entity>]`), other services (`[EXTERNAL <vendor>]`) and queues (`[QUEUE-PUBLISH <topic>]`). Note the transaction and each error path.

Append to `.claude/_refine-extract.md`:

```yaml
extraction_date: <YYYY-MM-DD>
shape: <layered|hexagonal|modular-monolith|microservices|cqrs|actor|mixed>
strong_signals: ["import-graph", "lifecycles", "boundaries", "cross-cutting"]
import_graph_summary:
  top_level_packages: <N>
  total_edges: <N>
  cycle_violations: <N>
  notable: <what stands out, with paths>
layer_diagram: |
  <text diagram>
bounded_contexts:
  - { name: <…>, packages: [<…>], boundary_discipline: <enforced|partial|none>, mediator: <facade|event|anti-corruption-layer|none> }
representative_lifecycles:
  - name: POST <path>
    entry: <file:function:line>
    middleware: [<name at file:line>]
    steps: [<file:function:line>, "[DB-WRITE <Entity>]"]
    transaction_boundary: <file:line-line>
    side_effects: [<…>]
    error_paths: [<error → status via file:line>]
cross_cutting:
  authentication: { mechanism: <…>, location: <file:line> }
  authorization: { mechanism: <…>, location: <file:line> }
  logging: { library: <…>, shape: <…>, location: <file:line> }
  tracing: { library: <…>, exporter: <…>, location: <file:line> }
  rate_limiting: { mechanism: <…>, location: <file:line> }
  error_handling: { strategy: <…>, location: <file:line> }
  caching: { strategy: <…>, invalidation: <…>, location: <file:line> }
  feature_flags: { library: <…>, location: <file:line> }   # or "not detected (searched: …)"
```

## Quality gate

- **STRONG**: the import graph; 3 or more lifecycles with `<file:function:line>` on every step; 1 or more boundaries naming both sides and what joins them; 4 or more concerns with a place. `not detected` counts only with its searches named.
- **WEAK**: anything less. Write `[REFINE-WEAK: architecture]`; `ai/architecture.md` stays as it is.

Before returning, open 5 cited lines at random and check they say what you wrote. Report the result.
