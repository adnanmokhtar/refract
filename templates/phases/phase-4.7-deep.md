---
phase: 4
sub-phase: "4.7-DEEP"
name: refresh-ai-knowledge
applies-to-modes: [REFINE]
inputs: [.claude/_refine-extract.md (deep findings), existing ai/ knowledge base]
outputs: [updated ai/conventions.md / ai/patterns/ / ai/business-flows.md (managed sections only)]
exit-criteria: every strong finding is in its ai/ file; text people wrote is unchanged
imported-by: templates/phases/phase-4-apply.md
---

# 4.7-DEEP: deepen `ai/` (REFINE)

Skip it when every section of `_refine-extract.md` is WEAK. Skip a row below when its section is WEAK.

| Into | From `_refine-extract.md` |
|---|---|
| `ai/architecture.md` | Architecture: layers, boundaries, 3 to 5 traced requests |
| `ai/business-domain.md` | Domain entities: relations, invariants, events |
| `ai/conventions.md` | Conventions (emergent); contested ones below |
| `ai/business-flows.md` | Flows: steps with `file:line`, side effects, error paths, idempotency, transaction. A flow that is not listed is a new entry |
| `ai/patterns/parallel-io.md` | Hot paths that await one by one |
| `ai/failures/_index.md` | Failure history: one `### <YYYY-MM-DD> — <theme>` each, in the index's own `## Format per entry`. A theme with `fact_page:` is skipped: its line is on that page |
| `ai/runbooks/<flow>.md` | Flows, only with `--include-runbooks` |

- A failure is an entry in the index, never its own file: nothing reads one. A theme already there stays. No index: create it from the baseline first.
- Never touch `ai/status.md`, `ai/decisions/`, `ai/dynamic/`.

**How**: `apply-pack-adaptation` in REFINE mode, one file each. It writes only between `<!-- refine-enriched:start -->` and `<!-- refine-enriched:end -->`. No markers yet: it adds them at the end of the right section (`MARKERS-INJECTED`), never by replacing text. Bytes outside change: it restores the file (`ROLLBACK-MARKER-DRIFT`). Same input as last time: `LEAVE-DEEP-IDEMPOTENT`. The log is `.claude/_phase-4-6-decisions.md`, same section as 4.6-DEEP.

## Unsettled conventions

A convention the code is split on (`contested_conventions`, or a `[CONTESTED: …]` row in `_extracted-codebase.md`) goes here and **nowhere else** in the file. Written as a rule, it makes agents "fix" the other half of the code.

```markdown
## Unsettled conventions
> Not rules. Follow the file you are editing. Do not move code from one to the other on the side. Settling one is an ADR.

| Category | Option A (count, sample) | Option B (count, sample) | Observation |
|---|---|---|---|
| <category> | `<A>`: <n>, `<path:line>` | `<B>`: <m>, `<path:line>` | <evidence only, no advice> |
```
