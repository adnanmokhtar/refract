---
name: opportunity-sizing
description: 'Pattern: Opportunity Sizing (every input sourced or labelled, confidence driven by the weakest input, ranges over point estimates)'
kind: ai-pattern
pack: product
---

# Pattern: Opportunity Sizing

> **Hard rule.** Every input is a number with a source, or a guess that says so and has a range. Confidence is set by the weakest input that moves the answer, never by the average. A guessed input gives a range, not a point.

Not for law, contract or security (decide the scope instead) or for work smaller than the sizing. **Halt** when the people cannot be counted from anything; when no success metric is declared; when an input has neither a source nor the word "guess".

```
opportunity = reach × affected share × effect size × value per unit
```

| Input | Goes wrong when |
|---|---|
| **reach** in a period | the whole market is used, not those who will meet the change |
| **affected share**, with its total | a small sample, or the share of those who write to us, becomes everyone's rate |
| **effect size**, from a similar past change | invented; it usually decides the answer |
| **value per unit** | two projects count the same customer: state the overlap |

Label each: **measured** (with its query), **derived** (show how), **guess** (range, and what would narrow it).

> Reach 1,200 accounts export weekly (measured, events, 90 days). Affected 38 of 214 tickets mention it, so 18% of those who write to us (measured; not a rate for all). Effect 2 to 15% fewer leave (guess, nothing to compare with). Value 40 a month (measured).
>
> 1,200 × 0.18 × 0.02 to 0.15 × 40 = **170 to 1,300 a month.**
>
> Confidence: low. Effect size is a guess and drives the answer. Break-even is 600, inside the range: **this size does not settle the decision.** Cheapest next step: offer the export by hand to 20 accounts for a month.

The confidence line is worth more than the number above it: it says what to measure. **Do nothing is a row**, with what follows from it; without it every option looks good. A size produced after the decision, and close to it, is a finding.

Costs come from `unit-economics.md` (finops pack); each guess goes to `assumption-ledger`.
