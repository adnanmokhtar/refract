---
name: slo-rule-scan
description: "Checks SLO definitions and burn-rate alerts from the files: wrong burn sums, no burn alert, impossible targets, 4xx counted as errors, a latency target that is not a bucket edge. Not whether an SLO is met (slo-audit)."
kind: skill
pack: observability
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: slo-rule-scan

Find the SLOs whose alerts page at the wrong burn or never, and those that measure the wrong thing. Read-only.

`bash <this skill's folder>/scripts/slo-rule-scan.sh [root]` from the repository root lists specs, burn rules, error definitions, `le` values beside bucket lists and retention, and checks every sum with [`burn-check.py`](scripts/burn-check.py). What no file says, you add: `RETENTION=15d SLO='<alert regex>=99.9/30d'`. `NOT-RUN` was not looked at. Without Bash: read each spec, burn rule and the histogram it reads whole, and do the sums.

**Gate.** No SLO spec, no burn rule and no vendor SLO: `N/A (no SLO)` for all classes, in one line. An objective or period found in no file → `[report-flagged]`. A generated file is judged at its spec; a difference between the two is a finding.

## Classes (the number is the §)

1. **An SLO nobody is paged about** (medium; high on a payment or sign-in path). Safe: declared report-only, or a hand-written burn rule for the same SLI.
2. **Burn arithmetic** (medium; high when it pages at twice or half the meant burn, or against another objective). `factor = budget_fraction × period / long_window`; short window = long ÷ 12, joined with `and`; the threshold's budget is `1 − objective`. 30 days: 14.4 on 1h and 5m, 6 on 6h and 30m, 1 on 3d and 6h. **Never by its look:** Pyrra's 14, 7, 2, 1 and 13.44 on 28 days are right. Also: one window alone, no slow ticket tier, two windows on different error definitions.
3. **A target that cannot work** (medium): 100%; five nines with a page a person must answer; factor × budget of 1 or more, which never fires; standard tiers on a few requests an hour.
4. **The wrong errors** (medium): 4xx as failure, only `500` so 502 to 504 are free; probes and admin routes in the total; edge errors the application never sees. A 429 the service sends to protect itself is safe when written down.
5. **A latency target that is not a bucket edge** (high: the SLI is empty or wrong). Open the registration of the histogram the SLI reads. On Prometheus 3 `le="1"` matches nothing, it is `"1.0"`. Seconds against milliseconds is the same fault.
6. **Budget with no use, or no history** (low; medium for history): no policy for a spent budget; a period longer than the server keeps data.

Not here: attainment and the registry → `slo-audit`. `for`, runbooks, routing → `alert-rule-lint`. The bucket list itself → `metric-hygiene-scan` §3. No probe on a journey → `synthetic-monitoring`.

## Prove it

The sum with its numbers and the source of each, then `V207` in [`proof-oracles.md`](../../../../snippets/proof-oracles.md); §5 the bucket list and the `le` side by side, or `V199`. Drift: regenerate to a scratch folder and diff. A fix goes in the spec and is regenerated. A changed objective needs its owner's yes; never lower a target to quiet an alert.

## Output

One line per finding, one per class, all six:

```
slo/search.yml:18 [report-with-fix] high §2 SLO-03: the page compares with 14.4 × 0.01, the objective is 99.9 so the budget is 0.001;
  it pages at ten times the meant burn. Fix: 14.4 × 0.001 in the spec, regenerate. Proof: V207, fails today.
Class coverage: 4 SLOs (2 specs, 2 rules) · §1 checked (4, 1 finding) · §2 checked (14 alerts, 2) · §6 checked (retention 15d, 1)
```

`[report-flagged]` names the unproven link. A high row needs a second reader ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)); alone, do that pass last and mark it `self-verified`.
