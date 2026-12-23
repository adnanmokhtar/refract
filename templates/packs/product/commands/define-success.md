---
description: "Use when asked how a change will be judged, before it ships: one success metric with its baseline, one number that would show harm, a rollback threshold, an owner and a date. --readout applies that rule on the review date. Not for a domain's dashboard (/suggest-metrics) or whether to build it (/frame-problem)."
kind: command
pack: product
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task]
---

# /define-success [<change or feature>] | --readout <slug>

Two numbers, a threshold, a date and an owner, written while there is still time to measure them. A metric chosen after the launch is chosen to fit the result.

## 1. Ask and read

Settle: the change and the behaviour it should move; **who** it is for (new users only, one segment); **how long** until the number can be read at today's traffic; **the named person** who decides.

Read the brief (`ai/product/briefs/<slug>.md`; refine its metric pair, never invent a second), `ai/patterns/problem-framing.md`, `ai/patterns/opportunity-sizing.md`, `.claude/rules/product-principles.md`, and the metrics that already have a definition: reuse one rather than define it twice.

**Stop and ask** (or park, as `askPolicy` says; [`ask-policy.md`](../../../snippets/ask-policy.md) § 6 is always asked) when: no baseline exists and none can be computed; nothing the system sends can measure it; another team owns the number it moves; the "metric" is a launch date.

## 2. Write five things

1. **One success metric.** Three means none. An outcome, not activity: clicks and views rise when a button gets bigger. Where it stands in for something else, say so.
2. **One counter-metric**, with the threshold at which the change is rolled back, fixed now. It must be able to move on its own: check it against a past period.
3. **Guardrails**, fewer than five, each with its range (errors, speed, support volume).
4. **What is missing to measure them**: per metric, works today, needs an event, or needs a calculation; its owner, its date, and whether it blocks the launch.
5. **The rule**, one sentence with a number and a date: keep if, roll back if, otherwise what.

**Run the baseline query in this session**; never copy an old figure. State its window, its normal swing, and the smallest change today's volume can show. A target inside the normal swing cannot be seen: say so. The change may still be worth making.

## 3. Save

`ai/product/success/<slug>.md`: the five parts, then this block, which `launch-readiness` reads field by field:

```
## Readiness fields
stage: <experiment | beta | ga>                  # sets the launch gate's target level
paths: <globs where the feature lives>           # e.g. apps/web/src/checkout/**, apps/api/src/checkout/**
metric: <name, window>                           # e.g. checkout completion rate, 7-day
metric_event: <event name as the code sends it>  # e.g. CheckoutCompleted
counter_metric: <name, window>
counter_event: <event name>
baseline: <value> (<YYYY-MM-DD>..<YYYY-MM-DD>)   # re-run in this session
threshold: <the rollback threshold, with its number>
owner: <the named person who decides>
review_date: <YYYY-MM-DD, after today>
decision_rule: <keep if … by <date>; roll back if …>
rollback_record: <environment> <ISO time> <result>    # filled when the rollback is exercised, before enable
emissions: <notifications, webhooks, exports the change sends — or none>
query: <the saved query or SQL that returns the metric>   # optional: the runtime lane
```

A field nobody supplied keeps its placeholder: the gate then fails on it by name. Never write a value nobody measured or decided.

Hand on: `metric_event` and `counter_event` to `tracking-plan-scan` (an event never fired fails PRR-AN-2); a missing event to `/add-telemetry` (observability) or `/suggest-metrics` (business).

**Schedule `launch-readiness --feature=<slug>`** in the same file, before real users get the change by deploy, flag or a larger rollout. It checks that the events arrive, which this command cannot know yet.

## 4. `--readout <slug>`

1. Read the file. Before the review date: say how many days are left and stop, unless an early look is asked for; label it, it decides nothing.
2. Measure both metrics since the change was enabled, over the baseline's window, with the saved `query`. Cannot be queried: `not measured — <why>`, never an estimate.
3. Compare the metric with baseline and target, the counter-metric with its threshold, the sample with what the file called enough.
4. Apply the rule as written:
   - `roll back`: the counter-metric crossed its threshold, whatever the metric did.
   - `wait`: the sample is too small, or the date has not come. Say when it will be enough.
   - `keep`: the target is met and the counter-metric stayed inside.
   - A result the rule did not foresee is reported as that, for the owner. Never re-word the rule.
5. Add `## Readout <YYYY-MM-DD>` at the end of the file: numbers, queries, verdict. The owner decides.

## 5. Output

```
## /define-success — <change> — <date>
Population: <who>   Window: <how long>   Decision owner: <named person>
Role      | Metric                 | Baseline (window)   | Target / threshold | Queryable today  | Gap owner | Blocks launch
success   | activation rate, 7-day | 34% ± 2.1 (8 weeks) | 40% by <date>      | yes              | —         | —
counter   | 30-day retention       | 61% ± 1.4           | rollback below 58% | yes              | —         | —
guardrail | support tickets / 1k   | 4.2 ± 0.8           | must stay < 6      | needs derivation | <name>    | yes
Detectability: smallest visible change <x>, expected <y> → <detectable | NOT DETECTABLE in this window>
Decision rule: <the sentence>
Gaps blocking launch: <n, each with owner and date>
launch-readiness scheduled: <date or trigger>
Status: COMPLETE | INCOMPLETE — unmet: <list>
```

COMPLETE: both metrics have a definition, both can be queried or have a gap with an owner and a date before launch, both baselines ran in this session, the rule has a threshold and a date, a person is named. Otherwise INCOMPLETE, naming each; `@requirements-reviewer` blocks a spec on it.
