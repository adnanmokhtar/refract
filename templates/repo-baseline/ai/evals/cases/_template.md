---
id: <kebab-slug>                 # unique; matches the filename
guards: []                        # what promoted knowledge this case protects — REQUIRED for coverage.
                                  # e.g. [.claude/rules/refund-auth.md, ai/conventions.md#tenancy, ai/patterns/idempotency.md]
kind: knowledge                   # knowledge | behavior | regression
created: <YYYY-MM-DD>
source: <what motivated this case> # e.g. ai/dynamic/feedback-learned.md 2026-06-10, or failures/_index #0001
threshold: strict                 # strict = 100% MUST-include AND 0 MUST-NOT (default). Override only with a reason.
---

# Eval: <one-line title>

## Scenario
<!-- The exact prompt given to the AI under test: self-contained, one concrete task or question. -->

<the task / question>

## Setup
<!-- What the graded AI may see. List fixture files only if needed. NEVER put the answer key here. -->

Clean repo — standard project knowledge (ai/, .claude/rules/) available.

## Answer key
<!-- Checkable assertions ONLY: a vague key ("does it well") is TOOTHLESS and counts as no coverage.
     Assert invariants, not exact wording. -->

### MUST include
- [ ] <observable thing the correct output must contain or do>
- [ ] <another checkable assertion>

### MUST NOT
- [ ] <the specific mistake this case guards against — a violation is an automatic FAIL>

## Notes
<!-- Optional: why this case exists, what regression it caught, links to the incident. -->
