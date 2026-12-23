---
description: Find what is still missing to finish the project, then plan the order to build it. Use for 'what is left to finish this', 'map the missing features so I can start', 'plan completion for the orders module', 'build the next phase' (--build), 'where am I' (--status). Writes a plan and no code unless --build. Not for what is WRONG in code that exists (/audit), a port from another codebase (/migrate), or one feature you already know (/do).
compatibility: Works in any repository. A README, PRD, ADRs or --goal tell it what the project should be; with none it reads the code alone and says its confidence is low. --build also needs a clean tree (or --allow-dirty) and green lint, types and tests.
kind: command
pack: orchestration
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task]
---

# /roadmap [<scope>] [--goal "<intent>"] [--build [<N>]] [--status]

Map what is **intended and not built** into one phased plan, `ai/roadmap/plan.md`. Only `--build` changes code: one phase, then stop.

| Call | Do |
|---|---|
| `/roadmap [<scope>]` | § 1–4. The scope is words or a path; none means the whole project |
| `--goal "<intent>"` | What *done* means, in the person's words. Each clause is stated intent, even when it changes a feature that works today: "storage must be selectable" makes local-only storage a gap |
| `--build [<N>]` | § 5: the next pending phase, or phase N. No plan yet: map first, then build Phase 1 |
| `--status` | Per phase: done, pending, blocked, and the next step, from the plan. No scan |
| `--refresh` | Map again and merge into the plan (a plain second run does too) |
| `--dry-run` | What `--build` would do; no edits |
| `--exclude=<areas>` | Leave these out of the map |
| `--no-table-stakes` | Skip detector 5 |
| `--allow-dirty` | `--build` on a tree with uncommitted changes |
| `--max-parallel=<N>` | Rows built at once (default 6 trivial, 3 standard, 1 heavy) |

## 1. Read, then ask the six questions

**First read the intent**: README, PRD, ADRs, `CLAUDE.md`, `ai/`, checklists, open issues, `--goal`. Write down every capability it
promises. **Then read the code freely** as someone who has to finish it, and write down everything half-built. About 60 source files or
fewer: read each one whole. Larger: list routes, pages, entities, jobs and settings first, then read each area; split areas,
never detectors, among at most 4 helpers.

**Then put all six questions to every area**, for what you did not see:

1. **Stub**: `TODO` / `FIXME` / `HACK`; a body that is empty, throws "not implemented" or returns a fixed value; mock data behind a real screen;
   commented-out code waiting to return; scaffolding never filled in.
2. **Dangling wire**: a route without a handler, or a handler without a route; a button, link or form that goes nowhere; a form with no
   endpoint; an entity you can create and not edit or delete; a setting read and never set; a flag nothing checks; a column or table
   nothing uses; an event nobody listens to; a job nobody schedules.
3. **Asymmetry**: set siblings side by side (list, detail, create, edit, delete, tests, validation, loading / empty / error,
   permission check, translations). What most have, the rest miss.
4. **Spec gap**: promised in the intent and absent, or present only in part. Check every clause, and cite it.
5. **Table stakes**: what this kind of project always needs. Sign-in without reset, refresh or sign-out; checkout without
   confirmation or refund; upload without a size or type limit. Mark it *inferred*; it ranks below stated intent.
6. **Dead end**: walk each journey from its entry to its end, as each role. A step with no next one, a screen with no backend, a
   record nobody can read or act on, a happy path with no failure path.

With the product pack installed, its `feature-surface-scan` skill joins routes, client calls, pages and links in one script; run it and
read its rows for detectors 1, 2 and 6, else search by hand.

**Try to refute each candidate before it becomes a row.** Search for the capability under another name, in a shared layer, a library, a
sibling service, a base class. Is the gap on purpose (an ADR, a comment, "out of scope")? Then it is not a row; list it as *left out on
purpose*. Built and wrong is a defect: one line under the map for `/audit` or `/fix-bug`, never a row.

## 2. Rows

One row per capability, duplicates joined. **No evidence, no row**: this is a map, not a wish list.

```
id        R-014
title     the missing capability, one line
domain    auth / orders / payments / shared / …
kind      stub | dangling | asymmetry | spec-gap | table-stakes | dead-end | goal
evidence  <file:line>, or <doc:section> (no code yet), or --goal "<clause>"
deps      ids that must be built first
size      trivial (one place) | standard (one feature slice) | heavy (cross-cutting, a new subsystem, a contract, security)
risk      contract-break / security / cross-cutting / data-loss, or none
status    pending | building | done | blocked
```

A design question ("protect downloads") is `heavy`, with `/refine-prompt` as its first step.

## 3. Phases

Foundations first (auth, data, shared), then each domain, finish last. A row's `deps` sit in its own phase or an earlier one. Each phase
ships and reverts alone. A dependency cycle is a finding: show it with its citations and ask where to cut.

## 4. The plan and what the person sees

```markdown
# Completion roadmap  (ai/roadmap/plan.md)

Scanned: <YYYY-MM-DD>
Scope:   whole project
Project: <PROJECT_KIND>

## Summary
- Missing capabilities: 34   (12 stub · 9 dangling · 6 asymmetry · 4 spec-gap · 2 table-stakes · 1 dead-end)
- Phases: 4
- Done: 0 / 34
- Blocked: 1 (cross-repo)

## Phase 1 — Foundations  (5 rows · 1 heavy)
| id    | title                    | kind         | size     | risk     | deps  | evidence          | status  |
|-------|--------------------------|--------------|----------|----------|-------|-------------------|---------|
| R-001 | session refresh endpoint | dangling     | standard | security | —     | auth/session.x:88 | pending |
| R-002 | password-reset flow      | table-stakes | heavy    | security | R-001 | auth/* (absent)   | pending |

## Phase 2 — Orders  (8 rows · depends on Phase 1)
```

It is the plan and the progress record. A later run **merges**: new gaps are added as `pending`, `done` rows stay,
rows that are now built become `done`, and a person's edits to order or wording are kept.

In the chat: the count by kind, one line per phase, every blocker and risk by id, what was left out, what was not read
([`coverage-ledger.md`](../templates/snippets/coverage-ledger.md): the four counts add up to the areas found), the plan's path, and
`Next: /roadmap --build`. With no stated intent, add `Spec confidence: low (no README, PRD or ADRs) — pass --goal`. Nothing missing: say so, with
what was read.

## 5. `--build`: one phase, then stop

1. **Before**: clean tree, lint, types and tests green; else stop with the one thing to fix. On the default branch, cut a branch first.
2. **Each row**, in `deps` order, independent ones together: as [`task.md`](task.md) § 4 builds a small or medium change. Test first, the
   least code, as its siblings do it, in every place the thing appears. A `heavy` row gets its own short plan, and
   the person's OK where `askPolicy.plan` is `approve`. One commit per row.
3. **Spec check, before a row is `done`.** A fresh read-only `Task` agent gets the row, its intent clause and its diff, never the builder's
   summary. It cites what is **missing** (back to the builder once; still missing → `blocked`, `spec check: <what>`), what is **extra**
   (removed, unless the row's change needs it), and any data loss, open permission or tenant leak.
4. **Phase gate**: every row is `done` with its tests green and its check passed, or `blocked` with one line of why. The rows
   the phase set out to close equal the rows reported.
5. **Stop at the boundary.** Never roll into the next phase, push, merge or run a migration on a shared database.

`ai/roadmap/final-report.md` and the chat both get this:

```
Phase 1 built

Rows done:           4 / 5 · 1 blocked (R-004: needs the provider's contract)
Commits:             4 (one per row)
Tests:               88/88 passing (4 new)
Spec check:          4/4 complete · 1 sent back once · 2 extra hunks removed

Not validated:       e2e suite (no staging env)
Risks:               R-002 touches sign-in — try it by hand
Revert:              git revert <first>..<last>

Phase gate:          PASSED, 1 row blocked — stopped at the boundary
Next: /roadmap --build   (Phase 2)
```

The three honesty lines are never left out. The report ends with `## Actionable next steps`
([`actionable-next-steps.md`](../templates/snippets/actionable-next-steps.md)): one runnable command per blocked or deferred row, `/audit <area>` for a
security or contract row before it ships, and `/learn-from-task`.

Map again after each phase.
