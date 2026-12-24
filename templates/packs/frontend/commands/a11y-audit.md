---
description: "WCAG 2.2 AA audit: preset of /frontend-audit --classes=a11y."
kind: command
pack: frontend
allowed-tools: [Read, Grep, Glob, Skill]
---

# /a11y-audit [base-branch] [--whole-repo] [--routes=<glob>]

`/frontend-audit` with one family. Call it through the Skill tool, with every flag the user gave:

```text
/frontend-audit --classes=a11y <base-branch | --whole-repo> [--routes=<glob>]
```

What this preset adds:
- **Questions:** "Controls, forms, dialogs" on that page, plus `a11y-code-scan` §1 to §14. With a running app, `a11y-scan` §1 to §7; without one those rows read `NOT-RUN`. Motion is `motion-audit`'s (ui-ux, when installed). The other families read `N/A (out of scope)`.
- **Judge:** `@ux-reviewer` (ui-ux) when `.claude/agents/ux-reviewer.md` exists: its block has one line per WCAG 2.2 A and AA criterion. Else `@accessibility-auditor`. Name the one that ran.
- **Ask** whether an image is decoration when the code cannot say. Never invent `alt` text.
- **The limit, printed in every report:** a clean run is the automated floor, never "accessible" or "WCAG compliant". A `GO` reads `GO: automated floor; manual pass <recorded at <path> | not recorded>`.

The report is `ai/audits/<date>-frontend-a11y.md`. It ends with `## What to do next`, then `/frontend-fix`. A native mobile tree has no DOM: `N/A`, send to the mobile pack.

`/frontend-audit` missing (an old install): print `Missing: /frontend-audit. Run /setup-project --refresh.` and stop.
