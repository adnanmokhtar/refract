---
name: business-completeness
description: Done is the completed cycle, with a way back from every error
kind: rule
pack: business
applies-to: every-feature
severity: must
---

# Business completeness

## Must

- Every Create has Read, Update and Delete, or a written exemption; after a create, its read shows it. Subscribe has an unsubscribe within 2 taps.
- Every Send has a Resend, with nothing typed twice.
- Every async operation shows its status: processing, sent, failed, cancelled.
- Every error offers a way on, in plain words; every empty state offers an action.
- A flow across people ends: each step tells the next person.
- A status is a guarded graph: every state reachable, an end exists, each transition checks the current state first.
- Every invariant names the layer that enforces it (database constraint, model, service), never the caller. No layer on money, stock or balance: a BLOCKER.
- Money is an integer minor unit or a decimal, never a float, and carries its currency.
- Funnel events at every step. Audit log on role change, export and account deletion. A denied path per role.

## Must not

- Ship with the unhappy path untested: declined, network down, no permission, rate limited, partly done.
- Ship an irreversible action with no cancel or undo, or a frightening exit.
- Show success and failure with the same message.

Status, money or an invariant changed: cite its detector's result, never a bare "clean". Which one: `.claude/templates/snippets/business-completeness-full.md`.
