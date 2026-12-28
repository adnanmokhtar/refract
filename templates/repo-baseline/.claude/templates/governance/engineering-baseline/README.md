---
artifact: engineering-baseline
purpose: The minimum every change must meet, per stack, whatever the surrounding code or V1 does. Indexed by ID, so a command can ask for evidence per standard.
---

# Engineering baseline

Which standards **this** change must prove it met. The prose of each standard lives in the rule its row names.

## Files: which apply

| File | Applies to |
|---|---|
| `architecture.md` | every change, every stack |
| `quality-gates.md` | every change, every stack |
| `backend-api.md` | `PROJECT_KIND` `backend-*`, and the server half of `mixed` |
| `data.md` | any change that touches a schema, entity, migration, query or repository, or a route or request path that reaches the database, in any stack |
| `web.md` | `frontend-*`, and the browser half of `mixed` |
| `mobile.md` | `mobile-*` (its UI rows point back into `web.md` where the rule is shared) |

Read the files that apply, then keep only the rows whose **Fires when** matches: usually five to fifteen. A *project-level* row is a property of the
repo, not of a diff: `standards-check.py` and `/setup-project-health` report it, and a change's ledger carries it as one line.

## Row format

`| ID | Standard | Fires when the change… | MET means | Checked by | Source |`

- **Fires when**: a property of the diff or plan, never of its size. Size sets ceremony; it never switches a standard off.
- **MET means**: a `file:line`, a named test that ran green, or a command's output. A claim is not evidence.
- **Checked by**: `gate` (the ledger in [`snippets/standards-gate.md`](../../snippets/standards-gate.md)), `hook:<name>` (blocks at edit or stop
  time), `ci`, `standards-check.py` (`python3 ~/.claude/scripts/standards-check.py <repo>`; an OPEN row is UNMET until fixed or allow-listed in
  `.claude/standards-check.allow`), or the agent or command that owns the review.
- **Source**: relative to Refract's `templates/` (`~/.claude/templates/` once synced). In a project, a pack rule is at `.claude/rules/<file>` and a
  pattern at `ai/patterns/<file>`: read whichever exists.

## Verdicts

`MET <evidence>` · `n-a <reason>` · `UNMET` · `SKIPPED — unverified: <command to run>`. Any `UNMET` or `SKIPPED` makes the run **INCOMPLETE**, never a
silent COMPLETE.

## Precedence

**The baseline outranks the sibling and outranks V1** (rule 2 of [`../precedence.md`](../precedence.md)). A sibling or a V1 that lacks a unique
constraint, a timeout or a denial test is a defect to fix in this change, or to record as `UNMET` with a follow-up: never a shape to copy. Numbers
live in [`../thresholds.json`](../thresholds.json), cited by id.

## Waivers

A row that does not apply is `n-a <reason>`. A project that departs from one on purpose records an ADR citing the ID in its decisions directory; the
row then reads `n-a — ADR-NNNN`. An undocumented departure is `UNMET`.

## IDs

Append-only: never renumber, never reuse a retired one. Families: `SEC`, `API`, `PERF`, `OBS`, `RES`, `DATA`, `ARCH`, `WEB`, `MOB`, `QG`.
