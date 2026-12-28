---
purpose: Checks a change against the baseline rows it fires, by size.
---

# Standards gate

The rows ([`engineering-baseline/`](../governance/engineering-baseline/README.md)) are a floor at every size. Size and sensitivity are `/task` § 2's: line, small, medium, large; money, permission, schema.

## Step 1: Select

Take the rows whose **Fires when** fits, from `architecture.md`, `quality-gates.md`, `backend-api.md` / `web.md` / `mobile.md` by stack, `data.md` for a schema, query or route that reaches the database, and the project's own rules. A sibling or V1 that breaks a row is fixed here, never copied. Small and up: one plan line, `Baseline: DATA-1, SEC-01`.

## Step 1b: Who checks

- **line**: you, by trying it.
- **small**: you, on your own diff. **medium, large**: the `code-reviewer`, given the rows, beside the specialists of [`change-team.md`](change-team.md). Whoever checks asks: who may call this, whose data shows, is input trusted, is a retry safe, does it slow with data?
- **Sensitive**: one more: money `domain-model-auditor`, permission (login, roles, tenant scope) `security-auditor`, schema `schema-reviewer`.

A reader that cannot run: its rows are `SKIPPED`, never self-graded.

## Step 2: Close

- `MET` needs a `file:line`, a test that ran green or a command's output. Else `UNMET`, or `n-a <reason>`.
- `python3 .claude/scripts/standards-check.py . --changed=<base>`: an OPEN line is `UNMET`.
- A `requirements.md`: every line built or a question, and `requirements-check.py` exits 0.
- Old gaps neither touched nor copied: name only.

Fix an open row, or end `INCOMPLETE` naming it. Print: `Standards gate: <N> fired, <M> met, open: <rows or none>`.

The full path, on a person's word: [`standards-gate-full.md`](standards-gate-full.md).
