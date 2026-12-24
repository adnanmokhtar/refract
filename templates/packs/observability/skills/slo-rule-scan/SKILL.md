---
name: slo-rule-scan
description: "Use when asked to check SLOs or burn-rate alerts: wrong burn arithmetic, no burn alert, targets that cannot be met, 4xx counted as errors, a latency target that is not a bucket edge."
kind: skill
pack: observability
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: slo-rule-scan

Find the SLOs whose alerts page at the wrong burn or never, and those that measure the wrong thing. Read-only.

## Run it

`bash <this skill's folder>/scripts/slo-rule-scan.sh [root]` from the repository root. It lists specs (Sloth, Pyrra, OpenSLO), vendor SLOs, burn rules, error
definitions, `le` values beside the bucket lists, and retention, and checks the arithmetic of every burn alert with
[`burn-check.py`](scripts/burn-check.py). What no file says, you add: `RETENTION=15d SLO='<alert regex>=99.9/30d'`. `NOT-RUN` means that class was
not looked at. Without Bash: read each spec, each burn rule and the histogram it reads whole, and do the sums by hand.

**Gate.** No SLO spec, no burn rule and no vendor SLO: report `N/A (no SLO)` for all classes, and one line that says so.

## A hit is a finding when all four hold

1. The rule or spec is the one production loads. A generated file is judged at its spec, and a difference between the two is a finding.
2. The objective and the period come from a file: the spec, the metadata, the registry `ai/runtime/slos.md`. Unknown: `[report-flagged]`.
3. The sum below really fails. Never judge a factor by its look: Pyrra's 14, 7, 2, 1 and 13.44 on 28 days are right.
4. No comment, ADR or policy records the choice.

## The classes

**§1 An SLO nobody is paged about** (medium; high on a payment or sign-in path). A spec with its alerts disabled or with no alert policy, a vendor SLO with no
alert on it. Safe: a declared report-only SLO, or a hand-written burn rule for the same SLI.

**§2 Burn arithmetic** (medium; high when it pages at twice or half the meant burn, or against another objective). For each alert:
`factor = budget_fraction × period / long_window`; the short window is the long one divided by 12, joined with `and`; the budget in the
threshold is `1 − objective`. On 30 days: 14.4 on 1h and 5m, 6 on 6h and 30m, 1 on 3d and 6h. One window alone is a finding: it stays red
after recovery, or fires on a blip. No slow ticket tier: a leak at 1× burns the whole budget with no alert. Two windows on different error
definitions do not confirm each other.

**§3 A target that cannot work** (medium). 100% (no budget at all); five nines with a burn page a person must answer; a factor times budget
of 1 or more, which never fires; standard tiers on a few requests an hour, where one error pages (use a longer window or synthetic traffic).

**§4 The wrong errors** (medium). 4xx counted as failure, `code!="200"`, only `500` counted so 502 to 504 are free; probes and admin routes in the total;
errors at the edge that the application never sees. Safe: a 429 the service sends to protect itself, when written down.

**§5 A latency target that is not a bucket edge** (high, the SLI is empty or wrong). Find the histogram the SLI reads, open its own registration, and look for the exact
threshold in its bucket list. On Prometheus 3 `le="1"` matches nothing, it is `"1.0"`. Seconds against milliseconds is the same fault.

**§6 Budget with no use, or no history** (low; medium for history). No policy says what happens when the budget is gone. The SLO period is longer than the
server keeps data and no long-term store exists. Safe: a dev values file.

## Not graded here

Is the SLO met, and is the target too lax: `slo-audit`, the only writer of the registry. `for`, runbooks and routing: `alert-rule-lint`. The bucket list
itself: `metric-hygiene-scan` §3. No probe on a journey: `synthetic-monitoring`.

## Prove it

Print the sum with its numbers and the source of each. Then a promtool test on a copy: burn at the meant rate must fire, just under it must not, a
short blip must not (search `V207` in [`proof-oracles.md`](../../../../snippets/proof-oracles.md)). §5: the bucket list and the `le`
side by side, or a scrape (`V199`). Drift: regenerate to a scratch folder and diff.

A fix goes in the spec and is regenerated; a generated file is never edited by hand. A changed objective needs its owner's yes. Never lower a target to make an alert quiet.

## Output

One line per finding, then one line per class, all six:

```
slo/search.yml:18 [report-with-fix] high §2 SLO-03: the page compares with 14.4 × 0.01, the objective is 99.9 so the budget is 0.001;
  it pages at ten times the meant burn. Fix: 14.4 × 0.001 in the spec, regenerate. Proof: V207, fails today.
Class coverage: 4 SLOs (2 specs, 2 rules) · §1 checked (4, 1 finding) · §2 checked (14 alerts, 2) · §6 checked (retention 15d, 1)
```

`[report-flagged]`: one link is unproven, and the line names it. A high finding is confirmed only by a reader who did not find it
([`refute-before-report.md`](../../../../snippets/refute-before-report.md)); alone, take a second pass and mark it `self-verified`.
