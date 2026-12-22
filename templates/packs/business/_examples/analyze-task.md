---
description: Turn a rough business idea into structured requirements, user stories, and an implementation spec.
---

# /analyze-task "<idea>"

Build command for the spec layer (not code yet). Two-pass: business spec → confirmation → technical spec. All 7 phases apply with a hard pause between Phase 4a and 4b.

## The Premise (read this first, internalize, do not deviate)

**Existing specs are the truth.** The repo's `specs/` folder is the canon of how this team writes a spec — section names, terminology, stakeholder fields, acceptance-criteria phrasing, scope-tag format (MVP/v2), risk + rollout shape. A new spec is a **sibling**, not a new style. Inventing sections / renaming `Acceptance criteria` to `Behavior` / dropping `Out of scope` because the brief is small — these are drift, not improvement.

Read 2-3 recent specs in `specs/` before drafting; mirror their section list, ordering, terminology and MVP/v2 tagging; diverge only where the new task's domain genuinely demands it, and document the divergence in 1 line at the top. Use the team's own vocabulary — if specs say "tenant" never write "workspace".

**The agent does NOT** invent sections no sibling spec has · drop required sections because the brief is short · skip the confirmation gate between 4a and 4b (exception: `--decisions` supplied up front, where the round is already complete) · tag every criterion `MVP` · substitute its own assumptions for stakeholder answers · add a second home for confirmed answers (`Gate answers`, `Confirmed decisions`, …) — answers live in `Resolved decisions` only.

**Mechanical halt — sibling-shape parity (mandatory before the Phase 4a draft):** before dispatching `business-analyst`, list the 2-3 sibling specs read (`specs/*.md` paths), name the section list they share, and confirm the new spec uses that exact list in that order. **If no sibling specs exist — HALT.** Ask the user to confirm the spec template; do not invent one from training data. Section renaming or invention without a sibling precedent is rejected and the spec is regenerated mirroring siblings.

## When to use / NOT to use
- USE: owner / stakeholder gave a one-liner that needs unpacking before code.
- USE: sibling of `/expand-task` — reach for `/analyze-task` when an idea needs a full business + technical spec; reach for `/expand-task` when a one-liner just needs an implementer-ready prompt. Neither consumes the other.
- NOT: when a spec already exists in `specs/` or a tracker ticket — use that.
- NOT: for trivial single-file changes — over-process for under-scope.

## Phase 1 — Understand
- Take rough input as quoted string argument.
- Confirm: is this a real ambiguous brief, or already specified elsewhere? Search `specs/` first.

## Phase 2 — Organize
- Decide the two passes:
  - 4a Business spec → user confirmation gate.
  - 4b Technical spec (only after confirmation).
- Identify which agents to dispatch: `business-analyst` for 4a, defer technical agent until after the gate.

## Phase 3 — Retrieve

ALWAYS (universal pre-flight):
- `CLAUDE.md` — stack, conventions, persona, decision boundaries.
- `.claude/codebase-profile.md` — every detected fact about this project.
- `ai/conventions.md` — auto-detected naming + style.
- `ai/business-domain.md` — kind of product + canonical entities.
- `ai/project-goals.md` — mission + KPIs + anti-goals.
- `ai/dynamic/feedback-learned.md` — corrections from prior sessions.
- `ai/status.md` — current phase + in-flight work + recent changes.

Spec-specific:
- `ai/decisions/` — recent ADRs (don't redesign around an active constraint).
- `specs/` — search for related drafts.
- `ai/architecture.md` — boundary the spec must respect.

## Phase 4 — Generate (two passes with confirmation gate)

**4a — Business spec (then PAUSE):**
- Dispatch `business-analyst` with input + `ai/business-domain.md` + recent ADRs.
  - **Missing-agent fallback:** if `business-analyst` is not installed, produce the 4a spec inline against the business-pack spec checklist — never skip the structured pass. Note `inline:business-analyst`.
- Agent produces:
  - Problem statement (one sentence).
  - Rules (`user-story.md`), before any story: one plain "if …, then …" sentence each, numbered, grouped by the moment they apply, the added or changed ones marked *(new)*; then the cases, each with names and numbers.
  - User stories (`As <role>, I want <action>, so that <outcome>`).
  - Acceptance criteria per story (`Given/When/Then`), each naming the rule it checks.
  - Out of scope (explicit non-goals).
  - Open questions (assumptions to confirm with stakeholder).
- **INSUFFICIENT-BRIEF halt:** if open questions outnumber stories, OR who/what/why/success-metric is unanswerable → HALT with status `INSUFFICIENT BRIEF`; do not guess.
- Save draft to `specs/<YYYYMMDD>-<slug>.md` with a `Spec-ID: <slug>-<4char-hash>` header line (stable; cited by `/add-feature`, PRs, commits).
- Print draft + open questions. **STOP. Wait for user to confirm or amend.**

**4b — Technical spec (after confirmation):**

> **Resume (4a → 4b):** reply in-session, or re-run `/analyze-task --resume specs/<…>.md` — skip 4a, **fold answers into the existing `Resolved decisions` (no new section), reconcile `Open questions`, flip Status → COMPLETE**, append 4b only (idempotent; never regenerate 4a or change the `Spec-ID`). `--decisions <plan-file>` supplies answers up front (e.g. a Plan Mode plan) → 4a+4b in one pass, no gate.
> **Section-shape rule:** mirror sibling specs; add a section below only when its signal applies — NFR/SLO, authorization, observability are strongly recommended for any non-trivial feature.

- Append to the same file:
  - **Traceability table** (required): Story | AC-ID (G/W/T) | Test-plan item | Affected module(s).
  - Affected modules (file paths).
  - DB changes (tables / columns / indexes / migrations) → relations / FKs / constraints / retention.
  - API surface (new/changed endpoints with method + path).
  - Authorization & data sensitivity (who-can-do-what per endpoint; PII / data-classification of new fields).
  - Non-functional requirements & SLOs; Error & edge-case behavior; Observability (log/measure/trace + redaction).
  - Rollout & migration: feature-flag, expand→migrate→contract + backward-compat, rollback path, backfill.
  - Dependencies & sequencing; Test plan (unit / integration / e2e); Success metrics (traceable to `ai/project-goals.md`); Sizing signal (trivial/standard/heavy → feeds /add-feature tier).
- Tag each criterion `MVP` or `v2` for scope discipline.

## Phase 5 — Update
- `specs/<YYYYMMDD>-<slug>.md` — created (and appended after gate).
- `ai/dynamic/changelog.md` — one-line: `spec drafted: <slug>`.
- `ai/status.md` — `## Recent Changes` bullet if spec is non-trivial.

## Phase 6 — Validate

Every story carries ≥1 Given/When/Then criterion before this gate runs. Then run the checks **in order** — the first four HALT, the rest re-emit:

| # | Check (run it) | On failure |
|---|---|---|
| 1 | Every rule is named by ≥1 AC and every AC names a rule; every AC-ID appears in exactly one test-plan row AND ≥1 affected module; every affected module appears in ≥1 AC row | **HALT** — traceability open (an orphan AC constrains nothing; a module with no AC was fabricated) |
| 2 | Grep every `Then` clause for `works` / `good` / `fast` / `properly` / `gracefully` with no adjacent number or observable | **HALT** — vague AC; rewrite with a threshold or move to `Open questions` |
| 3 | Every story that takes input, mutates state, or calls out has ≥1 negative-path AC | **HALT** — error-path floor unmet (unless the story is declared read-only with no failure modes) |
| 4 | Count open questions vs drafted stories; check who / what / why / success-metric each answerable | **HALT** — `INSUFFICIENT BRIEF`; do not ship a guessed spec as complete |
| 5 | Exactly one section holds confirmed answers, named `Resolved decisions`; no answered question still phrased as open | re-fold and re-emit (a second answers section is sibling-shape drift) |
| 6 | Every criterion carries `MVP` or `v2`; `Out of scope` non-empty | re-emit with a real split / a real boundary |
| 7 | Story count ≤ ~5-7, one bounded context, no independently-shippable halves mixed | flag `EPIC: consider splitting` into `<slug>-1` / `<slug>-2` with a dependency note |
| 8 | Cross-check against active ADRs in `ai/decisions/` | surface the conflict in the spec; never quietly redesign around it |

## Phase 7 — Improve
- `/learn-from-task` — capture clarification patterns (which ambiguities recur).
- If 3+ specs share a theme → queue ADR proposal: domain primitive (e.g. "every export needs async + permission gate").
- Open questions left unresolved → append to `ai/dynamic/decisions-pending.md`.

## Output format
```
## /analyze-task — <slug>   [Spec-ID: <slug>-<4char-hash>]

Phase 1 (Understand): brief = <input>; not in specs/ or tracker
Phase 3 (Retrieved): N ADRs scanned; business-domain consulted
Phase 4a (Generated): business spec at specs/<date>-<slug>.md
   Open questions (confirm before 4b):
     - Export to CSV only or also XLSX?
     - Async via job queue or sync if < N rows?
     - Permission: tenant admin only, or any user with orders.read?
Phase 4b (Generated, after confirmation): technical spec appended; traceability table complete
Phase 5 (Updated): spec file, changelog, status.md
Phase 6 (Validated): every story has G/W/T; traceability closed (AC↔test↔module); no vague AC;
   error-path floor met; out-of-scope listed; no ADR conflict; epic-split checked
Phase 7 (Improved): decisions-pending updated; patterns queued

Next: /add-feature specs/<date>-<slug>.md  (add --plan to plan-only)

Status: AWAITING CONFIRMATION (gate between 4a + 4b) | INSUFFICIENT BRIEF | EPIC (split suggested) | COMPLETE (gate passed, or one-pass via --decisions)
```

## Failure modes
- Skipping the confirmation gate → wrong code; the whole point of this command is the clarification round.
- "It should just work" / "make it good" → incomplete brief; push back, don't guess.
- Writing technical spec on a moving target → useless; gate is non-negotiable.
- Spec contradicts active ADR → surface, don't quietly redesign around it.
- All criteria tagged MVP → scope discipline broken; force MVP/v2 split.
- Drafting on a thin brief → ship `INSUFFICIENT BRIEF` instead of guessing.
- AC with no test/module, or module with no AC → broken traceability; HALT.
- Unquantified ACs ("works", "fast") → untestable; vague-AC detector rejects.
- Mutation/external-call story with only happy-path ACs → error-path floor unmet.
- Resume/`--decisions` adds a new `Gate answers` section instead of folding into `Resolved decisions` → sibling-shape drift; decisions get one home, not three.
- Oversized multi-context spec → flag `EPIC`, propose sibling specs.

## Hard rules

- **Two-pass with mandatory PAUSE between 4a and 4b.** Confirmation gate is non-negotiable. Skipping it produces wrong code.
- **Every user story has Given/When/Then acceptance criteria.** Vague AC = vague tests = missed bugs.
- **Out-of-scope section non-empty.** Without explicit anti-scope, scope creep guaranteed.
- **MVP / v2 tagging on every criterion.** Don't ship "everything is MVP" specs.
- **No invented requirements.** Every spec line traces back to brief or stakeholder answer.
- **ADR-aware.** Spec that conflicts with an active ADR halts; surface the conflict, don't redesign around it.
- **One spec at a time.** Don't expand a brief that already has a spec — point at the existing spec.
- **Traceability is mandatory.** Every AC maps to exactly one test-plan item + ≥1 module; every module traces to ≥1 AC. No orphan ACs, no fabricated modules.
- **Insufficient brief halts.** If the brief can't answer who / what / why / success-metric, or open questions outnumber stories, ship `INSUFFICIENT BRIEF` — never guess to fill the spec.
- **Observable ACs only.** Every `Then` asserts a measurable outcome; mutation / external-call stories carry ≥1 negative-path AC.
- **Stable Spec-ID.** Each spec gets a `Spec-ID` at creation; it never changes (including across `--resume`) and is cited by `/add-feature`, PRs, and commits.
- **Epic discipline.** Specs over ~5-7 stories or >1 bounded context split into sibling specs with a dependency note — never one oversized spec.
