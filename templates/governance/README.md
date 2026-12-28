# templates/governance/

| File | Holds | Read by |
|---|---|---|
| `hard-rules.md` | Always / Never for a setup run, by ID | `commands/setup-project.md`, once; phases cite the ID |
| `precedence.md` | which rule wins when two disagree, and the settled conflicts | the always-on `engineering-baseline.md` rule (its core), `scripts/lint-rule-conflicts.sh` |
| `thresholds.json` | every number and enum a rule enforces (`THR-…`) | rules cite ids; `scripts/lint-rule-literals.sh` |
| `ownership.json` | one owner per defect class: detector → owner → fixer → fallback → pack | agent Boundary sections; the Phase 6 merge |
| `engineering-baseline/` | the floor every change must meet, by row | `templates/snippets/standards-gate.md` |

`precedence.md`, `thresholds.json` and `ownership.json` are mirrored byte for byte in `templates/repo-baseline/.claude/templates/governance/`, the
copy a project receives; `lint-rule-conflicts.sh` fails a stale mirror.
