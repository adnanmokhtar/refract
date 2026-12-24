# `.claude/plans/`: a plan written now, built later

A command with `--plan` writes one file here instead of code. Any tool, model or person can build it.

```
1. /add-feature "..." --plan   writes .claude/plans/<command>-<short-slug>-<YYYYMMDD-HHmm>.md
2. /execute-plan <file>        builds it, then runs step 3 by itself. Or another tool reads the file and builds it
3. /verify-plan <file>         compares the result with the plan and gives a verdict
```

Worth it for work of several steps with a clear "done". Not for a one-line fix, an exploration, or a command that only reads.

## The file

Its frontmatter carries a short id (`Plan ID: phc-7f4a`), for `/verify-plan --plan-id <id>`; `--latest` takes the newest plan (`/execute-plan`: the newest not yet fulfilled).

| Section | Purpose |
|---|---|
| `## Goal` | Objective (the WHY) + the single acceptance criterion (observable "done") + out-of-scope / non-goals |
| `## Context` | Module, layer, conventions, cross-cutting rules, failure-catalog warnings |
| `## Approach` **(optional)** | Chosen design + why + alternatives considered + key risk (omit when the Steps are self-evident) |
| `## Inputs` | Files the implementing tool reads BEFORE doing anything |
| `## Outputs` | Files to CREATE / MODIFY / DELETE — the spec |
| `## Constraints` | DON'T-style rules (`/verify-plan` audits these) |
| `## Steps` | Ordered execution recipe |
| `## Known unknowns` **(optional)** | Decisions deferred to implementation time |
| `## Verification` | Lint / typecheck / test / curl commands to run after implementing |
| `## Status` | Checkboxes the implementing tool ticks off |

A missing required section is a malformed plan: **Goal**, Context, Inputs, Outputs, Constraints, Steps, Verification, Status. `## Approach` and `## Known unknowns` are optional.

A writer keeps this order: Constraints come before Steps because every step is bound by them, and an open unknown comes before Verification because it can stop the run. Readers check that a section is there, not its place.

## After the check

- **Fulfilled:** may move to `_archive/`.
- **Drifted:** `## Drift notes` is added, and the person decides.
- **Violated:** an entry goes to `ai/failures/_index.md`: build it again, or write the decision that allows it.

Plans stay out of git by default; only this page is committed. To share them, remove the line from `.gitignore`.
