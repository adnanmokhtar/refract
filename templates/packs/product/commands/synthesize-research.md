---
description: "Says what users are telling us, from interviews, tickets, recordings, sales notes, reviews or surveys: findings with sources, counts and limits, no invented quote. Not for one message (/triage-support) or what to build (/frame-problem)."
kind: command
pack: product
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task]
---

# /synthesize-research [<corpus or path>]

"2 of 7 people" is a real finding, and more useful than a stronger one that is not true.

## 1. Settle first

What the material is, from where and which dates; **how it was chosen**, per source (who was not asked limits every finding); what may be quoted, and what must lose its names; the question, if there is one. A required answer is not a question.

**Stop and say so** (or park, as `askPolicy` says; [`ask-policy.md`](../../../snippets/ask-policy.md) § 6 is always asked) when: there is no raw material (say what to gather); it is somebody's summary with no record under it (report it as their claim); nobody knows how people were chosen; consent is unclear for personal data (themes only); the conclusion was fixed beforehand.

## 2. Work through it

Dispatch `@user-research-synthesizer`; the method is `ai/patterns/research-synthesis.md`. Give it `ai/users-and-personas.md` (claims to test, not a form to fill) and earlier work in `ai/product/research/`: a finding that contradicts an old one is itself a finding. Then look up every quote in the material yourself.

## 3. Save

- `ai/product/research/<slug>.md`, dated, with the list of material.
- `ai/users-and-personas.md`, only where a finding supports the change, with its number.
- Open questions into `ai/product/assumptions.md`.

## 4. Output

```
## /synthesize-research — <corpus> — <date>
Material inventory:
| Type | Count | Date range | Selection | Class |
Total sources: <n>   Saturation: <reached at source <n> | NOT REACHED>
Privacy: <what is verbatim, what is de-identified>
Findings (ranked by strength):
| # | Finding | Class | Support (n of N) | Sources | Disconfirming | Supports | Does NOT support |
Contradictions and open questions:
| Question | Why the material cannot answer it | What would answer it | Cost |
Verbatim quotes:
| Quote | Source (locator) | Context |
Fabrication check: quotes located <n>/<n> · counts with denominators <n>/<n> ·
                   findings with a class label <n>/<n> · findings with a "does not support" line <n>/<n>
Status: COMPLETE | INCOMPLETE — unmet: <list>
```

COMPLETE only when all four checks are full, contradicting material is reported or its absence stated, and saturation is stated either way.

Next: `/frame-problem` uses these findings; `evidence-trace` links later requirements to them.
