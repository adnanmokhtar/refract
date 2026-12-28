# ai/ — what this project knows

Which file to open for which task: `.claude/rules/read-codebase-deeply.md`. Only `_session-digest.md` loads every session.

- `status.md`, `stack.md`, `modules.md`, `conventions.md`, `architecture.md` — the present state, written from the code.
- `project-goals.md`, `users-and-personas.md`, `business-*.md`, `competitive-context.md`, `roadmap.md` — what the code cannot say; each claim carries its source.
- `business-rules.md` + `business-rules-history.md` — the rules the product applies today, and how they got there.
- `declared-idioms.md` — shared units `/setup-project` must always extract, however few their users.
- `core/` what the system is · `patterns/` how we write it · `decisions/` why (ADRs) · `runbooks/` what to do when · `runtime/` traps of this project · `failures/` tried and failed · `features/` one folder per thing built · `audits/` dated reports · `evals/` whether a rule works · `references/` outside this repo · `dynamic/` the working layer, promoted from there.
- `core/` still generic: `/setup-project` detected no business domain. Run `/setup-project --refresh` and name the domain in words.
- `patterns/`, `runbooks/`: one file each, from `_template.md`. Only the template there: the setup step that fills the folder has not run.
- `runbooks/` also holds the phase plans `/setup-project` writes (`phase-<N>-<slug>-plan.md`). Write a runbook after an incident, and BEFORE a high-stakes operation done rarely (a shard cutover, a vendor swap, an erasure request): rehearse it.
- `runtime/`: a critical entry also goes in `CLAUDE.md`. `failures/_index.md`: read it before planning work in an area you have not touched.
- `references/`: `models.md` and `tool-parity.md` stay as shipped. Add, one line each (`- **<name>** — <purpose> — <URL or absolute path>`): `siblings.md` (sibling projects of a workspace), `external-docs.md` (pinned vendor docs), a contract this repo consumes.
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
