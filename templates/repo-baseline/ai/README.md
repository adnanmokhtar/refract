# ai/ — what this project knows

Which file to open for which task: `.claude/rules/read-codebase-deeply.md`. Only `_session-digest.md` loads every session.

- `status.md`, `stack.md`, `modules.md`, `conventions.md`, `architecture.md` — the present state, written from the code.
- `project-goals.md`, `users-and-personas.md`, `business-*.md`, `competitive-context.md`, `roadmap.md` — what the code cannot say; each claim carries its source.
- `business-rules.md` + `business-rules-history.md` — the rules the product applies today, and how they got there.
- `declared-idioms.md` — shared units `/setup-project` must always extract, however few their users.
- `core/` what the system is · `patterns/` how we write it · `decisions/` why (ADRs) · `runbooks/` what to do when · `runtime/` traps of this project · `failures/` tried and failed · `features/` one folder per thing built · `audits/` dated reports · `evals/` whether a rule works · `references/` outside this repo · `dynamic/` the working layer, promoted from there.
- Derived, never edited by hand: `_session-digest.md`, `_decision-index.md`, `_convention-cheatsheet.md`. Edit `status.md`, `decisions/` or `conventions.md`, then `/refresh-knowledge`.

## Rules

- `status.md` MUST have an `Updated:` line and a `## Recent Changes` section — the SessionStart hook reads it.
- **Every DERIVED knowledge file MUST record the commit it was derived from**, not only a date:
  `Updated: <YYYY-MM-DD> — derived against branch \`<branch>\`, HEAD \`<sha>\`.` This applies to
  `architecture.md`, `conventions.md`, `business-domain.md`, `_session-digest.md`,
  `_convention-cheatsheet.md` and `_decision-index.md`. A date cannot be checked; a SHA can. When the
  setup scripts are available, end the line with `extract@<8 hex>`, the extraction fingerprint
  (Refract's `_extraction-fingerprint.sh`): the setup audit then settles freshness by recomputing it
  instead of comparing file times, which a write that changes nothing still moves.
- One pattern file per concept.
- ADRs are append-only: a reversed decision gets a NEW ADR that supersedes the old one.
