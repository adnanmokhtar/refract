---
phase: 4
sub-phase: "4-templates"
name: generated-output-templates
purpose: Steps 4.5 to 4.7b and the shapes they write, CLAUDE.md first.
imported-by: templates/phases/phase-4-apply.md, phase-4.2-apply.md
---

# 4.5 to 4.7b: agents, anchors, knowledge

## Regulatory stub

4.4b.1 appends this when a regime has no overlay. Replace `__REGIME__`, and `__SCOPE__` with the data it covers (PII, payments, clinical data). No `__…__` may stay in the file: the leak scan fails on it.

```markdown
## __REGIME__: research needed

> The project declared __REGIME__. No overlay exists yet.
> To write: jurisdiction and scope, where data may live, consent, audit retention, breach deadlines, required integrations, what passes the generic list and fails here.
> Until then a person who knows __REGIME__ reviews every change that touches __SCOPE__.
```

Each declared regime has a section in `ai/business-compliance.md`, an overlay or this stub. Missing: **HALT**.

## 4.5 Write a missing agent

Only for a strong signal with no pack or domain agent.

1. Write it in the shape of the closest pack agent: its contract, the least `tools:` it needs (a reviewer or designer has no Edit), `model:` like its sibling.
2. Lead with the project's own paths and classes.
3. It installs in `.claude/agents/`. Name it in the report as generated, so a person can move it into the pack. Never write into `~/.claude/templates/` from a project's run.

## 4.6 Fit to this project

Run `apply-anchors.sh`, then `check-installed-refs.py` (STEP ZERO). `templates/rule-7-phase-4-6-file-adaptation.md` says which files then need a hand; most need none. For those, the skill `apply-pack-adaptation` (`~/.claude/templates/packs/learning/skills/apply-pack-adaptation/SKILL.md`) has the how: block shapes, `[EXTRACTION-WEAK]`, sampled claims. Write `.claude/_phase-4-6-decisions.md`.

Where facts belong: names on top of each rule and in `ai/conventions.md`; base-class paths in agents and rules; the test framework in the testing rule; error, auth, i18n and folder layout in the rule for each.

Every agent needs a pre-flight and a check (A18):

- A pack agent has both: `reads:` in its contract and its own steps. Do not add a second list.
- An agent that designs or reviews architecture also reads `ai/failures/_index.md` (A29).
- An agent without them gets:

```markdown
## Pre-flight
1. `ai/_session-digest.md`, then `ai/_convention-cheatsheet.md` for code, `ai/business-domain.md` for a feature, `ai/_decision-index.md` for a design, `ai/runtime/context.md` for a bug.
2. The file you will change, one or two siblings, and who calls it. Name its inputs, outputs and dependencies before you edit.
3. A new file has a home in `ai/modules.md`. None fits: plan the module first.
The task contradicts what you read: stop and ask.

## Verification
Run and show: <lint> · <typecheck> · <tests of the touched module>. A screen: a screenshot. An endpoint: call it and compare with its contract. A query: its plan. A failure is reported, never hidden.
```

with this repo's real commands.

## 4.6b What only this project knows

Run the skill `extract-field-facts` (`~/.claude/templates/packs/learning/skills/extract-field-facts/SKILL.md`), in every mode: one helper per field, side by side, within `--max-subagents`. The shipped pages are general on purpose; this is where money, data, access or screens get what is true **here**, and it is the part of a reader's page that finds this project's faults.

- A page exists: check its names against the code and add what new fixes teach. Never write it over.
- Under 30 commits and no written rules: no page, and one line in the report. `/fix-bug` and `/learn-from-task` start it later.
- Its questions for the person join the run's one round of questions.

## 4.7 Knowledge base

A file is a **stub** when it is missing, equal to its copy in `templates/repo-baseline/ai/`, or still has one of `<src/path`, `<e.g.,`, `<YYYY-MM-DD>`, `<detected`, `<EntityA>`, `<DetectedBase>` (a bare `<name>` is fine).

- Stub: fill it, in every mode.
- Anything else is the team's: leave it. `ai/status.md` gets a dated `Recent Changes` line.

Facts come from the first of these that exists: `.claude/_extracted-codebase.md`, `.claude/_codebase-scan.md`, `.claude/codebase-profile.md`. **None: HALT**, extraction never ran. Never take a class, path or library name from another project. No code yet: `_TBD — populate as code is written_`.

| File | Fill with |
|---|---|
| `ai/conventions.md` | `ai/conventions.md` MUST be auto-populated: real names, paths and counts under the headings the baseline ships. Leave out what this project does not use. One row per member in a monorepo or workspace |
| `ai/_convention-cheatsheet.md` | Its top 20 rules, at most 80 lines |
| `ai/architecture.md`, `ai/stack.md`, `ai/modules.md`, `ai/status.md` | Real layers, versions, modules, state. `stack.md` links `ai/runtime/dependencies-with-traps.md` at its env part |
| `ai/_session-digest.md`, `ai/_decision-index.md` | From the files above |
| `ai/core/invariants.md` | From `_refine-extract.md` § Domain entities, else the data model. Keep a generic invariant only when the code shows it, with the file. Remove the rest: a false one is worse than none |
| `ai/runtime/domain-anti-patterns.md` | From the business domain (4.4b) |
| `ai/runtime/dependencies-with-traps.md` | Each variable in `.env.example`: required or not, default, what breaks without it. Leave `Trap:` empty |
| A file whose second line is `<!-- refract:registry` (`ai/runtime/context.md`, `ai/dynamic/*`, `ai/business-rules.md`, …) | **Nothing.** People fill it as they learn. The audit accepts it empty |
| `ai/references/models.md` | From the baseline |

CREATE also writes `ai/patterns/project-structure.md` with 1 to 3 patterns, `ai/runbooks/phase-1-mvp-plan.md` for this domain's main flow, and 2 to 4 ADRs. Real content only.

### CLAUDE.md

At most 200 lines, or the audit fails. The team's `CLAUDE.md` stays; add only missing sections. The baseline's own is a stub: this shape replaces it.

```markdown
# <Project>: project rules

This is a `<domain>` product. **Mission**: <one line>. **Primary user**: <persona>. **Stage**: <stage>.

You are the principal engineer here: decide and give the reason, say when an idea is bad and what is better, think six months ahead, check your own work.

## Stack and conventions
<stack> · files <pattern> · classes and suffixes <pattern> · base classes <name at path> · tests <where, framework> · auth <…> · logger <…> · i18n <…>. All of it: `ai/conventions.md`.

## Before you change code
- Read the file, and one of the same type nearby. Match it. This beats taste.
- A shared file: `python3 ~/.claude/scripts/build-graph.py --corpus=project --repo=. --who-breaks <path>`. No answer means no link was found, not that it is safe.
- The task contradicts what you read: stop and ask.

## Decide or ask
- Decide: code that follows a pattern here, tests for your change, names, format of the file you edit.
- Ask first: a new dependency, a new layer or pattern, a migration, more than 10 files, more than one repo of a workspace, an accepted ADR.
- A rule broken in old code: note it in `ai/dynamic/drift-log.md`, do not fix it silently. It blocks you: say so.

## Where things live
@ai/_session-digest.md
- Code: `ai/_convention-cheatsheet.md`. A feature: `ai/business-domain.md`, `ai/business-flows.md`, `ai/users-and-personas.md`, `ai/project-goals.md`. A design: `ai/_decision-index.md`. A bug: `ai/runtime/context.md`, `ai/patterns/`. A review: `ai/conventions.md`, `.claude/rules/`.
- Traps: `ai/runtime/dependencies-with-traps.md`, `ai/runtime/domain-anti-patterns.md`. Corrections: `ai/dynamic/feedback-learned.md`.
- One file at a time, when needed: `ai/patterns/`, `ai/decisions/`, `ai/runbooks/`, `ai/audits/`.
```

Keep the `@.claude/rules/…` lines of the baseline file, once: `wire-rule-imports.sh` does not list them again.

## 4.7b Project-context files

From `.claude/_extracted-business.md`. **Ask nothing here**: an open point is `_UNKNOWN_` already.

| File | From | Holds |
|---|---|---|
| `ai/project-goals.md` | Mission, KPIs, Constraints, Anti-goals | the mission, three measures with targets, what it will not be |
| `ai/users-and-personas.md` | Target users | 1 to 3 people: job, needs, frustrations, why this product |
| `ai/business-model.md` | Business model | how money comes in, price, cost |
| `ai/competitive-context.md` | Competitive context | 1 to 3 alternatives, why this one, what not to copy |
| `ai/roadmap.md` | Maturity stage | the next phases, a paragraph each |

- Not answered: `_UNKNOWN — fill in when decided_`. Never invent. Nothing else is built on an `_UNKNOWN_`; list it in the report.
- A file the team wrote: leave it, add one line for what changed.
