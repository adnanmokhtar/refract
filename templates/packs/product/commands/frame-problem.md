---
description: "Turns a request or complaint into a problem that can be argued with before anyone builds: who has it, the evidence, what they do today, how it is judged, when to stop. Writes a brief, not a spec (/analyze-task). Not for what is unbuilt (/roadmap)."
kind: command
pack: product
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task]
---

# /frame-problem [<problem or feature request>]

For anything larger than a sprint. **Every claim is evidence with its source, or an assumption. There is no third kind.** Never invent a quote, a persona or a number: with no research, the brief says "no direct evidence" and what to go and find out.

## 1. Ask once

One question that covers whatever is missing: **who** (a named group, not "users"); **when** it happens to them; **what they are trying to do**, in their words; **what stops them**, and what that costs them; **what evidence exists** and where. A noun in the answer that names a feature: rewrite it as the problem.

**Stop and say so** (or park, as `askPolicy` says; [`ask-policy.md`](../../../snippets/ask-policy.md) § 6 is always asked) when: after two questions it is still a solution; the group is "everyone"; nothing the system sends could show success; the decision is already made and the brief is wanted to justify it.

Raw notes nobody has worked through: `/synthesize-research` first. Get ticket counts and product numbers, where they can be reached.

## 2. Write the brief

Dispatch `@product-strategist` (it reads `ai/patterns/problem-framing.md` and the strategy pages), then check its brief against § 3 and run `assumption-ledger` on it. A metric whose event is missing is work that lands before launch.

Save it as `ai/product/briefs/<slug>.md`, dated, and add the top assumptions to `ai/product/assumptions.md`. The brief is reviewed again on the kill-criteria date.

## 3. Output

```
## /frame-problem — <slug>
Problem: <who · when · trying to · blocked by · costing them>     mechanism-free: <yes>
Evidence:
| Source | Class | Count | Recency | Supports | Does NOT support |
Strongest class present: <class>   |   Claims labelled assumption: <n>
Today's alternative: <named>   Switching cost: <what must be true>
Options:
| Option | Sized | Confidence | Cost | Trade-off |
| do nothing | <what happens> | … | … | <consequence> |
Success metric:  <name> — now <x> → <y> by <date>   instrumented: <yes | gap: …>
Counter-metric:  <name> — rollback at <z>            instrumented: <yes | gap: …>
Kill criteria:   <condition> by <date>               Decision owner: <named person>
Assumption ledger (top rows):
| # | Assumption | Impact | Uncertainty | Cheapest test | Cost |
Recommendation: pursue | pursue smaller | test first | do not pursue — <one line>
Status: COMPLETE | INCOMPLETE — unmet: <list>
```

COMPLETE: no feature in the problem, every claim sourced or labelled, do nothing scored, both metrics named with how they are measured, kill criteria with a date and a person. `@requirements-reviewer` blocks a spec whose brief has no counter-metric, and `@scope-arbiter` needs the success metric.

Next: `/define-success`, then `/analyze-task` for the spec.
