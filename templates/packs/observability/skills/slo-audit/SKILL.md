---
name: slo-audit
description: "Use when asked whether SLOs are met, how much error budget is left, or to write a service's first SLO: judged from live data, writes ai/runtime/slos.md (--no-write only reads)."
kind: skill
pack: observability
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash]
---

# Skill: slo-audit

Answer what only data can: is the SLO met, how much budget is left, is the target too lax or too tight, did it catch the last incidents. **A number you did
not measure is never written:** the row says `NO-DATA(<source>)`.

## Who writes the registry

This skill is the **only writer of `ai/runtime/slos.md`**. Others read it, or propose rows (`/alert-design` calls this skill to write them).

- **Write mode** (default): creates or updates `ai/runtime/slos.md` and writes `ai/audits/slo-audit-<date>.md`. Read the current file first and change only the rows you must.
- **`--no-write`** (`/obs-audit`): writes nothing. New rows are returned as `PROPOSED REGISTRY`.

## Steps

1. **List the SLOs** from `ai/runtime/slos.md`: `sli`, `target`, `window`, `owner`, `origin`. No file or no rows is the start, not an error: write mode
   creates it. A first target has two honest sources: a promise already made (a contract, a published SLA: copy the figure and name the document), or 90 days of measured
   behaviour, rounded down (keep the query). Neither: `target: PROPOSED(<what would settle it>)`. A burn rule in the repository implies a target:
   `PROPOSED(implied by <file:line>; owner to confirm)`. A round number that looks like an SLO is a made-up promise.
2. **Check the definition first.** Take today's `slo-rule-scan` rows (run it if there are none). Wrong error definition or a threshold that is no
   bucket edge: the achieved figure means nothing, verdict `RULE(slo-rule-scan §N <code>)`. A period longer than the history:
   `NO-DATA(history shorter than window)`. A wrong burn factor: measure anyway and note it.
3. **Measure 30 and 90 days**: from the recordings the rule row names, at an address the user gave, or from a vendor's API or export. Print the query and
   what came back. Compute the achieved share, the budget left, and whether the burn is steady or growing.
4. **Give one verdict per SLO.**
5. **A changed target changes its burn rules.** Rerun the sums with the new figure and put the result in the row:
   `python3 <skills folder>/slo-rule-scan/scripts/burn-check.py <burn-rule files> --slo='<alert regex>=<new target>/<period>' --format=text`. The advice is
   "change the target **and** regenerate the rules", with the owner's yes. The rules change through `/obs-fix`, never here.
6. **Compare with incidents.** For each one in the window: did an SLO see it, how early, how much budget did it spend?

| Verdict | When |
|---|---|
| `GREEN` | above target for 90 days, over half the budget left |
| `YELLOW` | about at target, burn spikes now and then |
| `RED` | below target, or the budget is gone: the budget policy applies |
| `TOO LAX` | far above target for 90 days with no incident |
| `TOO TIGHT` | far below it despite real work |
| `STALE` | the source answers, but the series has no sample for 7 days: the service stopped emitting, a fault in the system |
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

Any `NO-DATA` or `RULE` row makes the run `INCOMPLETE`. Under `/obs-audit` this is the *SLO attainment* row, and `NO-DATA` there does not change the verdict by
itself. An empty evidence cell, a word where a number belongs, or a row left out is a made-up result. A `RED` or `TOO TIGHT` that would stop feature work is confirmed only by a
reader who did not find it ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)); alone, mark it `self-verified`.
