---
name: architectural-diagnosis
description: "Says whether the architecture holds: broken layer and module boundaries, import cycles, bottleneck, god and anemic modules, decisions in the wrong layer, hotspots. Measured by the declared rules and the repo's own numbers. Not for one function's shape (refactoring-sweep)."
kind: skill
pack: code-quality
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash]
---

# Skill: architectural-diagnosis

The module picture before any fix; it applies nothing. **A number is never a finding:** fan-in, size and complexity say where to read, cut at this repo's own percentiles (`THR-ARCH-RELATIVE`) unless the project sets a value.

`bash <this skill's base directory>/scripts/architectural-diagnosis.sh <root>`. Group **N** feeds **§N**; group 0 lists the declared rules and what enforces them. `RULES='domain:infrastructure;…'` gives it the declared layer rules; `RO=1` keeps a read-only checkout untouched. It uses `scripts/graph.py`, `scripts/hotspots.py` and `scripts/dc.cjs`, and writes `$TMPDIR/arch-diag/_dep-graph.json`. A `blocked`, `NOT-RUN` or `FAILED` line is never "0 cycles". On a diff, then `scripts/diff-edges.sh <base>`: what the merge-base already had is Pre-existing.

The graph comes from the tool: by eye you miss aliases, re-exports and type-only imports. About 60 files or fewer, or no shell: read every import against the declared rules and follow each chain back to its start. The tool cannot see links made by container token, reflection, event bus or file-based routes: read the files that wire things together. Tools per stack and their traps: `references/graph-tools.md`, to run or doubt one.

**A finding needs all four:** it breaks something **declared** (a config, `ai/modules.md`, `ai/architecture.md`, an ADR, a README rule) or passes the repo's own cut-off; no tool at error in CI owns it (a rule file no CI runs owns nothing, and that is worth its own line); it has done or will do harm you can show; on a diff, it is worse than the base. Declared in prose with no tool: the finding stands, and its fix proposes the rule file. No harm shown: Hardening. Never above HIGH; one step up on a hotspot or a money, access or tenant path.

## Classes (the number is the §)

1. **layer-violation:** an import against the declared direction, or past another module's public entry. HIGH when the core imports a framework, database or screen against a declared rule; else MEDIUM. Safe: the file that wires the app, a test, a type-only import, a model used directly where the project chose Active Record.
2. **cyclic-dependency.** Is every edge a value at run time? Does a top-level statement use the other side while loading? MEDIUM; HIGH when start-up fails or it is in the core. Type-only, lazy or inside one module: Hardening. Fix: move the shared piece down, or import the leaf and not the barrel.
3. **bottleneck-module:** many need it **and** its changes ripple (5 or more modules change with it in 12 months), or a stable module leans on an unstable one. LOW; MEDIUM with that history. A shared kernel is meant to be popular.
4. **god-module:** above the repo's 99th percentile **and** several responsibilities you can name **and** it keeps being changed. MEDIUM; HIGH on a hotspot. Safe: wiring files, registries, generated clients.
5. **anemic-module:** only when a rich domain is declared and the entity's rules are enforced elsewhere. LOW; MEDIUM.
6. **wrong-level-responsibility:** a controller, view or handler that queries or decides a business rule the layer map puts elsewhere. MEDIUM. Name the place that does it right.
7. **cross-cutting-duplication:** the same login check, catch-and-log or retry by hand in 5 or more folders, where one filter, middleware or decorator should do it. MEDIUM when one copy is wrong or skips the shared one; else Hardening.
8. **missing-abstraction:** three or more places (`THR-DRY`) make one thing that must change together. LOW; MEDIUM when one already drifted.
9. **hotspot:** changed often, complex, and fixed often. Read `git log -L<start>,<end>:<file>` on its worst function: do the fixes hit the same branch, and is it tested? It raises the others one step; alone it is MEDIUM, only with two or more fixes there or an untested branch. The fix is `refactoring-sweep`, pinned first.

Settled cases: [`precedents/code-quality.md`](../../../../snippets/precedents/code-quality.md) § 51 to § 70, § 86, § 87, § 91.

## Prove it

The conformance tool or the rule replayed for §1, starting the app for a cycle (`smoke-verify`), the numbers against the percentiles, the fix history ([`proof-oracles.md`](../../../../snippets/proof-oracles.md) § Code quality, *Metric ratchet*, *Boot*). No shell: the import line and the rule's line settle §1, the chain of imports §2.

Many hits: grouped by module pair, cycle or folder; the declared tool's list, then money, access, tenant and write paths; the rest is `Live, unreviewed (k groups / n hits)`.

## Output

```
src/orders/domain/order.ts:3  HIGH  §1 layer-violation  the domain imports the ORM; docs/architecture.md:12 forbids it
  fix-layering: a port in the domain, implemented outside · no CI step runs the rule file
Class coverage: §1 checked (1) · §2 blocked (no graph tool; 1 candidate read) · … all nine, every run
```

Every finding names the line, the rule or number it breaks, the harm, the proof, what else it dissolves, and one closure verb of this closed set: `move-responsibility`, `fix-layering`, `decouple-cycle`, `split-god-module`, `merge-anemic-module`, `centralize-cross-cutting`, `introduce-abstraction`. A HIGH row needs a second pass that did not find it ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)); alone, mark it `self-verified`.

**Under `/optimize`** it must also write `ai/optimize/_architecture-decisions.md` in the exact shape a script checks, or Phase 0 stops: `references/phase-0-artifact.md`. A cycle over four or more modules, or a split that changes a public API, is the user's decision. Five modules or fewer: "skip, small project".
