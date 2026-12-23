# templates/phases/

One file per phase of `/setup-project`. `commands/setup-project.md` gives the order and opens each file only when its phase runs.

- Filename: `phase-{N}-{slug}.md`. Under 600 lines, aim at 1,200 words.
- Frontmatter: `phase`, `name`, `applies-to-modes`, `inputs`, `outputs`, `exit-criteria`. `scripts/lint-phase-dag.sh` checks that each input file is another phase's output in the modes that need it.
- A phase names another phase's output; it does not repeat its text.
- A rule that a script checks is written as "run X; exit N means Y".

| File | Phase |
|---|---|
| `phase-0-backup-extract.md` | 0: reports, backup, prior knowledge |
| `phase-1-detect-mode.md` | 1: mode and shape (runs first) |
| `phase-2-profile.md` | 2: profile, idioms, coverage, deep extraction |
| `phase-3-plan.md` | 3: delta, tools, plan, approval |
| `phase-4-apply.md` | 4: index of its steps |
| `phase-4.0-preflight.md` | 4.0 pack check, 4.1 baseline |
| `phase-4.2-apply.md` | 4.2 to 4.4b: packs, domains, overlays |
| `phase-4-templates.md` | 4.5 to 4.7b: missing agents, anchors, `ai/` |
| `phase-4.6-deep.md`, `phase-4.7-deep.md`, `phase-4.8-deep.md` | REFINE only |
| `phase-5-verify.md` | 5: audit; opens `phase-5.0-retry.md`, `phase-5.1-baseline.md`, `phase-5-checklist.md`, `phase-5.5-quality.md` |
| `phase-6-learn.md` | 6: the learning loop |
