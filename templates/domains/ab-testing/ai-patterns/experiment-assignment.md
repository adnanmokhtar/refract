---
name: experiment-assignment
description: "Pattern: experiment assignment, stable hash buckets, exposure once where shown, a fixed analysis plan"
kind: ai-pattern
---

# Pattern: experiment assignment

**Use it** when variants are compared and a metric decides which one ships. **Not** for a rollout to a share of users (a feature flag), nor for tracking with no assigned variant.

One module owns hashing, exclusion, consent, the kill switch and exposure. Feature code asks "which arm?" and calls `expose` where it renders.

```ts
// Same (id, salt, unit) gives the same point in [0, 1) for ever. No clock, no randomness, no I/O.
function point(id: string, salt: string, unit: string): number {
  const h = createHash("sha256").update(`${id}:${salt}:${unit}`).digest();
  return h.readUInt32BE(0) / 2 ** 32;
}

function pick(at: number, arms: { key: string; weight: number }[]): string {
  const total = arms.reduce((s, a) => s + a.weight, 0);
  let edge = 0;
  for (const a of arms) if (at < (edge += a.weight / total)) return a.key;
  return arms[arms.length - 1].key;
}

assign(id: string, ctx: AuthContext): Assignment {
  const spec = this.specs.get(id);
  const out = { id, arm: "control", enrolled: false };
  if (!spec.enabled || !this.consent.allows(ctx, spec.consentClass)) return out;   // kill switch, consent
  const unit = ctx.userId ?? this.stickyId.issue(ctx);            // session, or a signed httpOnly cookie
  const slot = point(spec.layer, "layer", unit);                  // each experiment owns a fixed range of its layer
  if (slot < spec.layerFrom || slot >= spec.layerTo) return out;
  return { id, arm: pick(point(id, spec.salt, unit), spec.arms), enrolled: true, unit };
}

expose(a: Assignment): void {                                     // called by the code that renders the arm
  if (!a.enrolled) return;                                        // a measured control IS enrolled, so it is recorded
  this.analytics.trackOnce(`expose:${a.id}:${a.unit}`, "experiment_exposure",
    { experiment: a.id, arm: a.arm, unit: a.unit });
}
```

## The choices

- **Salt per experiment.** One shared salt puts the same people in "treatment" of every test, so tests explain each other.
- **Layer by fixed ranges**, not "hash modulo the number of active experiments": adding one would move everybody.
- **Sign-in.** An anonymous visitor who signs in can change unit. Carry the first id on, or run the test for signed-in users only.
- **Same unit in assignment and analysis.** Randomise by user, then count by session, and the error bars are too small.
- **Metrics after exposure only.** Conversions from before the first exposure do not count.
- **The gate, in this order:** sample size reached? split as planned (chi-square, alarm at p < 0.001)? guardrails held? Only then the primary metric, once.
- **The end.** A decided experiment loses its losing arm and its spec in the same change.

## What goes wrong

| Seen | What it does |
|---|---|
| `Math.random() < 0.5` in a request | one person lands in both arms |
| `req.query.variant`, `x-user-id` | a bot fills one arm |
| exposure in `assign()` or in an effect that runs on every render | the denominator is wrong and looks plausible |
| exposure only in the treatment branch | there is nothing to compare with |
| a CDN or page cache with no arm in its key | everyone gets the first visitor's arm |
| 53 / 47 on a planned 50 / 50, shipped | a redirect or a filter lost part of one arm |
| an hourly job that ships on `p < 0.05` | noise is shipped as a win |
| `track({ ...user })` | the event store becomes a personal data store |

Rule: `.claude/rules/ab-testing-discipline.md`.
