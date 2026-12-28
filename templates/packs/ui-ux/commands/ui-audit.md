---
description: "Goes through every page and makes the design better with nobody steering: renders and scores each view, rebuilds what is below the bar, proves it by picture, one commit per surface. Not read-only (/design-review, /ui-crawl) or in stages (/ui-sweep)."
kind: command
pack: ui-ux
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task, Skill]
---

# /ui-audit [<scope>]

**It holds a bar, not a fault list.** A page with no fault can still be poor, so every view is scored **from its picture**, and one below the bar gets work even with no fault found.

**Arguments:** `--scope=<path>` (shared components are never narrowed) · `--plan` (read-only, plan in `.claude/plans/`; [`plan-flag.md`](../../../snippets/plan-flag.md)) · `--reimagine` · `--tier=<V0|V1|V2|V3>` · `--first-run` (5 routes per detector) · `--max-parallel=<N>` (5) · `--re-scan`. Full map: [`ui-sweep.md § The ui-ux command map`](ui-sweep.md).

## The boundary with /audit

A finding belongs to the one who can prove the fix. Proof is a new picture (rendered access, interaction, layout, tokens, states, composition, language): this command. Proof is a test, a profile or a benchmark (component structure, state, bundle, speed, missing translations): `/audit`. Neither can prove it: a `Live, unreviewed` row. Run `/audit` first.

## It decides, instead of asking

- Source is always the project's own system. Approval is git: one commit per surface or verb.
- Variants: the Direction rubric (`creative-director`) picks. A tie goes to the one nearer today's look. All scores are printed.
- Is the language wrong? [`redesign.md § Phase 1`](redesign.md).

**It halts for:** 1. a blocked picture (sign-in page, blank shell); 2. no token source (`/setup-project --refine`, or `/polish`); 3. a working tree that is not clean, or red CI; 4. a fix that is found again after it was applied; 5. `--reimagine` on a multi-theme app (`/add-theme-variant`); 6. **a verdict with nothing behind it:** every view needs a stored picture and a scorecard under `ai/ui-audit/`. No such folder means the run did not happen, and the report says so.

## Phase 0: scope

Tokens and wrappers from `.claude/_extracted-idioms.md`, each shared component's users from `.claude/_graph.json` (else a search, and say the count is an estimate).

Read `ai/design/direction.md`: register, density, shape, depth, motion, what this product does not do, and `## Rejected`. Missing: do not invent it; lenses that turn on intent are `NOT RUN`. Resolve the product context (`design-score` `references/views-and-context.md`).

## Phase 1: look

1. `/ui-crawl` on the routes: three widths, dark, right-to-left, axe, every tab, dialog and menu opened.
2. The eight detectors of [`/ui-sweep`](ui-sweep.md), on the pictures. Library controls and charts do not follow tokens: judge both from the picture.
3. Per view, a verdict: `finish` (V3), `compose` (V2) or `language` (Phase 3, only when most views say so; print the count).

## Phase 1.5: score every view

The unit is the **view**, not the route: six tabs are six views. Shared components in their hard states come first (same reference file).

`design-score` grades each from its picture, into `ai/ui-audit/scores/<route>/<view>.md`. **Below bar:** any `✗`, more than two `Δ`, or one component `below-bar`. `ui-designer` then says what to change, on which element, with which token. A score built only from numbers is `RESCORE-REQUIRED`.

## Phase 2: rank, and count what nobody looked at

`ai/ui-audit/plan.md`, ranked by user impact × reach × cost; a rendered proof beats a guess from source. Each row: id, axis, surface, `file:line`, verb or `redesign`, picture, tier. A below-bar view is a row by itself. The plan opens with the ledger:

```
## Cell ledger — 34 routes → 61 views × 9 axes = 549 cells
Views scored 61/61 · Reviewed 457 · N/A 61 (each with a reason) · Live, unreviewed 31 (each named) · Blocked 0
```

The counts add up. `Live, unreviewed` and `Blocked` are never folded into `N/A`.

## Phase 3: direction (only for `language`)

`creative-director` gives three directions; render and score them; the winner goes to `design-system-architect` as tokens. `--evolve` unless `--reimagine` was given.

## Phases 4 to 7: fix

| Tier | What | How |
|---|---|---|
| **V0** foundation | `consolidate-tokens`, `extract-token`, `unify-component`, `extract-pattern`, `normalize-surface`; library controls and charts | one commit per verb; every affected route rendered again |
| **V1** experience | contrast, focus ring, target size, affordance, empty, loading and error states | each axe violation closes with axe run again on that route |
| **V2** composition | `compose` views, **below-bar views**, or all after Phase 3 | `/redesign` and its loop, one commit per surface; it must beat its own diagnosis or is reverted and marked `halted` |
| **V3** finish | hierarchy, type, rhythm, density, icons, motion, main action | parallel, one surface each |

- **Fix it where it lives.** A wrong value everywhere is a **token** fix; one use that needs a declared option is a **wrapper variant**; only a meant difference is a **leaf**, with its reason. State how many views a token or wrapper change reaches; apply it once and take it out of the other views' lists.
- **Two shared components doing one job,** each with two or more users: `/unify-surfaces <type>`, after tokens, before V2. Not when one is only raw markup (`unify-component`), nor when the project names both on purpose; unclear means a `Live, unreviewed` row.

## Phase 8: verify

- Every touched route rendered again at three widths, dark and right-to-left. Metrics improve, axe is clean, tests are green. A route you never touched that changed is a regression.
- Keep the pair: `ai/design/reference/pairs/<surface>-<date>.{before,after}.png` with a note of what moved and why; reverted ones under `rejected/`.
- **Above the page:** replay each main flow and judge the steps between screens; then all views together: does it read as one product? Those findings go to the next V0. With fewer than two comparable views: `NOT RUN`.

## Phase 9: report

`ai/ui-audit/report-<date>.html`: pairs, scorecards with their change, ledger, commits, `halted` rows. `ai/ui-audit/progress.md` resumes a run.

Before publishing, check each scorecard: its picture exists; one note at least only the picture could give; `NOT RUN` has a reason; as many scorecards as views. One that fails twice becomes `Live, unreviewed`.

Chat: one line per finding, opening with its own `path:line` ([`review-action-plan.md`](../../../snippets/review-action-plan.md)), then the scores before and after, the commits, what was not looked at, and the standards gate line ([`standards-gate.md`](../../../snippets/standards-gate.md)).
