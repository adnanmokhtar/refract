# Rule: the engineering baseline is a floor

Every change, with or without a command, meets the rows of `.claude/templates/governance/engineering-baseline/` it fires. How: `.claude/templates/snippets/standards-gate.md`. Size decides who checks and what is written, never which rows count:

- **line**: you check it by trying it.
- **small, medium, large**: the `code-reviewer` (two share a large diff) checks the rows and asks the security and speed questions. No table.
- **money, permission or schema changes**: one more reader, its specialist.

A row is met by a `file:line`, a green test or a command's output. Without one, fix it or report `INCOMPLETE` and name it.

## Precedence, when two rules disagree (full order: `.claude/templates/governance/precedence.md`)

1. Hooks and settings outrank all prose.
2. A baseline row may be tightened, never loosened. It outranks the sibling you mirror and the V1 you port: fix a missing guarantee, never copy it.
3. Regulatory overlay: stricter wins.
4. Domain rule, inside its domain.
5. Stack pack rule.
6. Generic pack rule.
7. Project conventions and siblings: shape only.
8. Template docs and examples.

Ties: the stricter wins on security and data integrity, else the more specific. Numbers live in `.claude/templates/governance/thresholds.json`: cite the `THR-…` id. Report a conflict nothing settles; never pick silently.
