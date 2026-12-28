---
artifact: capability-2-health-telemetry
purpose: "The health score formula and the limits on telemetry. Local only, no personal data."
imported-by: templates/capabilities.md (index), commands/setup-project.md (orchestrator)
---

# 2. Health score and telemetry

## 2.1 The score

Phase 5.4b computes it, from 0 to 100, and writes it in `ai/_session-digest.md` under `## Setup health` with the date and the weakest part.

```
health_score = (
  0.25 × baseline_completeness +    # files of templates/repo-baseline/ai/ present in the project's ai/
  0.20 × pack_coverage +            # per-track minimums met (Phase 4.0)
  0.15 × adapter_completeness +     # per-adapter contracts
  0.15 × cross_ref_integrity +      # broken references, ghost files
  0.10 × convention_match +         # the code against ai/conventions.md
  0.10 × version_currency +         # stamps against each _version.json
  0.05 × usage_signal               # telemetry present
)
```

Each part is 0 to 100. 90 and over: excellent. 70: good. 50: drift. Under 50: refresh. A part that could not be measured is `n/a`: leave it out,
divide by the weights that remain, and name it. It never counts as 100.

`/setup-project --health` runs `/setup-project-health`, a table of checks; it does not print this score.

## 2.2 Telemetry

Format and size limit: `templates/observability.md`. It is written on this machine only: NEVER a network call, NEVER personal data,
always in `.gitignore`. Nothing reads it back yet, so no claim about which agents or skills are used may rest on it.
