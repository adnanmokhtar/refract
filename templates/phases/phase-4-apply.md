---
phase: 4
name: apply
applies-to-modes: [all]
inputs: [approved-plan, codebase-profile, selected-tracks]
outputs: [CLAUDE.md, ai/, .claude/, tool adapters when enabled]
exit-criteria: every planned file written; copy verified; managed markers in place
---

# Phase 4: apply

Do these in order. Open a file when its step starts. The scripts of STEP ZERO in `commands/setup-project.md` run at their place in this order.

| Step | What | File | When |
|---|---|---|---|
| 4.0 | Check the packs before the first write | `phase-4.0-preflight.md` | always |
| 4.1 | Baseline, hooks, permissions, workspace members | same, § 4.1 | always |
| 4.2 | Copy or author each track | `phase-4.2-apply.md` | always |
| 4.2.d | CI job in shadow mode | same | always |
| 4.2.e | Short listing of skills | same | always |
| 4.3 | Reference pages: framework, database engine, infrastructure tool | same, the loop in § 4.2.b | the profile shows one a track has a page for |
| 4.4 | Technical domains | same | a signal was detected or `--include` |
| 4.4a | Modules and stack into `ai/` | same | always |
| 4.4b | Business domain, regulatory overlay | same | a domain or regime is known |
| 4.5 | Write an agent for a strong signal that has none | `phase-4-templates.md` | a signal has no agent |
| 4.6 | `apply-anchors.sh`, `check-installed-refs.py`, then the few files that need a hand | same | not `--lightweight` |
| 4.6b | One page of this project's own facts per field, given to its readers | same | past fixes or written rules exist; not `--lightweight` |
| 4.7 | Fill `ai/` | same | not `--lightweight` |
| 4.7b | Project-context files | same | always |
| 4.6-DEEP, 4.7-DEEP, 4.8-DEEP | Second round | `phase-4.6-deep.md`, `phase-4.7-deep.md`, `phase-4.8-deep.md` | REFINE |

Rules for every step:

- Pack files are copied by the shell, never retyped by you: a typed copy skips files.
- A rule or agent you write yourself names this repo's modules, base classes and conventions, each with a real path (N16).
- Never invent a path, symbol or method. Cite only what the extraction files or the code show (A12).
- Give a new file its home in `ai/modules.md` before you write it (A16).
- What may be written over on a second run: `templates/idempotency.md`.
- Adapters are written in Phase 5, after the first audit, from the finished files.
