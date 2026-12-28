---
name: progressive-delivery
description: "Checks canaries, rollouts, analysis templates and feature flags: a canary that can never fail, flags that turn the risky path on when the provider is down, a kill switch that needs a deploy, stale flags. Not watching a rollout (monitor-deploy)."
kind: skill
pack: devops
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: progressive-delivery

Find the safety net that is there and does nothing: a canary whose analysis cannot fail, a flag nobody can flip or that flips the wrong way. Read-only.

**About 40 files or fewer: read every rollout and analysis file, the flag registry and each place a flag is read, and put each class to them.** Larger: `bash <this skill's folder>/scripts/progressive-delivery.sh <root>`; the group number is the class (`0a`, `0b` rollouts and their render, `5g` whether a query names a metric that exists). `HARNESS BROKEN` voids every dead-key row. `render-only:` is a value an overlay changed.

A finding reaches a real environment, nothing else covers it (a second metric that can fail, an offline value file), and names both ends: template and rollout, or call and registry entry.

## Classes (the number is the §)

1. **Dead and orphan keys** (low; medium when the orphan guards a risky path). Search constants, the UPPER_CASE form and wrappers, and ask whether another repository shares the registry. Read but never declared: it always returns its default.
2. **Stale flags** (low): on everywhere past the date, or replaced by a constant. An operations switch is permanent by design.
3. **No owner or end date** (low). One finding per registry; ramp and permanent flags are fine.
4. **No kill switch on a risky path** (medium, high for money or data loss). Payments, refunds, deletes, bulk or outbound actions behind a variable read once at module load, or nothing. Does the flag guard the action, or only a log line? V233.
5. **A canary that cannot fail** (high). For each metric, name a value it can really take that fails the condition. V232.
   - `result[0] >= 0` on a rate, a percent against a fraction, seconds against milliseconds, no condition.
   - `failureLimit` at or above `count`; the metric listed under `dryRun`.
   - The query reads the whole service, not the canary's pods; names a series nothing emits; `or vector(0)` turns no data into a pass.
   - No analysis step; blue-green that promotes itself; Flagger `metrics: []`, `skipAnalysis: true`, `min: 0`.

   One metric that can fail makes the gate real. Judge the render: an overlay can raise a limit.
6. **Values that differ between environments** (medium): production on, staging off. Staging ahead is the ramp.
7. **A flag that chooses config** (medium): a host, a credential, a region, a queue. Does the second target exist everywhere the flag can turn on?
8. **The wrong default** (medium, high on a risky path). `getBooleanValue('new-checkout', true)` gives everybody the new path when the provider is down. Read the name first: `disable-old-pricing` true may be the safe side. V233.
9. **Built in, called runtime** (medium): `VITE_*`, `NEXT_PUBLIC_*` or a build argument that a runbook says can be flipped. V233.

## Prove it

V232, V233 in [`proof-oracles.md`](../../../../snippets/proof-oracles.md): on a throwaway cluster, never a real one, an image with 20 % errors must be aborted; a provider that throws must take the old path. The query check needs the observability pack's `rule-inventory.py --check=selectors --inventory=<names>`; without it, `selector not grounded`. A registry held by a service is `UNREADABLE`, never "no dead flags". Settled cases: [`precedents/devops.md`](../../../../snippets/precedents/devops.md) § 5, § 23, § 24, § 27, § 28.

Not here: choice of strategy (`@deployment-engineer`), plain config per environment (`deploy-safety-scan` §6), a schema both versions share (`migration-safety` §4).

## Output

One line per finding, one word per class, all nine:

```
<file:line>  high  §5 canary  <metric and condition, the environment, why it can never fail>. Fix: <the change>. Proof: <read | V232 result>
unconfirmed: <file:line>  <the missing link, and how to settle it>
§1 1 found · §2 none · … · §9 none · not run: <lane, why>   (no rollout object or no flag: N/A)
```

A high row needs a second reader ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)); alone, do that pass last and mark it `self-verified`.
