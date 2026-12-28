---
purpose: The product rules with their reasons, ranking assumptions, and which check enforces what. Read when writing or reviewing a brief or a requirement in depth.
---

# Product principles, in full

What `.claude/rules/product-principles.md` leaves out.

## Writing it

- **The problem statement** holds no noun that names a feature, and speaks the users' words. What they do today may be a competitor, a spreadsheet, a manual process or nothing.
- **A source** has a locator, a count and a date. State what each finding does NOT support, and report disconfirming material, or say none was found.
- **A brief that justifies a decision already made** says so.
- **A constrained mechanism** may sit in a requirement, with what constrains it.
- **A proxy metric** is called a proxy, with what it stands for. Reuse an existing metric definition: a second one gives two answers and a dispute.
- **The smallest change distinguishable from noise** at today's volume is stated before the target.
- **Scope is shown with its "won't" half.** The reversal set is checked at scope time, where it is cheapest; a missing reversal ships only as a communicated gap.
- **A review lists the defects** of a requirement and leaves the text to its author, who otherwise never sees the defect rate.

## Ranking assumptions

By impact × uncertainty, each with the **cheapest** test, not the most rigorous. The `fatal × high` rows are settled before committing. Each has an expiry date: one carried past it has quietly become a
fact.

## Enforcement

- `@requirements-reviewer` BLOCKs on an unfalsifiable primary criterion, a missing reversal on a destructive action, a missing counter-metric.
- `acceptance-criteria-check`: the falsifiability test, one row per criterion, no sampling.
- `evidence-trace`: the unsourced claims by name, before estimation.
- `launch-readiness`: metrics queried live, rollback exercised, the decision rule pre-committed with an owner and a calendar entry.

All four are **agent-enforced**: no external validator checks requirement prose.
