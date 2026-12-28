---
name: experiment-assignment
description: "Pattern: experiment assignment, stable hash buckets, exposure once where shown, a fixed analysis plan"
kind: ai-pattern
---

# Pattern: experiment assignment

For variants compared by a metric that decides which one ships. A rollout to a share of users is a feature flag.

One module owns hashing, exclusion, consent, the kill switch and exposure. Feature code asks "which arm?" and calls `expose` where it renders.

- **Arm**: `sha256(id : salt : unit)` as a point in [0, 1), then the cumulative weights. No clock, no randomness, no I/O.
- **Salt per experiment.** One shared salt puts the same people in "treatment" of every test, and the tests explain each other.
- **Layers by fixed ranges.** Experiments on one surface or metric share a layer, and each owns a fixed range of `hash(layer : unit)`. "Hash modulo the number of active experiments" moves everybody when one is added.
- **Enrolled or not.** Kill switch on, no consent, or outside the range: control, not enrolled, nothing recorded. A measured control **is** enrolled and is recorded.
- **Sign-in** can change the unit. Carry the first id on, or run the test for signed-in users only.
- **Exposure** once per unit and experiment, by a key, through the project's tracking layer. An effect that runs on every render makes the denominator wrong and plausible.
- **Same unit in assignment and analysis.** Randomise by user, count by session, and the error bars are too small.
- **Only actions after the first exposure count.**
- **The gate, in this order:** sample size reached, split as planned (chi-square, alarm at p < 0.001), guardrails held; only then the primary metric, once, by a saved query with the time it was read. A split of 53 / 47 on a planned 50 / 50 means a redirect or filter lost part of one arm: the result is invalid, not slightly off. Must you look early, use a sequential test.
- **The end**: the losing arm and the spec go in the same change.
