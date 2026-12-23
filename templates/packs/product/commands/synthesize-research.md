---
description: "Use when asked what users are telling us, from material that exists: interviews, support tickets, recordings, sales notes, reviews, survey answers. Findings with sources, counts and limits; never an invented quote or number. Not for one message (/triage-support) or deciding what to build (/frame-problem)."
kind: command
pack: product
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task]
---

# /synthesize-research [<corpus or path>]

Says what the material supports, and no more. "2 of 7 people" is a real finding, and more useful than a stronger one that is not true.

## 1. Settle first

- **The material**: what, where, which dates.
- **How it was chosen**, per source: who was asked, who was not. This limits every finding.
- **Privacy**: what may be quoted, what must lose its names.
- **The question**, if there is one. A required answer is not a question.

**Stop and say so** (or park, as `askPolicy` says; [`ask-policy.md`](../../../snippets/ask-policy.md) § 6 is always asked) when: there is no raw material (say what to gather); it is somebody's summary with no record under it (report it as their claim); nobody knows how people were chosen; consent is unclear for personal data (themes only); the conclusion was fixed beforehand.

Read `ai/patterns/research-synthesis.md`, `.claude/rules/product-principles.md`, `ai/users-and-personas.md` (claims to test, not a form to fill), and earlier work in `ai/product/research/`: a finding that contradicts an old one is itself a finding.

## 2. Work through it

Dispatch `@user-research-synthesizer`, then assemble.

1. **List the material before looking for themes.**
2. **Tag from the bottom up**, then group. Never start from expected themes.
3. Keep apart what was **observed**, **said** and **interpreted**. What people did supports *that*; interviews support *why*; surveys support what people say they want. Never move one up.
4. **Count with the total**: `n of N`. Total unknown: say so, give no percentage.
5. **Look for what contradicts each finding.** Report it, or say none was found.
6. Say what each finding does **not** support.
7. **Did new sources stop bringing new themes**, and at which one? If not, more material would change the picture: say so.

Every quote is word for word with its place. A quote that cannot be found again is removed, not softened, and never cut so that its "but" disappears. Material from before a large product change is marked as old.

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

Ranked by strength (kind of evidence, and how many), never by interest. COMPLETE only when all four checks are full, contradicting material is reported or its absence stated, and saturation is stated either way.

Next: `/frame-problem` uses these findings; `evidence-trace` links later requirements to them. A review of the interface by `@ux-reviewer` (ui-ux) is not research; never cite one as the other.
