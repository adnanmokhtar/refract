---
name: slo-audit
description: "Judges from live data whether SLOs are met and how much error budget is left, or writes a service's first SLO; the only writer of ai/runtime/slos.md (--no-write only reads). Not burn-rate sums (slo-rule-scan)."
kind: skill
pack: observability
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash]
---

# Skill: slo-audit

Is the SLO met, how much budget is left, is the target too lax or too tight, did it catch the last incidents. **A number you did not measure is never written:** the row says `NO-DATA(<source>)`.

This skill is the **only writer of `ai/runtime/slos.md`**; others propose rows. Write mode (default) changes only the rows it must and writes `ai/audits/slo-audit-<date>.md`. `--no-write` (`/obs-audit`) writes nothing; new rows come back as `PROPOSED REGISTRY`.

1. **List the SLOs** (`sli`, `target`, `window`, `owner`, `origin`). No file is the start, not an error. A first target has two honest sources: a promise already made (name the document), or 90 days measured, rounded down (keep the query). Neither: `target: PROPOSED(<what would settle it>)`; a burn rule implies one: `PROPOSED(implied by <file:line>; owner to confirm)`. A round number that looks like an SLO is a made-up promise.
2. **Check the definition first**, from today's `slo-rule-scan` rows. Wrong error definition, or a threshold that is no bucket edge: the achieved figure means nothing, `RULE(…)`. A period longer than the history: `NO-DATA(history shorter than window)`. A wrong burn factor: measure anyway and note it.
3. **Measure 30 and 90 days** at an address the user gave, or from a vendor's API or export: achieved share, budget left, burn steady or growing. Print the query and what came back.
4. **A changed target changes its burn rules.** Put the new sums in the row: `python3 <skills folder>/slo-rule-scan/scripts/burn-check.py <burn-rule files> --slo='<alert regex>=<new target>/<period>' --format=text`. Advise "change the target **and** regenerate the rules", with the owner's yes; the rules change through `/obs-fix`, never here.
5. **Compare with incidents** in the window: did an SLO see each, how early, at what budget?

| Verdict | When |
|---|---|
| `GREEN` | above target for 90 days, over half the budget left |
| `YELLOW` | about at target, burn spikes now and then |
| `RED` | below target, or the budget is gone: the budget policy applies |
| `TOO LAX` | far above target for 90 days with no incident |
| `TOO TIGHT` | far below it despite real work |
| `STALE` | the source answers, but no sample for 7 days: the service stopped emitting |
| `NO-DATA(<source>)` | you could not look: a gap in this run, not a fault in the code |
| `RULE(slo-rule-scan §N <code>)` | the definition is wrong, fix it first |

## Output

```
SLO audit: api, <date>, mode: write | --no-write · slo-rule-scan rows: today · source: <address given | none>
| SLO | Target | Window | Achieved 30d | Budget left | Definition | Evidence (query, and what came back) | Verdict |
| jobs.done | 99% | 30d | - | - | ok | no address given | NO-DATA(backend unreachable) |
Audit status: INCOMPLETE, unmeasured: jobs.done (give the Prometheus address or a 90d export)
Recommended changes: | # | Change | Reason | Burn check | Owner's yes |
PROPOSED REGISTRY (--no-write): | slo | sli | target | window | owner | origin |
```

Any `NO-DATA` or `RULE` row makes the run `INCOMPLETE`; under `/obs-audit` (its *SLO attainment* row) `NO-DATA` does not change the verdict by itself. An empty evidence cell or a row left out is a made-up result. A `RED` or `TOO TIGHT` that would stop feature work needs a second reader ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)); alone, mark it `self-verified`.
