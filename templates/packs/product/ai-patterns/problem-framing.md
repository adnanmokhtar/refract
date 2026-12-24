---
name: problem-framing
description: 'Pattern: Problem Framing (mechanism-free statement, labelled evidence, the do-nothing baseline, metric pair, kill criteria)'
kind: ai-pattern
pack: product
---

# Pattern: Problem Framing

> **Hard rule.** The problem names no solution. Every claim is cited or labelled an assumption; nothing is invented. Doing nothing is a scored option. The success metric has a counter-metric. Kill criteria have a date and a named person, written before anyone is committed.

**Use it** when a solution arrives with no problem, before a request enters a roadmap, or before anything larger than a sprint.
**Do not** for a defect whose right behaviour is known, a duty from law or contract (that is the frame; decide scope), or work already agreed, where the brief would only justify it.

**Halt** when it is still a solution after asking twice; when it is for "everyone"; when nothing the system sends could show success; when no evidence can be reached (write a ledger of assumptions instead).

## Does it name a feature?

> "We need an integrations marketplace." Now everyone designs a marketplace. Nobody asks which integration, or for whom.
>
> "Finance staff cannot get orders into their accounting system without a weekly export by hand: two hours, with typing errors." Now a marketplace is one option among several, and it can lose.

| Slot | Say | Not |
|---|---|---|
| **who** | a named group | "users" |
| **when** | what sets it off | always |
| **trying to** | the result, in their words | our words |
| **blocked by** | the exact obstacle | "it's hard" |
| **costing them** | their loss | ours |

## Evidence, strongest first

What people did (shows *that*, not why). Support and sales records (how often and how bad, not those who stay silent). Interviews (why, not how many). Surveys and votes (interest, not what people will do). Our opinion (an idea to test). Give each a count and a date.

"No direct evidence; assumption ranked 1" is a better brief than a confident one.

## Doing nothing

People already do something: a competitor, a spreadsheet, going without. Name it, and what would have to be true for them to leave it. Then score it beside the other options.

## Two numbers, one stop

- **Success metric**: one outcome, now, target, window.
- **Counter-metric**: what shows harm, and where we roll back. Sales up and refunds up; speed up and accuracy down.
- Both measured before launch, or never.
- **Kill criteria**: what result, by when, means stop, and who says so. A project that cannot fail is only extended.

Close with the assumptions, ranked, each with its cheapest test (`assumption-ledger`).

## Mistakes

- Opinion in the voice of data. "Users want" with nobody seen doing anything.
- A metric that counts activity.
- "We fall behind", or a competitor's feature, as the whole reason.
- A review date that passed and nobody noticed.
- A brief dated after the work began.

Sizes: `opportunity-sizing.md`. Evidence: `research-synthesis.md`. What the problem becomes: `acceptance-criteria.md`. Written by `/frame-problem` with `@product-strategist`.
