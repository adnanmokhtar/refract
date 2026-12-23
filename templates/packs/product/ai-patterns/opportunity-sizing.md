---
name: opportunity-sizing
description: 'Pattern: Opportunity Sizing (every input sourced or labelled, confidence driven by the weakest input, ranges over point estimates)'
kind: ai-pattern
pack: product
---

# Pattern: Opportunity Sizing

> **Hard rule.** Every input is a number with a source, or a guess that says so and has a range. Confidence is set by the weakest input that moves the answer, never by the average. A guessed input gives a range, not a point.

**Use it** to compare options in a brief, to decide whether something is worth a sprint or a quarter, or when a request is pushed on a size nobody has stated.
**Do not** for law, contract or security (decide the scope instead), for work smaller than the sizing, or in place of judgement: a size informs an argument, it does not end one.

**Halt** when the people cannot be counted from anything; when no success metric is declared; when an input has neither a source nor the word "guess".

## The sum

```
opportunity = reach × affected share × effect size × value per unit
```

| Input | From | Goes wrong when |
|---|---|---|
| **reach** | accounts, users or sessions in a period | the whole market is used, not those who will meet the change |
| **affected share** | research or a metric, with its total | a small sample becomes everyone's rate |
| **effect size** | a similar past change, a benchmark, or a guess | invented; it usually decides the answer |
| **value per unit** | revenue, revenue kept, cost avoided, time × rate | two projects count the same money |

Label each: **measured** (with its query), **derived** (show how), **guess** (range, and what would narrow it).

## Example

> Reach 1,200 accounts export weekly (measured, events, 90 days). Affected 38 of 214 tickets mention it, so 18% of those who write to us (measured; not a rate for all). Effect 2 to 15% fewer leave (guess, nothing to compare with). Value 40 a month (measured).
>
> 1,200 × 0.18 × 0.02 to 0.15 × 40 = **170 to 1,300 a month.**
>
> Confidence: low. Effect size is a guess and drives the answer. Break-even is 600, inside the range: **this size does not settle the decision.** Cheapest next step: offer the export by hand to 20 accounts for a month.

The confidence line is worth more than the number above it: it says what to measure.

**Do nothing is a row**, with what follows from it. Without it every option looks good.

## Mistakes

- A market size with no working shown, or one where everybody buys.
- One exact number made from a guess.
- A size produced after the decision, and close to it.
- Two projects that both keep the same customer: state the overlap.

Used by `problem-framing.md`, `@product-strategist` and `@scope-arbiter`. Shares come from `research-synthesis.md`; costs from `unit-economics.md` (finops pack); each guess goes to `assumption-ledger`.
