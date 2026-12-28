---
purpose: How each doc is proven and which gates hold it. Read when writing or auditing docs, or wiring the doc checks.
---

# Documentation principles, in full

What `.claude/rules/doc-principles.md` leaves out.

## How each doc is proven

| Doc surface | Proven by | Run (skill, when installed) |
|---|---|---|
| Setup / getting-started | every step executed in a CLEAN env; a warm machine certifies broken docs | `quickstart-verify` (reports time-to-first-green) |
| Architecture diagram | a diff against the real module and import graph | `doc-drift-scan` §15 |
| Public-API docstrings | coverage of the PUBLIC surface by the project's OWN linter convention; a re-spelt signature counts as a gap | `docstring-coverage` |
| Release notes | derived from categorized commits and PRs, breaking first with before → after, the semver bump COMPUTED | `changelog-generate` (an unclassifiable commit is reported, not dropped) |
| Every other claim (paths, scripts, flags, env, endpoints, links, ADRs, samples) | resolved against its oracle | `/doc-refresh --audit` |

## Formats and homes

- The ADR skeleton is in `ai/patterns/adr-template.md`, the runbook's in `/add-runbook`.
- **`ai/modules.md`** uses the layout Phase 2 detected in this codebase.
- **`ai/status.md`:** SessionStart hooks parse the `Updated:` line and the `## Recent Changes` heading; other sections are free-form.
- A table of contents on a file over 100 lines. A diagram (Mermaid, PlantUML) for a flow with more than 3 actors. Link to source, never paste it.

## In review: fixed in this PR, not a follow-up

- A claim the diff contradicts: a renamed path, a deleted symbol, a dropped env var.
- "We use X" while the manifest shows Y: one of them is wrong.
- A new module with no `ai/modules.md` row; an architectural change with no ADR.

## Enforcement

A gate counts only after it has failed once on a planted defect (the DL-4 mutation proof):

- `doc-claims.py . --check` (`doc-drift-scan`'s engine) in CI on pull requests: exit 1 on a MISS or WRONG claim.
- The repo's own link, lint, site, sample and breaking-change gates, each in its failing setting: `doc-structure-scan` §4 lists them and flags one that cannot fail.
- `ai/status.md` `Updated:` older than 30 days on a changed branch warns; `/doc-refresh` (default mode) is the pre-PR check.
