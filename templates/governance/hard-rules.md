---
artifact: hard-rules
purpose: Always / Never rules of a setup run. A must or must-not violation makes the Phase 5 audit refuse "success"; should and should-not are warned and logged.
imported-by: commands/setup-project.md (orchestrator), every phase, /setup-project-health.
---

# Hard rules

Phases cite these by ID: never renumber, never reuse one.

- `must`, `must-not`: a violation and Phase 5 refuses to report success.
- `should`, `should-not`: warned, logged in `ai/_setup-history.md`; the user can override.

## Always

| ID | Rule | Severity | Phases |
|---|---|---|---|
| A01 | Plan BEFORE write; show the plan; wait for approval unless `--force-*` | must | 3, 4 |
| A02 | Real content. No placeholders in generated files (`<TODO>`, `<TBD>`, `<FILL ME>`, `<placeholder>`: any hit halts) | must | 4 |
| A03 | Write the knowledge for what is known now; defer what later phases might need | should | 4 |
| A04 | Respect existing user-authored content; never overwrite without confirm. Everything outside the managed markers is theirs | must | 4 |
| A05 | Save reusable outputs back to packs (`/learn-from-task`) | should | 6 |
| A06 | `ai/status.md` always has `Updated:` + `## Recent Changes` | must | 4, 6 |
| A07 | Opinionated: decide, and record it as an ADR | should | 3, 4 |
| A08 | Token-aware: terse output; heavy scans go to an Explore subagent | should | all |
| A09 | Always write `AGENTS.md` + `ai/references/models.md` (which model for which role) | must | 4 (4.8) |
| A10 | Respect each adapter's idempotency markers across re-runs | must | 4 (4.8) |
| A11 | COPY-mode tracks: copy packs verbatim with `cp`, no LLM rewrite. Output shorter than its source is a bug | must | 4 (4.2.b) |
| A12 | AUTHOR-mode tracks: only emit symbols and paths found in `.claude/_extracted-idioms.md` | must | 2.5, 4 (4.2-AUTHOR) |
| A13 | Run Phase 2.5 in every ENHANCE/REFRESH when ≥1 base class has ≥3 extenders; without it every track falls to COPY | must | 2 |
| A14 | Pack authoring: signal density over line count | should | 6 |
| A15 | Adapt to detected conventions; name the project's own helper, not the generic advice | must | 4 (4.6) |
| A16 | Map every new file to a defined home in `ai/modules.md` BEFORE writing | must | 4 |
| A17 | Boy Scout Rule only on lines the change touches (surgical wins, `precedence.md` A1). Drift elsewhere goes to `ai/dynamic/drift-log.md` | should | 4, 6 |
| A18 | Inject mandatory pre-flight in every generated agent | must | 4 (4.6) |
| A19 | Ship all five `repo-baseline` rules: `read-before-write`, `read-codebase-deeply`, `code-quality`, `think-simplify-surgical`, `engineering-baseline` | must | 4 (4.0.7, 5.1) |
| A20 | Backend track + async runtime → ship the parallel-IO rule, pattern and skill, anchored to the runtime's primitive. A sync-only stack skips | must | 4 (4.0) |
| A21 | Run setup-project's own independent sub-steps in parallel where allowed (below) | should | 2, 4 |
| A22 | REFINE deepens managed project blocks that are thin; never substitutes for CREATE/ENHANCE/REFRESH | must | 1, 4-DEEP |
| A23 | V1→V2 migration is first-class when detected (`migration_layout_detected`) or `--include=migration`: ledger, parity tooling, the project's own roots | should | 2 (16), 4 (4.6) |
| A24 | Every generated command follows the 7-phase canonical structure (`templates/canonical-command-template.md`); a phase left out is named | must | 4 |
| A25 | REFRESH order: backup → extract → re-detect → merge → regen → audit against the extract → cleanup. Any other order loses data | must | 0 |
| A26 | REFRESH preserves, word for word: ADRs, validated corrections, project intent | must | 0, 4 |
| A27 | Every pack source has `_version.json` + `CHANGELOG.md`; Phase 4.0 refuses one without | must | 4 (4.0) |
| A28 | Version stamps recorded per run in `codebase-profile.md` | must | 4 (4.0), 6 |
| A29 | Architectural agents read `ai/failures/_index.md` in pre-flight | must | 4 (4.6) |
| A30 | Failures are append-only; superseded entries change status, never deleted | must | 6 |
| A31 | JSON files are parsed in Phase 5.4, every mode. Schema validation is reported "skipped (not implemented)", never "passed" | must | 5 (5.4) |
| A32 | Health score appears in `ai/_session-digest.md` | must | 6 |
| A33 | Telemetry is local-only; no network; no PII; `.gitignore`d | must | 4, 6 |
| A34 | Factories per detected business domain, for entities in the code (with `--with-factories` OR a factory library) | should | 4 (4.4b) |
| A35 | Second-language opening in human-facing docs only; code, comments and names stay English | must | 4 |
| A36 | Wizard preview shows the real content that will be written, not placeholders | must | 3 (wizard mode) |

## Never

| ID | Rule | Severity | Phases |
|---|---|---|---|
| N01 | Overwrite `.env*` or lock files | must-not | 4 |
| N02 | Delete user-authored docs / agents / rules | must-not | 4 |
| N03 | Generate tooling for signals not present | must-not | 4 |
| N04 | Invent architecture that conflicts with existing code | must-not | 4 |
| N05 | Downgrade an existing setup (enhance = ADD, never SUBTRACT) | must-not | 4 |
| N06 | Bypass safety hooks (`--no-verify`, `rm -rf`) | must-not | all |
| N07 | Force-push, reset-hard, destructive git | must-not | all |
| N08 | Write tool configs the project isn't using | must-not | 4 (4.8) |
| N09 | Duplicate rule content across every tool config | must-not | 4 (4.8) |
| N10 | Thin-generate content when a pack source exists | must-not | 4 (4.2) |
| N11 | Pad pack templates to hit line targets | should-not | 6 (authoring) |
| N12 | Restate frontmatter `description` in the body | should-not | 4, 6 |
| N13 | Create redundant sections (Invariants + Rules + Anti-patterns…) | should-not | 4, 6 |
| N14 | Write "References" that duplicate "Pre-flight reading" | should-not | 4, 6 |
| N15 | Ship generic `ai/conventions.md` when a real codebase exists: fill it from the codebase profile | must-not | 4 |
| N16 | Skip the project-specific block at the top of generated rules | must-not | 4 (4.6) |
| N17 | REFRESH without backup unless `--no-backup` AND confirmed | must-not | 0 |
| N18 | REFRESH without reading the existing setup first, however rushed | must-not | 0 |
| N19 | REFRESH that drops ADRs: one in the backup and missing after is a halt | must-not | 0, 5 |
| N20 | Auto-delete the REFRESH backup directory, even after success | must-not | 0, 5 |

## What runs in parallel (A21)

Phase 2.5 base-class extraction (≤6 at once), 4.2 per track, 4.4 per signal, 4.4b per domain, 4.8 per adapter. In sequence, always: Phase 0
backup → extract → re-detect, Phase 4.1 baseline, Phase 5 audit.

## When to ask

One consolidated question, in Phase 3, never in pieces:

- shape unclear (single / mono / workspace);
- domain unclear (the prompt says "AI" and names no provider);
- the existing `CLAUDE.md` contradicts the new prompt;
- the set of tool adapters is unclear.

Anything else: take the opinionated default and record it as an ADR.
