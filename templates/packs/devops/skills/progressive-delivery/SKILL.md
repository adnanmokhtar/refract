---
name: progressive-delivery
description: "Use when asked to review or check canary releases, rollouts, analysis templates or feature flags. Finds canaries that can never fail, flags that switch the risky path on when the provider is down, kill switches that need a deploy, dead, stale and ownerless flags."
kind: skill
pack: devops
allowed-tools: [Read, Grep, Glob, Bash]
---

# Skill: progressive-delivery

Two safety nets that look present and do nothing: a canary whose analysis cannot fail, and a flag that cannot be flipped, or that flips the wrong way when its provider is down.

A candidate is a finding when the rollout or flag reaches a real environment, the event happens (a bad image, a provider outage, someone needing the switch during an incident), nothing else covers it (a second metric that can fail, an offline value file), and both ends are named: the template and the rollout that uses it, or the call and the registry entry.

## Run it

`bash scripts/progressive-delivery.sh <root>` from this skill's folder. `0a`, `0b` rollout objects and their render; `5` one row per metric with codes (`NEVER-FAILS`, `LIMIT>=COUNT`, `DRYRUN`, `UNSCOPED`, `ZERO-FALLBACK`, `NO-ANALYSIS`, `BG-AUTO-PROMOTE`, `SKIP-ANALYSIS`), `5g` whether each query names a metric that exists; `1`-`3` keys, references, owners; `4` flags read at boot; `6` values per environment; `7` flags that choose config; `8` unsafe defaults; `9` build-time flags. `HARNESS BROKEN` voids every dead-key row. `render-only:` marks a value an overlay changed.

Without Bash: read every rollout and analysis file, the flag registry, and every place a flag is read, then ask every question below.

## Classes

### 1. Dead and orphan keys
Declared and read nowhere (also search constants, the UPPER_CASE form and wrappers, and ask whether another repository shares the registry), or read and declared nowhere, so it always returns its default. Low, medium when the orphan guards a risky path.

### 2. Stale flags
On in every environment past its date, or replaced by a constant in code. Fine: a permanent operations switch. Low.

### 3. No owner or end date
A release flag with neither. One finding per registry. Fine: permanent and ramp flags. Low.

### 4. No kill switch on a risky path
Payments, refunds, deletes, bulk or outbound actions behind an environment variable read once at module load, or behind nothing. Turning it off then means a restart or a deploy. Does the flag guard the action itself, or only a log line? Fine: a value read per request; another runtime switch on the same path. V233. Medium, high for money or data loss.

### 5. A canary that cannot fail
For each metric: name a value it can really take that fails the condition.
- `result[0] >= 0` on a rate, a percent compared with a fraction, seconds with milliseconds, no condition at all.
- `failureLimit` at or above `count`; the metric listed under `dryRun`.
- The query reads the whole service, not the canary's pods; it names a series nothing emits; `or vector(0)` turns "no data" into a pass.
- No analysis step; blue-green that promotes itself; Flagger `metrics: []`, `skipAnalysis: true` or a threshold with `min: 0`.

The gate is the template: one metric that can fail makes it real. Judge the render, since an overlay can raise a limit. Fine: a declared load job whose check can fail. V232. High.

### 6. Values that differ between environments
Production on while staging is off: production runs what nothing tested. Staging ahead is the normal order. Fine: a ramp, a difference written beside the key. Medium.

### 7. A flag that chooses config
Flipping it also changes a host, a credential, a region or a queue. Does the second target exist everywhere the flag can turn on? Medium.

### 8. The wrong default
`getBooleanValue('new-checkout', true)`, or a fallback that returns true: when the provider is down, everybody gets the new path. Read the meaning of the name first: `disable-old-pricing` true may be the safe side. V233. Medium, high on a risky path.

### 9. Built in, called runtime
`VITE_*`, `NEXT_PUBLIC_*`, `REACT_APP_*` or a build argument, while a registry, runbook or incident plan says it can be flipped. V233. Medium.

## Prove it

Canary: a value that fails each condition, and on a throwaway cluster an image with 20 % errors must be aborted. Flags: a unit test with a provider that throws must take the old path. The query check needs the observability pack's `rule-inventory.py --check=selectors --inventory=<names>`; without it write `selector not grounded`. A registry held by a service is `UNREADABLE`, never "no dead flags". Oracles: [`proof-oracles.md`](../../../../snippets/proof-oracles.md) § DevOps, V232, V233. Settled cases: [`precedents/devops.md`](../../../../snippets/precedents/devops.md) § 5, § 23, § 24, § 27, § 28. Never a real cluster.

Not this skill: the choice of strategy (`@deployment-engineer`), watching one rollout (`monitor-deploy`), plain config per environment (`deploy-safety-scan` §6), a schema both versions share (`migration-safety` §4).

A high finding is read again by someone else before it counts ([`refute-before-report.md`](../../../../snippets/refute-before-report.md)).

## Output

```
<file:line>  high  §5 canary  <metric and condition, the environment, why it can never fail>. Fix: <the change>. Proof: <read | V232 result>
unconfirmed: <file:line>  <the missing link, and how to settle it>
§1 1 found · §2 none · … · §9 none · not run: <lane, why>   (no rollout object or no flag: N/A)
```
