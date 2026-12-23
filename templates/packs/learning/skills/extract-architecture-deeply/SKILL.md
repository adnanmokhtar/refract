---
name: extract-architecture-deeply
description: Use in /setup-project --refine Phase 2.8, once per project, to map the real architecture (import graph, layers, boundaries, traced request lifecycles, shared concerns such as auth, logging and errors), each with file:line, into `.claude/_refine-extract.md`.
kind: skill
pack: learning
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash]
---

# Skill: extract-architecture-deeply

Round one guesses the shape from folder names. This reads the imports and follows real requests.

## Mechanical halt

- Every step, layer, boundary and concern cites `<file:line>`. No "roughly layered", "the usual layers", "appears MVC-ish".
- Edges come from import lines, never from folder names. Middleware counts only where it is registered.
- Something that is not there: `not detected`, with the searches you ran. Never fill in what the framework does by default.

## Inputs

`entry_surfaces` (optional; else find them: `main.ts`, `manage.py`, `cmd/*/main.go`, `Procfile`); `output_section` (default `## Architecture`).

## Procedure

### Step 1: Import graph
List the top-level packages the way this language groups code. For each, which other packages **of this project** it imports, one edge per import line. Note how many import it and how many it imports.

### Step 2: Layers
- Imported by others and importing none: the bottom. Importing others and imported by none: the entry.
- A cycle is a finding. List each.
- Draw what is there: layered, hexagonal, modular monolith, CQRS, actor, mixed. Do not draw layers over something else.

### Step 3: Boundaries
Two busy packages with no direct import between them, or two domains from Phase 2.7 that do not import each other. Then find what joins them: a facade, an event or queue, a translator. Write `<A> ⇄ <B> via <mediator>`.

### Step 4: Follow at least 3 requests from start to end
HTTP: one GET, one POST, one DELETE. Others: one GraphQL query and mutation, one queue consumer, one long job, one CLI command. Prefer those with tests, monitoring or many commits.

Route registration → middleware in order → handler → each project function it calls. Stop at outside libraries, the database (`[DB-WRITE <Entity>]`, `[DB-READ <Entity>]`), other services (`[EXTERNAL <vendor>]`) and queues (`[QUEUE-PUBLISH <topic>]`). Note the transaction and each error path. HTTP and queue handlers often differ: keep them apart.

### Step 5: Shared concerns
Authentication, authorization, logging, tracing, rate limiting, error handling, caching (and what clears it), feature flags. For each: how, and where it is applied.

### Step 6: Append to `.claude/_refine-extract.md`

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
