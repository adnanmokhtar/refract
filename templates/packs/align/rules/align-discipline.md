---
name: align-discipline
description: Enforce declared conventions only
kind: rule
pack: align
severity: must
applies-to: every-alignment-sweep
---

# Align rule

Running an alignment sweep, read `.claude/templates/snippets/align-discipline-full.md`: same headings, in full.

## Scope

Enforce only what the project declares: a lint rule at `error`, a line a human wrote, an ADR, a token, a named wrapper. Each row quotes it. A majority or a generated line is a proposal. Another pack's class (security, performance, data, quality) is routed, never closed here.

## Tier classification

trivial by default; standard from 3 files or an exported name; heavy for a boundary, public API, over 10 files, or an auth, permission or tenant wrapper: a reviewer before merge.

## Proof classes

EQ: a zero diff. VC: a visual diff and `approval:` a human wrote. FN: a behaviour test, failing first.

## Per-finding audit

11 hard halts: no evidence, a hand-wave, no oracle, a verb outside the 21, added lines on a structural row, an uncited idiom, a test or snapshot touched, scope creep, a new abstraction, a reinvented wrapper, an unproven close.

## Must

- Open the source and refute before reporting. One finding per commit; update the ledger.
- Say what did not run; never print it as zero.

## Must not

- Edit a test, snapshot, baseline or the oracle to make a swap pass.
- Add an abstraction the oracle does not name.
- Skip the ledger, change a tier or park a row silently.

## Enforcement

`/align-gate <N>`, `validate-align-artifacts.sh`, `align-sweep-gate.py`.
