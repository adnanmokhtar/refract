---
artifact: appendices
purpose: Appendix A (signal detection), B (relevance filter), C (merge rules), D (profile headings), F (words). Opened on demand.
imported-by: commands/setup-project.md (orchestrator). Cold, opened only where a phase names a section.
---

# Appendices

Which other tools exist and what each can hold: `templates/tool-adapters/_registry.md`, then that tool's `adapter.md`.

## Appendix A — Detection commands

```bash
~/.claude/scripts/detect-signals.sh "$TARGET_REPO"
```

It writes `.claude/_detected-signals.md`: frameworks, databases, queues, CI, containers and the technical signals. The preflight runs it. Read its file, and do not grep for the same things by hand.

A pack that needs a new trigger gets it in that script, and its name in `templates/packs/_trigger-vocabulary.md`.

## Appendix B — Relevance filter

A thing is installed only when its evidence is in the repo. Useful in general is not evidence.

| Thing | Applies when |
|---|---|
| Track | Its row in `templates/packs/_registry.md` matches. The always-applied ones are named there |
| Framework reference (`nestjs.md`, `postgres.md`) | That framework is in the manifest or the config |
| Pattern | Its track applies |
| Technical signal | Its row in `templates/domains/_registry.md` matches |
| Business domain | 3 or more signals in `templates/business-domains/_registry.md` |

- A track that does not apply brings nothing: no agent, no rule, no pattern.
- "Always" is the ceiling. A track that the profile marks not applicable is skipped, and is not a gap.
- `--include=<key>` adds one by hand.
- The plan lists what was left out, with the reason, so that the person can object.

## Appendix C — Merge decision matrix

**Same name in the repo and in the pack.** `study-existing.sh` gives the row and `apply-study-decisions.sh` acts on it. Equal files need nothing. Any difference is `MERGE`: a three-way merge from the version the file came from. No such version: `DEFER`, and you decide it by hand (`templates/snippets/setup-project-full.md` § Study rows).

**Size decides nothing.** A longer file is not deeper and a shorter one is not older.

**Another name, the same job.** The one that knows the stack wins. An agent whose `description:` names the framework or the engine keeps the job, and the general pack agent is not added: a `nestjs-architect` instead of `api-architect`, a `vue-reviewer` instead of `ui-reviewer`, a `<engine>-specialist` instead of `query-optimizer`, a `k8s-architect` instead of an infrastructure one. Say so in the plan.

**Never overwritten:**

- a rule that names this project's own classes: the pack's rule goes beside it under its own name;
- a pattern the team wrote: the same;
- the agents a team's command calls, when that command is merged: its calls stay.

**Skills.** `<name>/SKILL.md` and `<name>.md` are one skill. Two shapes of one name: `apply-study-decisions.sh "$TARGET_REPO" --migrate-skill-shape --apply`, or `--resolve-shape-conflicts` when their content differs. Both keep the loser in the backup.

## Appendix D — Codebase profile shape

`.claude/codebase-profile.md`. What each field holds: `templates/phases/phase-2-profile.md` § Profile content. These headings are read by scripts, so keep the spelling:

```markdown
# Codebase Profile
Generated: <YYYY-MM-DD>
Source: scan of <path> (<N> files)

## Architecture
## Base classes
## Naming
## Aliases
## Testing
## Data access
## Error handling
## Observability
## Auth
## i18n
## Domain glossary
## Anti-patterns present
## Phase
```

- `Architecture`, `Naming`, `Testing`, `Data access` and `Error handling` are required. `apply-anchors.sh` exits 3 when it finds none of them.
- `Observability`, `Auth`, `i18n` and one for the screens (`Web`, `Frontend`, `UI`, `Components` or `Screens`) are used when they are there and have content.
- Empty is an answer: "none found". A made-up class is a fault that every installed file will repeat.

## Appendix F — Glossary

| Word | Means |
|---|---|
| Track | One discipline: backend, security, testing. The list: `templates/packs/_registry.md` |
| Pack | The folder of a track: its agents, commands, skills, rules, patterns, references |
| Technical signal | A technical concern the code shows: tenancy, payment, webhook. The list: `templates/domains/_registry.md` |
| Business domain | What kind of product it is: a shop, a school. The list: `templates/business-domains/_registry.md` |
| Adapter | What writes the files of one other AI tool |
| Profile | `.claude/codebase-profile.md`, what Phase 2 found |
| Anchor, project block | The part of an installed file that says where its topic lives in this repo |
| Extraction | The `.claude/_extracted-*.md` files, each fact with its proof |
| Ledger | `.claude/_refresh-decisions.md`: study rows not applied, with the reason |
| Drift | The code and the written convention disagree |
| Promotion | A note in `ai/dynamic/` becomes a rule, a pattern or a decision (`templates/phases/phase-6-learn.md`) |
| Member | One project inside a workspace |

Marks on a claim: `phase-2-profile.md` § Provenance discipline.
