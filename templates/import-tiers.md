---
artifact: import-tiers
purpose: What HOT, WARM and COLD mean in the imports list of /setup-project, and the size limit of each.
imported-by: commands/setup-project.md (frontmatter), every phase that loads files.
---

# Import tiers

| Tier  | When loaded                          | What goes here                                              | Budget |
|-------|--------------------------------------|-------------------------------------------------------------|--------|
| HOT   | Every run, before any phase          | Rules that hold in every phase                              | ≤ 600 lines combined |
| WARM  | When its phase is active             | Phase files, track loader, persona, capabilities index      | per-phase ≤ 600 lines |
| COLD  | Only when a phase names it           | Skeletons, the command template, appendices                 | unbounded |

- The tier is an instruction, not a loader: do not open a file whose phase is not running.
- The lists are in `commands/setup-project.md`. `scripts/lint-import-budget.sh` checks the limits.
- A phase never loads another phase's file; it names the output it needs.
- New import: every phase needs it, HOT; one phase, WARM; reference only, COLD.
