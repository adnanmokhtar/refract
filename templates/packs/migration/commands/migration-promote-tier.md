---
description: "Change the tier (trivial, standard, heavy) of a migration row while it is being ported, and make the files the new tier needs. Lowering needs a reason and is refused for risky rows."
kind: command
pack: migration
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash]
disable-model-invocation: true
---

# /migration-promote-tier <feature-id> <trivial|standard|heavy> [--reason="<text>"]

For a port that turned out bigger, or smaller, than the scan thought. Tiers and what each needs: `ai/patterns/migration-guardrails.md`.

**Halt unless** the row exists and is `unverified`, `in-progress`, `halted`, `failed` or `pending-review`. `done`, `deprecated` and `parked` rows are refused. Same tier: say so and stop.

**Lowering is refused, and no flag overrides it,** for a row with a P0 in its audit, a `cross_repo_task`, a contract break (it has an ADR), a data write, or a security finding (never below standard). Name the rule that refused. When the P0 was a false alarm, run the audit again first. Any other lowering needs `--reason`; the files of the higher tier stay.

**Raising makes the files first, then changes the row;** when one cannot be made (V1 source missing), the row keeps its tier.
- To standard: contract with Inputs, Outputs, Known V1 bugs ([`extract-v1-contract`](../skills/extract-v1-contract/SKILL.md)); a short plan; the parity test folder.
- To heavy: the nine-section contract, full plan, 30 or more cases with `tolerance.yaml` and goldens, perf decisions, rollback runbook, mapping, API samples when the service layer is touched; then `ai/migration/halts/<id>-pending-review.md`, which starts the review by a person.

Row: `tier:` and one line in `tier_history:` (`- <date>: trivial → standard | reason: "<text>"`). `_history.md`: `<ts>  promote-tier <id>  <old> → <new>  reason: "<text>"`.

Output: old and new tier, reason, files made, and `/find-and-fix <id>` or `/port-feature <id> --heavy` to go on. A row raised twice means the scan misjudged it; say so.
