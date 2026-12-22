---
description: Turn a one-line task into a full implementer-ready prompt with context, acceptance criteria, scope, and next-step command.
kind: command
pack: business
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash]
---

# /expand-task "<brief>" [--to-board]

Most "fix login bug" / "make orders faster" tickets are one line. This produces a structured prompt an implementer (or `/add-feature` / `/fix-bug`) can execute.

## The Premise (read this first, internalize, do not deviate)

**Existing specs are the truth.** This command produces a sibling artifact in the team's `specs/` shape — same sections, same terminology, same Given/When/Then phrasing, same in/out scope discipline, same Suggested-flow tail. The expansion is **structurally identical** to a hand-written spec; only the inputs change (one-liner vs full brief). Inventing a new shape because "this is just an expansion" defeats downstream tools (`/add-feature`, `/fix-bug`) that expect the canonical shape.

**The agent's job is exactly this:**
1. Read 1-2 sibling specs in `specs/` to lock the section list + terminology.
2. Mirror them: `Brief / What exists today / Rules / Goal / Context / Acceptance criteria / Scope (in) / Scope (out) / Edge cases / Affected modules / Estimated complexity / Suggested flow`. `Brief` and `What exists today` are always present, whatever the siblings have: the study produces them.
3. Cite the brief on every line — every claim ties back to a sentence in the original brief OR a clarification answer. No invented requirements.
4. Stakeholder-decision items stay flagged, never invented. "Should this support X?" → ask, do not guess.

**The agent does NOT:**
- Skip the sibling-spec read. Drift starts with "I'll just structure it my way for now."
- Run more than one clarification round. Multi-round = the brief was too vague; send it back.
- Fabricate `Affected modules`. Each path is grounded in `ai/modules.md` or actual file existence.
- Suggest more than one next command. Multiple = ambiguity at handoff = wrong thing built.
- Tag every criterion MVP. Force a real MVP/v2 split or push back on scope.

**Mechanical halt — sibling-shape parity (mandatory before Phase 4 generate):**

Before producing the expanded spec, the agent MUST:
- Name the 1-2 sibling specs it read (`specs/*.md` paths).
- Confirm the new spec will use the same section list + ordering as those siblings.
- Confirm Given/When/Then phrasing matches sibling AC style.
- Confirm `Affected modules` paths exist (grep `ai/modules.md` or filesystem) — fabricated paths halt the run.
- If no sibling specs exist, use the shape in step 2 above and say so in one line (`Shape: business-pack default (no sibling specs)`). Never halt for it.

A spec produced without sibling-shape parity is rejected; regenerate or halt.

## Phases applied

1, 2, 3, 4, 5, 7. Phase 6 (Validate) is light — this command produces a spec, not code; validation = "user confirms spec is right".

## When to use / NOT to use

- USE: owner / stakeholder dropped a one-liner in chat.
- USE: before opening a real ticket / starting work.
- USE: ahead of `/add-feature`, `/fix-bug`. For a larger idea that needs a full spec, use `/analyze-task` instead (sibling entry point, not a later step).
- USE: **cross-repo handoff** — a feature shipped in one repo (e.g. the API) and the sibling repo (e.g. the frontend) now needs its half. expand-task turns "do the frontend for this" into an implementer-ready prompt. See the handoff rule below.
- NOT: when the brief is already structured (acceptance criteria, scope, etc. already present).
- NOT: mid-implementation (`/learn-from-task` instead).

> **Cross-repo handoff rule (read when the brief points at work shipped in another repo).** Two anchors keep the handoff prompt grounded instead of invented:
> 1. **Run expand-task in the *target* repo** (the one that will do the work — e.g. the frontend repo), never the upstream repo. It mirrors the *target's* `CLAUDE.md` + sibling specs, not the upstream's.
> 2. **Anchor the brief to the upstream contract** — pass the upstream **Spec-ID** + the real endpoints / payload shapes, so the spec consumes the *shipped* contract rather than guessing it. e.g. `/expand-task "frontend for Spec-ID <id>: GET …/unread-count + POST …/read-all, live onMessage, badge + sound"`.
> If a cross-repo spec already carries the target's half (e.g. a `Part A (frontend)` section with a shared Spec-ID), skip expand-task — run `/add-feature specs/<file>` against that half directly.

## Phase 1 — Understand (the ask)

1. Take the brief input verbatim. Don't paraphrase yet.
2. **Study first, then ask once.** Run the Phase 3 study before asking anything; a question the code, the rules file or a precedent answers is not asked, and what is left passes the second reader first (`study-before-build.md` § 6 *Questions, in two stages*; `questions-check.py` exits 0). The questions that remain, together with the ones below, go out in ONE consolidated round (don't ping-pong):
   - User outcome: what does success LOOK like to the user?
   - Symptom or metric: a specific page, error code, latency number, support ticket?
   - Audience: all users / specific role / specific tenant / internal-only?
   - Priority + deadline: what blocks this from waiting until next sprint?
   - Constraints: anything off-limits (libraries, schema, copy)?
3. Identify scope boundaries: what's IN, what's explicitly OUT.
4. If the brief reveals an unanswerable question (depends on a stakeholder decision), surface it as an open question and don't proceed to the spec.

## Phase 2 — Organize (decompose the work)

- Decide whether the expanded spec is a bug, feature, refactor, spike, or ops task. Different downstream commands.
- Sketch the suggested flow (which slash command should run next; which agents).
- Decide if a doc artifact is wanted (`specs/<YYYYMMDD>-<slug>.md`) or inline-only.

## Phase 3 — Retrieve (read the right context)

ALWAYS (the universal pre-flight): see [`templates/snippets/phase-3-always-reads.md`](../../../snippets/phase-3-always-reads.md).

TASK-SPECIFIC — study what exists ([`study-before-build.md`](../../../snippets/study-before-build.md) § 1–5, § 2b included: what the thing is, the places it inherits, the walk):
- `ai/business-rules.md` for the area; the code the brief's nouns already have and the rule it applies today; a precedent to follow; every portal, role, list, export and API the same thing appears in; every action on the record (§ 2b); what already exists, counted (§ 4); conflicts and the brief's own gaps (§ 5). Each gap is an open question with options in the spec's `Edge cases`/open questions, asked now, never assumed.
- `ai/modules.md` to identify candidate affected modules.
- Recent `ai/dynamic/changelog.md` entries — has someone already started this?

## Phase 4 — Generate (produce the output)

Produce the full task prompt in this shape:

```markdown
## Task: <expanded title>

### Brief
<study-before-build.md § 6: problem, we will, steps, not changing, where, test it, questions>

### Requirement list
<study-before-build.md § 6 *The requirement list*, when the brief is spec-backed or reaches more
than one door or role: R<n> · <brief §> · <one rule × one door> · open>

### What exists today
<current behaviour · precedent · every place it applies · existing data · conflicts — with paths>

### Rules
<user-story.md: numbered "if …, then …" sentences, the added or changed ones marked *(new)*; only
when the task changes what a user may do or what the system decides — else drop the section>

### Goal
<one-sentence outcome>

### Context
<why now, grounded in code or business signal — no padding>

### Acceptance criteria
- Given <X>, when <Y>, then <Z>
- ...

### Scope (in)
- <concrete items>

### Scope (out)
- <explicit non-goals — anti-scope-creep>

### Edge cases
- <case> → <expected behavior>

### Affected modules
- <path or name>
- ...

### Estimated complexity
- S / M / L  — <one-line reason>

### Suggested flow
1. /analyze-module orders
2. /add-feature with the spec above
3. /pre-commit before opening PR
```

End with ONE suggested next command — the most likely tool for this task (`/add-feature`, `/fix-bug`, `/analyze-task`, `/enhance-ui`). If the spec was saved to `specs/`, cite the path so the builder consumes it directly (`Next: /add-feature specs/<YYYYMMDD>-<slug>.md`); if returned inline, `Next: /add-feature with the spec above`.

## Phase 5 — Update (persist changes to the knowledge base)

- Save to `specs/<YYYYMMDD>-<slug>.md` if the user asks for a doc — stamp a `Spec-ID: <slug>-<4char-hash>` header so `/add-feature specs/<file>` can consume it and backreference it in commits/PR (same contract as `/analyze-task`); otherwise return inline.
- If a stakeholder open-question was surfaced → append to `ai/dynamic/decisions-pending.md`.
- **`--to-board`** → runs after Phase 6, once the person has confirmed the spec, and only with no open question left: file the expanded task as one card through `/task`'s § *Add mode* steps 3–7 (the task in plain words, `## Acceptance Criteria`, the board's labels, source line — the brief never goes on the card; duplicates skipped; `addTo`, never a pick list; one confirmation). No brief or approval is posted on the card: it carries only questions, answers and test steps (`/task` § *Board comments*). After `study-before-build.md` § 0's `git check-ignore` line, it writes `ops-local/refine/<card-key>/brief.md` (status `approved` once confirmed, with `approved by <who> <date> (said OK)`; origin list left for `/task` to record) and `study.md` (and `requirements.md` when the task has a requirement list), then pushes them (`task-briefs.py push <card-key>`; its exit codes, the public-repository guard included, are `/task` § *Board comments*), so any machine reads the same brief.
- No `ai/status.md` entry yet (this is pre-work; wait for execution).

## Phase 6 — Validate (verify correctness)

- Acceptance criteria are Given/When/Then (testable, not vague).
- Scope (out) is non-empty if the area is broad — anti-scope-creep enforced.
- Affected modules grounded in actual paths (no fabricated module names).
- Suggested next command is exactly ONE — multiple = ambiguity at handoff.

## Phase 7 — Improve (feed the learning loop)

- If the user heavily edited the produced spec → run `/learn-from-task` and capture what was missing (extra acceptance criterion, missed edge case) → append to `ai/dynamic/feedback-learned.md`.
- If a recurring brief shape emerges (e.g., "make X faster" always becomes a perf-audit-then-fix flow) → after 3 occurrences, queue to `ai/dynamic/learned-patterns.md` as a possible expansion template.

## Output

```
Saved: specs/20260424-orders-performance.md   [Spec-ID: orders-performance-7f4a]

Task: Reduce GET /orders p95 latency below 200ms

Goal: List endpoint p95 < 200ms at current traffic levels.

Context: APM shows p95 = 820ms; correlates with order count growth (~5M rows).
N+1 in items hydration confirmed via /perf-audit on 2026-04-23.

Acceptance criteria:
  - Given a tenant with 1k orders, when calling GET /orders, then p95 < 200ms locally.
  - Given the same tenant, when running /perf-audit, then no N+1 reported.

Scope (in):
  - orders.repository.ts query rewrite
  - composite index migration on (tenant_id, created_at DESC)

Scope (out):
  - Caching (handled separately if perf still insufficient after fix)
  - UI changes

Edge cases:
  - Tenant with 0 orders — must return [] not 404.
  - Filter combinations — verify each still uses the new index.

Affected modules: <modules-root>/orders

Complexity: M  (migration + repo rewrite + perf re-test)

Next: /add-feature specs/20260424-orders-performance.md
```

## Failure modes

- Brief is too vague after one clarification round → say so and stop. Guessing produces wrong code.
- User insists on no clarification round on a vague brief → stop with the questions listed. A spec built on assumptions is not produced, and `--to-board` never files one.
- Stakeholder decision needed → don't proceed to spec; surface the open question.
- Brief contradicts existing roadmap (`ai/status.md` says we're in Phase 1, brief is Phase 3 work) → flag the scope creep before producing the spec.

## Hard rules

**Shared spec contract — stated once, in `/analyze-task`.** Testable Given/When/Then ACs, a non-empty `Out of scope`, no invented requirements, a real MVP/v2 split, and one next command are obligations of every spec this pack produces, whichever command wrote it. `/analyze-task` § Hard rules is their single home; this command inherits them rather than restating them, so the two cannot drift apart. What follows is only what is DIFFERENT about an expansion:

- **One clarification round, then commit or stop.** A second round means the brief was too vague to start — send it back. (`/analyze-task` gets an unbounded gate because it is producing a full spec; this command does not.)
- **Stakeholder-decision items flagged, not invented.** "Should this support X?" → ask, don't guess.
- **`Affected modules` are grounded, not guessed.** Every path is confirmed against `ai/modules.md` or the filesystem before it ships; a fabricated path sends the implementer to a file that does not exist.
- **Roadmap-aware.** A brief contradicting `ai/status.md`'s declared phase halts — surface the scope-creep concern before expanding it.
- **No padding.** "Ensure best practices", "follow good design" and their kin carry no information and dilute the criteria that do. Cut them.
- **No PII in the spec.** If the brief mentions specific user data, redact it in the published spec.

## Related

### Sibling commands in business pack
- `/analyze-task` — sibling command in business pack
- `/audit-business` — sibling command in business pack
