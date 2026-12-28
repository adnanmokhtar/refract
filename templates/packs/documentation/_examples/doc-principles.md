---
name: doc-principles
description: Docs say what is true now
kind: example
pack: documentation
severity: must
applies-to: documentation-track
---
<!-- generated-from: templates/packs/documentation/rules/doc-principles.md
     Do not hand-edit: edit the source, then validate-pack-consistency.sh --recopy-apply. -->

# Documentation principles

## Must

- Docs describe what the code is now and change in the same PR. Two disagree: the code is right, unless the doc is the contract (`/doc-refresh`). A doc nobody will check again is deleted.
- A plan or decision is an ADR (`/add-adr`), written when decided, never prose as if it exists.
- A README opens with what this is, how to run it, how to test it.
- A claim that is not obvious cites a path, migration or commit; a performance number links its benchmark.
- `ai/status.md` starts with `Updated: YYYY-MM-DD` and has `## Recent Changes`, newest first: hooks parse both.
- A new module adds its row to `ai/modules.md`: `| Module | Path | Purpose |`.
- Endpoints are documented in a machine-readable form.
- The exported surface only (precedence A4): one sentence of contract, what it guarantees, assumes and raises.

## Must not

- A comment that repeats the code, or names a PR or ticket.
- `TBD` without owner and date.
- An outside link to "latest": pin a revision.

## Four docs that must be PROVEN

Setup steps, architecture diagrams, public docstrings and release notes are run or compared, not read: `quickstart-verify`, `doc-drift-scan`, `docstring-coverage`, `changelog-generate`; other claims, `/doc-refresh --audit`. How, and the CI gates: `.claude/templates/snippets/doc-principles-full.md`.
