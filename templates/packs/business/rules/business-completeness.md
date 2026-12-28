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

- What a person starts, they can finish, undo and leave: every create, subscribe, connect or share has its way back on their own screen (unsubscribe within 2 taps), or a written exemption; every send has a resend; every async operation shows its status.
- Every error and empty state offers the next step; success and failure never read the same. The unhappy paths are tested: declined, no network, no permission, rate limited, partly done.
- A flow across people ends: each step tells the next person.
- Every status move checks the current state first; every state can be reached and left, or is final.
- Every limit names the layer that enforces it (database, model, service), never the caller. No layer on money, stock or a balance: a BLOCKER.
- Money is an integer minor unit or a decimal, never a float, and carries its currency.
- Funnel events at every step; an audit log on role change, export and account deletion.

Status, money or a limit changed: cite its detector's result, never a bare "clean". Which one: `.claude/templates/snippets/business-completeness-full.md`.
