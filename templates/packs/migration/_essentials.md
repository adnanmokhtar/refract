---
track: migration
purpose: Port V1 to V2 feature by feature. Read V1, rebuild it in V2's structure, prove both give the same answers, move the data and the traffic with a way back. Any stack.
essentials:
  agents: [migration-architect, parity-auditor]
  commands: [migrate, migration-sync, migration-scan, migration-plan, migration-phase, migration-fast, migration-gate, migration-final, migration-rollback, migration-replan, migration-park, migration-unpark, migration-deprecate, compare-v1, find-and-fix, port-feature, migration-status, draft-phase-adrs, migration-recheck, cross-repo-task, migration-promote-tier]
  skills: [extract-v1-contract, parity-test-generate, perf-uplift-survey, paired-inventory, surface-parity-scan, semantics-parity-scan, side-effect-parity-scan, data-cutover-orchestrate, cutover-routing-scan, parity-proof-scan]
  rules: [migration-discipline]
  rule_references: [migration-discipline-catalogue]   # examples for pack authors; never installed in a project
  ai-patterns: [feature-port, parity-testing, migration-ledger, migration-guardrails]
---

# Migration: essentials manifest

Files listed above are the minimal subset copied when `/setup-project --minimal` is used. Standard mode copies the entire pack.

The pack loads when Phase 2 finds a migration: V1 beside V2, `legacy/` beside `new/`, `-v2` or `-next` workspaces, or a README that says so. `--include=migration` adds it by hand.

## Which command

| You want | Command |
|---|---|
| everything ported, without choosing steps | `/migrate` |
| one feature, small or medium | `/find-and-fix <feature>` |
| one feature with staged traffic, data moves or approval | `/port-feature <feature> --heavy` |
| V1's new commits brought over | `/migration-sync` |
| to know what still differs, before a cutover | `/compare-v1` |
| the differences it found closed | `/find-and-fix --from-audit=<report>` |
| to check something already ported | `/migration-recheck` |

**In phases:** `/migration-scan`, `/migration-plan`, then per phase `/migration-fast <N>`, or step by step `/migration-phase <N> --audit-only`, `/draft-phase-adrs <N>`, `/migration-phase <N> --chain`, `/migration-gate <N>`. Last, `/migration-final`.

**For one row:** `/migration-park`, `-unpark`, `-deprecate`, `-promote-tier`. **For a phase:** `/migration-replan`, `-rollback`. **Any time:** `/migration-status`. **Another repo must change first:** `/cross-repo-task`.

The minimal set holds every command because they hand work to each other: `/migration-fast` and `/migration-phase` port small rows with `/find-and-fix`.
