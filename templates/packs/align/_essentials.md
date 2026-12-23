---
track: align
purpose: Find the live places that break a convention this project declares (a lint rule at error, a line a person wrote, an ADR, the glossary, the tokens, a named wrapper), quote the line that declares it, and close them with proof that nothing else changed. What another pack owns goes to that pack's fix command.
essentials:
  agents: [align-gate-auditor, align-idiom-auditor, align-evidence-auditor, align-ledger-auditor]
  commands: [align-scan, align-plan, align-phase, align-gate, align-fast, align-status, align-final, align-rollback, align-park, align-unpark, align-replan, align-recheck, align-promote-tier]
  skills: [align-detect, convention-oracle, wrapper-adoption-scan, naming-layout-scan, convention-ratchet-scan, find-and-align]
  rules: [align-discipline]
  rule_references: [align-discipline-catalogue]   # examples for pack authors; never installed in a project
  ai-patterns: [align-ledger, align-guardrails]
---

# Align: essentials manifest

Files listed above are the minimal subset copied when `/setup-project --minimal` is used. Standard mode copies the entire pack.

Loaded with `--include=align`; never by itself. It needs something declared. With nothing declared every class prints `N/A (no declared convention)`: run `/setup-project --refine` when the code follows rules nobody wrote down, `/polish` when it follows none.

## Which command

| You want | Command |
|---|---|
| to know what breaks the conventions | `/align-scan`; on a branch `/align-scan --changed <base>` |
| that report closed, without phases | `/align --from-audit <report>` |
| one area scanned and fixed | `/align-recheck <words or path>` |
| a large sweep, in phases | `/align-scan`, `/align-plan`, then `/align-fast <N>` per phase, last `/align-final` |
| the same, step by step | `/align-phase <N>`, then `/align-gate <N>` |

**For one row:** `/align-park`, `/align-unpark`, `/align-promote-tier`. **For a phase:** `/align-replan`, `/align-rollback`. **Any time:** `/align-status`.

No command runs every phase: each phase is one review. The fix commands need lint, types, build and tests green at HEAD; the scan does not.

First sweep over 200 rows: `/align-scan --first-run`, then `/align-plan --exclude-tier=heavy`. Mostly generated lines: ratify them before planning. Again after a lint or convention change, and every month or quarter; nothing here schedules it.

## What it works with

The 34 classes, who finds each and who closes it: `align-detect` § The class ledger. Tokens (ui-ux), translation and accessibility (frontend), layers (code-quality) and API shape (backend) are found by those packs' detectors when installed, else `N/A (owner pack <x> not installed)`. Security, performance, data, error handling, dead code and complexity are never graded here. Beside the migration pack, V2's declared conventions win; V1's shape is no reason.

The minimal set holds every agent and command because they hand work to each other: a missing auditor leaves its checks to nobody.
