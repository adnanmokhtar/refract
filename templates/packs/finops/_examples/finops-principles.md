---
name: finops-principles
description: Every design states its cost
kind: example
pack: finops
severity: must
applies-to: finops-track
---
<!-- generated-from: templates/packs/finops/rules/finops-principles.md
     Do not hand-edit: edit the source, then validate-pack-consistency.sh --recopy-apply. -->

# FinOps principles

## Must

- A design states its cost at target and at 10× target, its idle floor with an owner, and its egress path.
- Name what is billed (requests, bytes, hours, tokens) before comparing options. Each figure cites a dated unit price and the usage assumed.
- Label every figure `measured`, `ALLOCATED (basis: <named proxy>)` or `NOT DERIVABLE: <what would provide it>`.
- A persistent store ships with its retention, a resource with its allocation tags.
- Every retry and fan-out against a billed service is bounded.
- A guardrail has a threshold from history or a stated expectation, a recipient and an action. A change projected outside it blocks.

## Must not

- Fill a gap with a plausible number: write `UNKNOWN: <what would settle it>`.
- Claim a saving against list price, or compare on a minor dimension.
- Create a store, log stream, topic, backup or preview environment with no expiry.
- Make a paid call per row.
- Raise a log level, add a high-cardinality label or a cross-zone hop without its volume.
- Set a budget in a console, or from last year plus a margin. Suppress a detector with no expiry.
- Rank or recommend on cost alone: name what is traded away.

For an audit or a guardrail: `.claude/templates/snippets/finops-principles-full.md`.
