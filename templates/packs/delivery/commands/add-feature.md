---
description: Build a feature as a run — risk tier chosen before code, then requirements, design, a locked acceptance contract, one writer at a time, parallel read-only reviews and an independent verdict, scaled by tier (T0 direct edit … T3 full chain with human gates). Any stack; lanes backend/frontend/mobile. Not for bugs (/fix-bug) or refactors (/refactor).
kind: command
pack: delivery
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task, Skill]
---

# /add-feature <description | specs/<file> | Spec-ID> [--lane=<lane>[,<lane>]] [--tier=T<n> --reason="…"] [--yes] [--plan] [--resume=<run-id>]

> **`--plan`**: honours the universal handoff flag — [`templates/snippets/plan-flag.md`](../../../snippets/plan-flag.md).
> The run stops after P5 with the contract locked and `plan.md` written. The plan carries a Plan ID, embeds the
> approved brief and the study's notes, and lists the feature record (and the rules files, when the brief changes a
> rule) in its Outputs. `/execute-plan ai/runs/<run-id>/plan.md` builds P6 from it. Its last Step runs
> `/add-feature --resume=<run-id>`, which runs P7–P12: tests, reviews, the verdict, the record and the rules check. When planning from a spec the plan carries `Spec: <Spec-ID>`.

## The Premise (read first, do not deviate)

**A feature does not start with code.** It starts with a risk tier chosen by a script, a written
requirement, a design, and a finite list of acceptance criteria that are written, failing and
locked before any production line exists. Then exactly one writer builds it, read-only lenses
review it in parallel, and an agent that did not build it decides whether it is done.

**The tier decides the ceremony, never the baseline.** `.claude/scripts/risk-tier.py` classifies the
ask before code and re-classifies from the design and the diff; it only ever promotes. T0 is a
direct edit plus checks; T3 is every phase plus holdouts and four human gates. The matrix is one
file — `.claude/templates/governance/tiers.json` — and this command follows it. The engineering
baseline (`standards-gate.md`) fires at every tier.

**Every phase writes a typed artifact someone else checks.** The run lives in `ai/runs/<run-id>/`
under the contract in [`run-ledger.md`](../../../snippets/run-ledger.md): who writes which file, its
budget, its checker. You — the main session — are the orchestrator: you own `run.json`,
`ledger.md` and `plan.md`, you hold the human gates, and at T2+ you never edit source
(`artifact-ownership.sh` denies it during P6) and never author a role's artifact.

**Status comes from records, not from accounts.** A subagent's prose is never the result: you read
the artifact it wrote, the review a hook persisted, the verdict the verifier's hook stamped.

## Contract

```yaml
role: writer                                   # the orchestrator
inputs:
  required: [request]                          # the ask verbatim, a specs/ path, or a Spec-ID
  reads:    [.claude/templates/governance/tiers.json, ai/runs/{run_id}/*, .claude/skills/lane-{lane}/SKILL.md]
output:
  returns:  the Output block below
  writes:   [ai/runs/{run_id}/run.json, ai/runs/{run_id}/ledger.md, ai/runs/{run_id}/plan.md, ai/runs/.gitignore, ai/status.md]
  persisted_by: caller
status:     COMPLETE | INCOMPLETE | BLOCKED | NEEDS_INPUT | SPEC_CONFLICT | UNREVIEWED(<axis>)
verdict:    from ai/runs/{run_id}/verdict.json only
next:       the human (H4 merge) · /ship
```

## Roles — who runs each phase, and what happens when one is missing

| Phase | Agent (pack) | Missing → |
|---|---|---|
| P1–P2 | `@product-analyst` (delivery) | T1: you write the P1-lite file; T2+: `UNREVIEWED(requirements)` → INCOMPLETE |
| P1 check | `@requirements-reviewer` (delivery) | `UNREVIEWED(requirements)` → INCOMPLETE |
| P3 | `@ux-designer` *(ui-ux)* writes `ux.md`; `@ux-reviewer` *(ui-ux)* reviews it at P4 | the architect's UI slice in `design.md`; skip with `covered_by: design.md UI slice (P4)` |
| P4–P5 | `@architect`, `@architecture-reviewer` (delivery) | `UNREVIEWED(architecture)` → INCOMPLETE |
| P5 | `@test-engineer` (delivery), `@plan-critic` (delivery) | `UNREVIEWED(contract)` → INCOMPLETE |
| P6 | `@implementer` (delivery) · `@platform-engineer` *(devops)* for infra tasks · doc-writer *(documentation)* | T2+: never yourself — BLOCKED; infra task without devops → `HANDOFF UNROUTED (devops not installed)`, `@implementer` writes it |
| P7–P11 | `@test-reviewer` *(testing)*, `@code-reviewer` *(code-quality)*, `@security-auditor` + lenses *(security)*, `@workflow-integrity` · `@domain-model-auditor` · `@business-auditor` *(business)*, `@performance-optimizer` *(performance)*, `@schema-reviewer` *(database)*, `@observability-reviewer` *(observability)*, `@ux-reviewer` *(ui-ux)*, `@architecture-reviewer` (conformance) + each lane's § Review tables | `UNREVIEWED(<axis>) — <agent> not installed (<pack> pack)`; the run ends INCOMPLETE naming `/setup-project --include=<pack>` |
| P12 | `@verifier` (repo-baseline) | `UNREVIEWED(acceptance)` → INCOMPLETE |

**The builder never grades its own work.** A missing reviewer is an `UNREVIEWED(<axis>)` line,
never a review you perform inline.

Every dispatch is a [delegation brief](../../../snippets/delegation-brief.md): `run_id`, the role's
input paths, the mode or lens, the return shape — never your narrative, never `ledger.md`.

---

## P0 — Intake and risk

1. **Is this a feature?** A bug report → `/fix-bug`; an enhancement of an existing surface's look →
   `/enhance-ui` *(ui-ux, when installed — otherwise `/polish`)* or `/polish`; convention drift → `/align`; an audit → its audit command.
   Each lane's § Intent gate (frontend) applies. Halt with the redirect; an explicit "run it anyway"
   proceeds and is recorded in the ledger.
2. **Lanes.** `--lane=` when given (a stack pack's `/add-feature.<stack>` passes it); otherwise from
   the ask's nouns and `.claude/codebase-profile.md` (UI noun → frontend; screen on a device →
   mobile; endpoint, job, table → backend; both sides of a button that calls an API → both). Read
   `.claude/skills/lane-<lane>/SKILL.md` for each lane, or load `lane-<lane>` with the Skill tool in a plugin install; a
   lane is absent only when neither finds it ([`detector-dispatch.md`](../../../snippets/detector-dispatch.md) rule 1) —
   reported, not improvised. Every detector or script a lane names runs from its skill's base directory (rule 3).
3. **Tier — before any code.**
   `python3 .claude/scripts/risk-tier.py --request="<the ask verbatim>" --json` (a spec:
   `--request-file=<spec>`). Record the tier and every reason. `--tier=T<n>` higher than computed is
   allowed; lower only here, with `--reason` (written to `forced_lower`; CI re-tiers from the diff).
   No signal at all reads T1; decision O3 still makes a feature with a write path or a UI surface T2
   as soon as the design or the diff shows one.
4. **T0 → no run.** Docs, a typo in a comment, config with no runtime effect: make the edit, run
   `python3 .claude/scripts/gate-check.py --local`, add one line to `ai/status.md`
   (`<date> — <what> (T0, no run)`), output, stop. If the edit turns out to touch runtime behaviour,
   it is not T0: open a run at T1 and continue. **Under `/task` T0 still leaves the card's record**
   (§ *Under `/task`* below): no `ai/runs/` folder, but `run.json` (tier `T0`, its `dispatch`), the
   `build`, `tests` and `review` stages, `code-reviewer`, `test-reviewer` and the reviewer of every
   area the diff touches, `review.md` — T0 skips only the design read.
5. **Open the run (T1+)** — or, with `--resume=<run-id>` (from `/task`, or from a plan's last Step),
   do not: continue that run in its worktree at the phase after the one `run.json` stopped at.
   Under `/task`, first copy `brief.md` from `record=` into the run folder again and move any pick
   in it into `decision.md`, so the phase that raised a card finds it picked.
   After `/execute-plan`, the plan's last Step set `phase: P6 done`, so the run continues at P7. If
   the plan's re-tier promoted the tier, it continues instead at the first phase the promotion
   re-opened, as `run.json` records it, and back-fills it before P7.
   The run folder lives only in that worktree. When it is not there, as on another machine, the
   run cannot resume. It starts over at P0 in the worktree `/task` cut, from the card's remote
   branch, or from `branchFrom` when it has none. The WIP code lives only on `wip/<branch>`, never
   on that branch:
   - the brief's approval stands;
   - gate approvals are asked again, since the files they covered are written again;
   - the WIP code is not reused, so the contract is red and locked before any production line.

   **New run:** Run id `<YYYYMMDD>-<slug>-<4hex>` (run-ledger § 1). Create
   `ai/runs/<run-id>/`, write `ai/runs/.gitignore` (`*/evidence/raw/`) if absent, `run.json`
   (`status: open`, `phase: P0`, the tier and its reasons, the lanes, every phase the tier skips in
   `skips[]` with what covers it — `.claude/schemas/run.schema.json`; validate with
   `python3 .claude/scripts/refract_records.py validate run ai/runs/<run-id>/run.json`) and
   `ledger.md` (run-ledger § 4). Mark P0 `done`.
6. **Study and brief — before P1, every tier from T1.**
   - **Run by `/task`** (`brief=approved`, `record=<folder>`): the brief, its answers and the study
     are in the record folder. Copy `brief.md` and `study.md` into `ai/runs/<run-id>/` so every
     phase reads them from one place; do not study or ask again.
   - **Run directly:** run [`study-before-build.md`](../../../snippets/study-before-build.md)
     § 0–7, covering the rules of the area, what exists and the precedent, every place the change
     applies, existing data, and conflicts. Write `ai/runs/<run-id>/brief.md` and `study.md`.
     Then print the brief and wait as the project's `askPolicy` says
     ([`ask-policy.md`](../../../snippets/ask-policy.md) § 4): for its questions, and under
     `plan: approve` for the OK, per the snippet's § 7: an answer counts as approval only when it
     adds no work.

   Every later phase gets `study.md` and `brief.md` in its dispatch. P1–P5 start from them: a
   search the study recorded is not run again.

   **Gates.**
   - **T1:** the approved brief is the only gate before code. H4, the merge, stays human.
   - **T2:** H2's plain half is the brief. Under `/task` or `--yes`, `@plan-critic` takes H2's
     technical half.
   - **T3:** H1 and H2 stay human under any `askPolicy` (`ask-policy.md` § 6) unless it sets
     `tierGates: brief` (§ 8): then the approved brief takes H1 and `@plan-critic`'s PASS takes H2,
     recorded in `approvals[]` (`by: brief`, `by: plan-critic`) and as one `gate` row of the task
     file's `## Decisions` naming H1, H2, the tier and its reason; H3 and H4 stay human. Otherwise: run directly, it
     waits for them in the session. Under `/task` with `midRun: ask`, the person is asked in the
     session first. Otherwise (`midRun: park`, or a drain), the run stops at the gate
     and `/task` parks the card (its § *Parking*): the worktree, with this run folder, is kept; the
     WIP code is pushed without `ai/runs/`. When the person approves, the gate is recorded in
     `run.json` and `brief.md`, and `/task` dispatches `--resume=<run-id>`. The run continues at
     the phase after the gate.
   - **`--yes`** skips the brief's wait only when the brief has no open question.

   **No open question is ever answered by an assumption.** A question that appears after the
   brief, in any phase, returns `NEEDS_INPUT` for the piece its answer changes; `askPolicy`
   `midRun` decides what happens next (`ask-policy.md` § 3): `ask` asks the person in the session,
   `park` holds that piece and builds the rest, and the question goes in the end report. When
   `@architect`'s `NEEDS_INPUT` is a decision card (`decide-before-change.md`), you write the card
   to `ai/runs/<run-id>/decision.md`, read first so nothing decided is asked again, and add the
   pick beside it: the person's under `technical: ask`, its `Recommend:` option under
   `technical: decide` (listed in the task file's `## Decisions`); under `/task`, the pick also
   goes into `brief.md`. H2 shows it, and P12 carries it into the record's `design.md`.

**Phases by tier** (`tiers.json`; ✓ runs, L = lite, – skipped with `covered_by: tier T<n>`):

| | P1 | P2 | P3 | P4 | P5 | P6 | P7 | P8 | P9 | P10 | P11 | P12 | Human gates |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| T1 | L | – | – | – | L | ✓ | ✓ | when Step 1b triggers | when Step 1b triggers | code-reviewer | – | ✓ | plan-critic for H2 · H4 |
| T2 | ✓ | ✓ | UI | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | H2 · H4 |
| T3 | ✓ | ✓ | UI | ✓ + threat model | ✓ + holdouts | ✓ | ✓ + PBT, mutation | ✓ | ✓ | ✓ | ✓ + release.md | ✓ | H1 · H2 · H3 · H4 |

### Under `/task` — the card's run record, the review rule, the design read

Dispatched with `card=` and `record=`, the run also keeps the card's run record in `record=`
([`card-run-record.md`](../../../snippets/card-run-record.md)), stage by stage, so the card can
close (`requirements-check.py` refuses a card with none). On a resume (`--resume=<run-id>` or `resume=1`) the command appends to the record — new stages, new findings, a new `review` stage after a fix — and never reopens or rewrites what is there. `run.json` carries the run's `run_id` and each stage's `head`; every reviewer, `@plan-critic` included, is briefed with that `run_id`, and its stamped `reviews/<agent>-<lens>.json` stays where the hook wrote it, every finding of its latest round a line `F<round>.<n>` of that agent's `review.md` section:

- **`run.json`** opened at P0 with the tier and `tier_reason` (risk-tier.py's reasons), and the
  `dispatch` (`at`, `head`) from `brief.md`'s last `dispatched:` line; `touches` from P4's
  predicted files and then P6's diff; a stage appended as it ends — `design` when
  `design.md` (T1: `plan.md`) is written, `design-review` when the P5 plan-critic verdict is in,
  `red` with its `cmd` once P5's acceptance tests are seen red through `test-lane.sh record` (T1–T3),
  `build` when P6 starts, `tests` at the end of P7, `review` when every P8–P11 finding has its outcome.
  The P12 verdict (`ai/runs/<run-id>/verdict.json`, PASS, fresh) is part of the record at T1–T3: a
  FAIL, a missing verdict (`persist-verdict.sh` not wired) or a STALE one stops the card
  (`card-run-record.md` § 8).
- **`design.md`** copied into `record=` at the end of P5, before P6 — the run's `design.md` (T2/T3)
  or `plan.md` (T1) — and rewritten as the record at P12 step 5.
- **`review.md`**: every finding of the P5 critic and of the P7–P11 lenses, each `fixed <sha>`,
  `decided — <reason>` or `asked — <where>`; each finding named `F<round>.<n>`, the round its stamp carries.
- **The review rule replaces the tier table's reviewer cells** (§ 5 there): at every tier, T0
  included, P10 runs `@test-reviewer` *(testing pack)* beside `@code-reviewer`, each persisted to
  `reviews/<agent>-<lens>.json`, and the reviewer of every area the diff touches — api, ui, i18n,
  a11y, tenant, schema, security, money — each `UNREVIEWED(<axis>)` and the run INCOMPLETE when its pack
  is absent.
- **The design read** (§ 6): `@plan-critic` reads the design and plan at P5 at T1–T3
  (`reviews/plan-critic-plan.json`; T0 is the trivial tier and skips it), T3 included, before H2 and before any production line; at T3
  the person still holds H1 and H2.

### Under `/task` — P1 to P5 are one pass, not five in a row

MEASURED on two large cards: 90 and 100 minutes before the first line of code, nearly all of it one agent waiting
for the one before it, over a card whose brief was already studied, read by a second reader and approved. So with
`brief=approved` and `record=` this table replaces who runs P1–P5 below; what each phase must leave does not change:

| Step | Who, side by side | Leaves |
|---|---|---|
| 1. Requirements | you, from the record's `requirements.md` and `brief.md`, in the format of P1 (T1 lite's rule at every tier, without its limit of five) | `requirements.md`, ears-lint green; every record line has its AC |
| 2. Design and contract | **in one message:** `@architect` (`design.md`, `§ Interfaces` written first and at once; `ux.md` or the UI slice; ADR; at T3 the threat model) · `@test-engineer` (`test-plan.md` and `acceptance.json` from the requirements, the baseline, then the red tests against `§ Interfaces` as soon as it is in the file) | P3, P4 and P5's files; you write `plan.md` when both are back |
| 3. One reading | **in one message:** `@plan-critic` · `@architecture-reviewer` (design) · `@test-reviewer` (the contract) · with a UI lane `@ux-reviewer` on `ux.md` (when the ui-ux pack is installed) · at T3 `@security-auditor` (threat model, when the security pack is installed) | every finding, fixed together in one pass |
| 4. The gate | H1 and H2 as they stand for the run's tier and `askPolicy`; two that wait for a person are shown in ONE stop | the lock |

- **Not dispatched:** the product analyst and the requirements reviewer — the study did the first's work and the
  brief's second reader the second's — and the plan critic at P2. `skips[]`: `{phase: P2, covered_by: "study.md and the approved
  brief"}`. A sentence the brief does not settle is still `NEEDS_INPUT`, never an assumption.
- **After the fixes only the reader whose finding was IMPORTANT reads again**, and only what changed; no second
  round for the others.
- **A UI lane whose look is not decided** (no design handed over, no sibling screen to follow) keeps `@ux-designer`
  for `ux.md` (when the ui-ux pack is installed), beside the architect. Any other has its states and copy in the architect's UI slice.
- The scripts of P1–P5 (`ears-lint.py`, `risk-tier.py`, `trace-matrix.py --phase=plan`, `state-matrix-lint.py`, the lock)
  all still run. The time given is `THR-CARD-TIME` (large, before the code).

## P1 — Requirement

- **T2/T3:** dispatch `@product-analyst` — `run_id`, `request` (or the spec path), `study.md` and `brief.md`, `return: DONE |
  NEEDS_INPUT | BLOCKED`. It writes `requirements.md` (EARS, REQ-/AC- ids, an `IF … THEN` per
  story, unchanged behaviour, success + counter-metric, open questions as options).
- **T1 (lite):** you write `requirements.md` yourself — ≤5 EARS criteria, each story with an
  `IF … THEN` clause, same format.
- `python3 .claude/scripts/ears-lint.py ai/runs/<run-id>/requirements.md` — green, or back to the writer.
- Dispatch `@requirements-reviewer` (run mode, lens `requirements`); read
  `reviews/requirements-reviewer-requirements.json`. IMPORTANT findings go back to the writer;
  round 2 admits IMPORTANT only; a third round escalates to the human (`posting-bar.md`).
- **Exit:** ears-lint green · no IMPORTANT finding standing · **no open question at all**. A question the brief did not settle → `NEEDS_INPUT`, with options: asked now under `askPolicy` `midRun: ask`, or its requirement held out and parked under `midRun: park` (`ask-policy.md` § 3). It is never answered by an assumption and never carried into design. A new T3 signal in the
  requirements → `risk-tier.py --run=<id> --request-file=ai/runs/<id>/requirements.md --write`.

## P2 — Analysis (T2, T3)

Dispatch `@product-analyst` again for `## Impact`, starting from `study.md`, whose precedent, places and existing data are the prior-art search already done (prior-art search beyond it, affected modules — from
`build-graph.py --who-breaks` when the graph exists —, NFR → QA refs) and the draft
`quality-attributes.md`. A near-duplicate capability the study's precedent did not already settle is `NEEDS_INPUT`: extend, replace, or a
deliberate parallel — a technical choice under `askPolicy`: `technical: ask` asks it and waits;
`technical: decide` takes the one the project's rules and the study's precedent give, and lists it. Then `python3 .claude/scripts/trace-matrix.py <run-id> --phase=analysis` and
`@plan-critic` (`phase: P2`).
**H1 (T3):** show the human `requirements.md` and `quality-attributes.md`; on approval append
`approvals[]` `{gate: H1, by: human, artifacts: [{path, sha256}]}` (`shasum -a 256 <file>`).

## P3 — UX (UI lanes, T2/T3)

**ui-ux pack installed:** dispatch `@ux-designer` (`run_id`). It writes `ai/runs/<run-id>/ux.md` —
flows, the `## State matrix` (the `state-matrix` skill's design mode: a row per surface × state in
`THR-UI-STATES`, each `n-a` with a reason or naming the story or test that will force it, one row per
`IF … THEN` clause), interface contracts, a11y and i18n notes — and lints it before it returns:
`python3 .claude/skills/state-matrix/scripts/state-matrix-lint.py --run=ai/runs/<run-id> --phase=design`.
`NEEDS_INPUT` → asked or parked as `askPolicy` `midRun` says; the architect then reads `ux.md` at P4.

**Without it:** the UI design lives in the lane skill's *Phase 2 design slice* that `@architect`
writes into `design.md`, with the same `## State matrix` section in the same format. Record
`skips[]: {phase: P3, covered_by: "design.md UI slice (P4)"}`; the state-matrix lint is not installed,
so G12's computational half reports `UNVERIFIED` for the run.

## P4 — Architecture (T2, T3)

Dispatch `@architect` (`run_id`; it reads the lanes' § Binding constraints itself). It writes
`design.md` (constraints table first, then components, frozen `§ Interfaces`, data model, failure
modes, `§ Work split`), completes `quality-attributes.md`, writes `threat-model.md` at T3 and an ADR
per new primitive or dependency. Then:

- `python3 .claude/scripts/risk-tier.py --run=<id> --files-from=ai/runs/<id>/design.md --write` —
  the predicted file set through `ai/risk-map.json` and the graph; a promotion re-opens phases.
- `@architecture-reviewer` mode `design`; at T3 also `@security-auditor` on `threat-model.md`
  (lens `security-threat-model`); `@ux-reviewer` on `ux.md` or the UI slice when installed, after
  `state-matrix-lint.py --run=ai/runs/<run-id> --phase=design` passes (a named, not-yet-written test
  passes here; at the gate, G12 requires it to exist).
- **Exit:** every binding constraint satisfied or waived with a reason (the mechanical gate the
  stack add-features always had) and no IMPORTANT finding standing.

## P5 — Technical design, contract and plan

1. `@architect` confirms `§ Interfaces` and `§ Work split` are buildable (T2/T3).
2. `@test-engineer` (T2/T3; you at T1): `test-plan.md`, `acceptance.json` (the run's tier, one
   criterion per AC with the EARS sentence verbatim, negative criteria for every authorization rule
   and failure clause, `unchanged` from the requirements), the acceptance tests — each seen **red**
   through `bash .claude/hooks/test-lane.sh record '<cmd>'` — and, at T3, holdouts in
   `.claude/holdouts/<run-id>/`. Follow [`acceptance-contract.md`](../../../snippets/acceptance-contract.md) §§ 2–3.
3. **Behavioural baseline — captured now, before any production line** (proposal §7 rule 1). The tree
   is still the base sha. `@test-engineer` (you at T1) runs the testing pack's `characterize` skill on
   every pre-existing entry point `design.md` names (T1: the files the tasks name) and their importers
   in `.claude/_graph.json`, then `bash .claude/scripts/baseline-capture.sh capture --run=<run-id>`
   (T1: `--paths=<file>,…`) → `.claude/baselines/<base-sha>/manifest.json`, which also re-captures every
   registered entry whose scope the design meets (api-snapshot, schema-diff, visual-check …). A criterion
   that deliberately changes recorded behaviour says so in `acceptance.json` before the lock —
   `"changes_baseline": ["<entry>/<case>"]`; G14 (`behavior-diff.py`, via `gate-check.py`) fails any
   difference no criterion declares, and `test-integrity.py` fails a golden file re-recorded without one.
   Nothing pre-existing in scope (a new module only) → ledger line `baseline: n-a — no pre-existing
   behaviour in scope`; testing pack absent → `UNREVIEWED(baseline)`.
4. You write `plan.md`: the 8-header plan schema (`.claude/plans/README.md`), `## Constraints`
   carrying `design.md § Constraints` and the fired standards rows, each task one line under
   `## Steps` — `- T-001 (AC-001, AC-002) [lane: backend] <step>` — in dependency order.
5. `python3 .claude/scripts/trace-matrix.py <run-id> --phase=plan` — REQ → AC → task → test with no
   orphan. Then `@plan-critic` (`phase: P5`) and, beside it, `@test-reviewer` on the contract and its
   red tests: a missing case, a fixture that cannot be right, an assertion too weak or a criterion
   wider than the requirement. Every finding is fixed **before** the lock, where it costs an edit.
6. **H2 — one combined gate** (T2/T3). Pause once and show everything the human needs:

   ```
   Brief:        <the approved brief in the person's language — problem, what we will do, steps>   brief.md
   Run:          ai/runs/<run-id>/ — tier <T> (<reasons>)
   Requirements: <stories · criteria · unchanged · out of scope>          requirements.md
   Constraints:  <each binding constraint + how the design satisfies it>   design.md § Constraints
   Design:       <components · interfaces · data model · failure modes>   design.md
   Decisions:    <each decision card and the option picked, or none>      decision.md (brief.md under /task)
   Contract:     <N> criteria (EARS), tests written and red; <k> holdouts  acceptance.json
   Baseline:     <n> entries captured @<base-sha>; <d> declared changes     .claude/baselines/<base-sha>/
   Plan:         <tasks by lane>                                           plan.md
   Critic:       <plan-critic's top findings, or none>                     reviews/plan-critic-plan.json
   Open:         none, or the parked questions and what waits on each (`askPolicy` `midRun: park`)
   ```

   On approval: `approvals[]` `{gate: H2, by: human, artifacts: [requirements.md, design.md,
   acceptance.json, plan.md with sha256]}`, then `.claude/scripts/lock-acceptance.sh <run-id>`.
   **T1, `--yes` at T2, `askPolicy` `plan: no` at T2, and `/task` (`brief=approved`) at T2:** `@plan-critic` stands in — PASS (no IMPORTANT finding) is recorded as
   `{gate: H2, by: plan-critic}`; the person's approved brief is the consent. Nothing stands in for H2 at T3, nor for H1, H3 or H4 — except under `askPolicy` `tierGates: brief` (`ask-policy.md` § 8), where the approved brief takes H1 and plan-critic H2 at T3, listed as a `gate` decision; H3 and H4 never.
7. Building against an unlocked contract, or before the baseline is captured, is not allowed. `--plan` stops here, after the brief (P0 step 6) was approved: the plan file carries it and lists `brief.md` and `study.md` (`plan-flag.md`).

## P6 — Implementation (one writer at a time)

- **T2/T3:** dispatch `@implementer` once per task, in `plan.md` order — `run_id`, `task: T-###`,
  `lane`; it reads its slice, the interfaces, the lane skill. One task at a time; mark each task done
  in `plan.md § Status`. At T3, tasks with disjoint paths in `§ Work split` may run as parallel
  implementers with `isolation: worktree`; you integrate, and two writers never share a file.
- **A new implementer for each task**, never a message to the one that has already reported: a
  second report may not be delivered. At every tier and phase, a notice that an agent "is waiting on
  its own background work" is no reason to wait. Its result is in the notice, or is the last message
  of the output file it names: read it, look at what still runs (`ps`), stop a command that uses no
  processor, and go on. Before ending a turn to wait, name what you wait for and see it working.
- **Infra tasks — one writer of CI / IaC.** A task whose paths are CI files, a Dockerfile or compose
  file, an IaC root or manifests (`python3 .claude/scripts/ownership-guard.py who <path>
  --agent=platform-engineer` says `allowed`) goes to `@platform-engineer` *(devops pack)*, not to the
  implementer: `run_id`, `task: T-###`, the paths, and the `design.md` slice it serves. It returns
  `DONE <paths> + plan/diff/dry-run output`; no apply, deploy or tag push happens in P6
  (`guard-irreversible.sh`). It is the only writer of those paths while the run is open —
  `ownership-guard.py` denies them to every other agent — so a task mixing source and infra is split
  into two tasks in `plan.md`. **When the devops pack is not installed**, record
  `HANDOFF UNROUTED (devops not installed) — T-### infra paths written by @implementer` in `ledger.md`
  and dispatch the implementer as usual.
- **T1:** you may build directly, following the lane skill's Phase 3–4.
- Returns: `DONE` → next task; `SPEC_CONFLICT` → stop, end the run **BLOCKED**, show the human the
  criterion, the requirement and the evidence. A test to add, tighten or repair is not a conflict
  and stops nothing: amend the contract ([`acceptance-contract.md`](../../../snippets/acceptance-contract.md) § 4);
  `NEEDS_INPUT` → asked, or that task parked and the next one built, as `askPolicy` `midRun` says. Under `/task`, when no answer comes in the session, `/task` parks the card the same way as at a T3 gate, and the run resumes from `run.json` in its kept worktree (`--resume=<run-id>`) once the answer is in. A red criterion after `THR-LOOP.fix_loops_max` fix loops → INCOMPLETE.
- After the last task: `python3 .claude/scripts/risk-tier.py --run=<id> --diff --write`. A promotion
  back-fills the phases it re-opened before P7.
- **P6b docs:** the lane skill's Phase 5 Update, by `@doc-writer` *(documentation pack)* — the
  `Spec: <Spec-ID>` backreference at every tier.

## P7 — Testing

When the project has `.claude/testing.json`, `python3 .claude/scripts/test-level.py run` at the run's test level
([`test-level.md`](../../../snippets/test-level.md)); without it, `bash .claude/hooks/test-lane.sh run '<the tests the change reaches>'` —
the full suite only when the person named it;
`python3 .claude/scripts/gate-check.py --local --only=G0,G1,G2`; `python3 .claude/scripts/trace-matrix.py <run-id> --phase=build`. At T2/T3
`@test-engineer` adds the E2E and property tests `test-plan.md` names (outside the lock), and
`@test-reviewer` *(testing pack)* reviews test strength (lens `test`). Mutation per `THR-MUTATION`
(T2 core paths, T3 all changed code) when the testing pack's `mutation-probe` is installed (rule 1 above);
otherwise `mutation: not measured`.

## P8–P11 — Reviews: ONE parallel fan-out of read-only lenses

Send every lens in a single message (reading tasks parallelise safely; the verdict keeps the order
security → business → performance → code → observability). Each gets a brief with `run_id`, `lens`, the diff
(`<base>..HEAD` or the working tree) and the touched paths, and returns `refract/findings/v1`;
`persist-review.sh` writes `reviews/<agent>-<lens>.json`.

| Lens | T1 | T2 | T3 |
|---|---|---|---|
| `@code-reviewer` — correctness, conventions, contracts | ✓ | ✓ | ✓ |
| `@architecture-reviewer` mode `conformance` | – | ✓ | ✓ |
| security: the standards gate's Step 1b review, `/security-audit --working-tree` (report: `ai/audits/<date>-security.md`), which dispatches `@security-auditor` and each of `auth-reviewer`, `tenant-isolation-reviewer`, `data-privacy-reviewer`, `api-security-reviewer` whose signal fired — one run per change, never a second `@security-auditor` beside it | ✓ when the diff triggers Step 1b | ✓ when the diff triggers Step 1b | ✓ always, + `threat-model.md` |
| business, each when its signal fired: `@workflow-integrity` — the diff writes a status (an edge nobody guards, a state nobody leaves, two aggregates that can disagree); `@domain-model-auditor` — it moves money, stock or a balance (the invariant and where it is enforced); `@business-auditor` — it adds or changes a forward action that has an inverse (cancel, refund, resend). Each reads `ai/business-rules.md` and `ai/business-flows.md` first — a rule written there is the business's decision, not a finding — reports a changed rule whose diff leaves either rules file untouched, and finds its diff signal in its own § Dispatch | – | ✓ | ✓ |
| `@performance-optimizer` (performance pack, when installed) as a lens on the diff — the standards gate's Step 1b performance review: the fired DATA-5, DATA-12, DATA-14..18, WEB-10, WEB-13, WEB-14 and QG-16 rows, plus the project's own performance rules (`ai/_convention-cheatsheet.md`, `ai/conventions.md`, `.claude/rules/`), and budgets in `ai/runtime/perf-budgets.md` | ✓ when the diff adds or changes a query, a route that reaches the database, an index or migration, or a request a screen sends | ✓ same trigger, or a bundle touched | ✓ |
| `@schema-reviewer` — migrations, constraints | – | ✓ on a schema change | ✓ |
| `@observability-reviewer` — instrumentation parity, `release.md` | – | ✓ | ✓ |
| `@ux-reviewer` — states, a11y | – | ✓ UI lanes | ✓ UI lanes |
| each lane skill's § Review / lens table | its T1 rows | its rows | its rows |

The lane floors (risk-bearing diff: minimal observability sign-off + diff-scoped security
pre-flight) apply at every tier. At T3 the operability lens also checks `release.md` (flag or kill
switch, migration order, rollback, staging checks, success-metric instrumentation). Review rounds
cap at `THR-LOOP.review_rounds_max`: a round's findings are fixed together, then read once — under `/task` by the one-round rule, which also gives a small card one reviewer ([`card-run-record.md`](../../../snippets/card-run-record.md) § 5).

## P12 — Final quality gate (the verdict)

1. **Refute.** Dispatch `@verifier` mode `refute` over `reviews/*.json` → `verdict-refute.json`.
   Confirmed IMPORTANT findings go back to P6 (a fix loop); unconfirmed ones name the probe. Under
   `/task`, a fix loop is read by one `@code-reviewer` (and a risky area's reviewer when the fix is in it), never by the panel again, and appends a later `review` stage (its `head`
   the fix): no product commit may follow the last `review` stage's head.
2. **Accept.** Dispatch `@verifier` mode `acceptance` (`contract: ai/runs/<run-id>/acceptance.json`,
   holdouts at T3) → `verdict.json`.
3. `python3 .claude/scripts/gate-check.py --local` — G0 lock intact, G1 acceptance fresh PASS, G1
   decisions (a run with no task file, under askPolicy `report: end`: `ai/runs/<run-id>/decisions.md`
   whole once `run.json` says `closed`; shadow), G2,
   G3, G7 (lint, typecheck, standards, review), G12 state-matrix on a UI run (every touched surface has
   every state, each proof exists; shadow), G14 behaviour (every baseline entry in the touched scope
   re-run at HEAD; shadow), G15 signer ≠ author. G4 (performance entries, interleaved base/head) runs in CI.

| `verdict.json` | Run |
|---|---|
| PASS, fresh, signed `verifier`, gate-check clean | **COMPLETE** — `run.json` `status: closed`, `outcome: COMPLETE` |
| FAIL | fix the code (never the locked tests); ≤ `THR-LOOP.fix_loops_max` loops, then INCOMPLETE |
| CONCERNS | INCOMPLETE, naming the criterion and what would let it run |
| missing or STALE | not judged — re-dispatch; never COMPLETE |

4. **Business rules.** When the brief says a rule changes, the diff updates `ai/business-rules.md`
   in place and appends to `ai/business-rules-history.md` (`study-before-build.md` § 8). A changed rule that leaves
   either file untouched is INCOMPLETE. Under `/task` these two files are written and committed before P8–P11, so
   the lenses judge them with the code: a commit after the last `review` stage is refused
   ([`card-run-record.md`](../../../snippets/card-run-record.md) § 5).
5. **The feature record.** A direct run commits it in the project (`study-before-build.md` § 9), in
   the same change, as `ai/features/<YYYY-MM-DD>-<slug>/`, copying `brief.md` and `study.md` from
   `ai/runs/<run-id>/` and writing the index line. Under `/task` nothing of it is committed: the card's
   task file is its committed record (`task-file.md`), and `record=` is the card's working folder,
   on the `task-briefs` branch (`card-run-record.md` § 1). Either way this command writes:
   - `design.md` — from `design.md` and `ux.md` at T2/T3, from `plan.md` at T1: components, API
     endpoints, data changes and screens, and why this shape, with each decision card from
     `decision.md` and the option picked;
   - `acceptance.md` — the acceptance criteria.

   A direct run's PR body links the folder. The run folder lives in the worktree and goes with it;
   the record stays.

**H4:** a human merges. P13 deploy is `/deploy-stage` (level D — the human types it, H3).

## Loop control and context

Caps from `THR-LOOP`: fix ≤3, review rounds ≤2, replans ≤2; two stalls → replan, a third → stop and
hand the human `ledger.md`. Update `run.json.loops` and the ledger at every phase. Before a
compaction `precompact-handoff.sh` writes `handoff.json` and steers the summary; after it,
`session-start.sh` prints the handoff — resume at its `next`.

## Output

```
/add-feature — <feature>   Status: COMPLETE | INCOMPLETE | BLOCKED (SPEC_CONFLICT) | NEEDS_INPUT
Run:        ai/runs/<run-id>/   tier <T> (<reasons>)   lanes <lanes>      (T0: "no run — T0")
Brief:      approved by <person | the /task card | askPolicy plan: no> · questions <n asked, all answered>
Decisions:  <n> made by the run, for approval — the task file's ## Decisions (direct: ai/runs/<run-id>/decisions.md) · parked <n>
Spec:       <Spec-ID>                                    (when built from a spec — every tier)
Phases:     P0 ✓ · P1 ✓ · … · skipped: <phase → covered_by>
Gates:      H1 <–|human> · H2 <human|plan-critic> · H4 pending
Contract:   <N> criteria locked · holdouts <k> · trace REQ→AC→T→test <n/n>
Baseline:   G14 <PASS|FAIL|N-A> — <n> entries same · <d> explained by an AC · <q> quarantined   (G4: CI)
Reviews:    <lens: PASS|CONCERNS|FAIL> … · UNREVIEWED(<axis>) …
Verdict:    ai/runs/<run-id>/verdict.json — PASS | FAIL | CONCERNS (fresh | STALE)
Standards:  <N> fired — <M> MET · <K> n-a · <U> UNMET
Next:       /ship (commit + PR) · a human merges
```

## Hard rules

- A shared unit this feature adds because another command halted for it (a gate, a permission check, a client, a hook; [`decide-before-change.md`](../../../snippets/decide-before-change.md) § 10) is declared in the same commit: its entry in `.claude/_extracted-idioms.md`, ending `[declared: ai/declared-idioms.md]`, and its row in `ai/declared-idioms.md` (kind `wrapper` for a component, `composable` for a hook, `service` for a client or helper). A new unit has fewer than three users: without the row, the next `/setup-project` run drops it, and the row that halted for it halts again.
- The tier is chosen by `risk-tier.py` before code and only ever promoted; a lower tier is forced at
  P0 only, with a logged reason.
- No production code before the acceptance contract is written, red and locked, and the behaviour it
  touches is captured as a baseline (T1+).
- At T2+ you never edit source and never author a role's artifact — you dispatch the owner.
- One writer of source at a time; parallel writers only at T3, in worktrees, on disjoint paths.
- A missing reviewer is `UNREVIEWED(<axis>)` and the run is INCOMPLETE — never an inline self-review.
- COMPLETE only from a fresh PASS `verdict.json` signed by the verifier.
- `SPEC_CONFLICT` ends the run BLOCKED; only a human reopens a locked contract to drop or loosen a test. Adding, tightening or repairing one is an amendment and never waits for a person.
- `--yes` never replaces H1, H3, H4, or H2 at T3, and no `askPolicy` does either — except `tierGates: brief` for H1 and H2 at T3 (`ask-policy.md` § 8). H3 and H4 never.
- Under `askPolicy` `report: end` the run ends with one list of every decision it made without
  asking, each to approve or send back ([`ask-policy.md`](../../../snippets/ask-policy.md) § 5).

## Related

- Lane entry points: `/add-feature.backend`, `/add-feature.frontend`, `/add-feature.mobile` (the
  stack packs' thin presets of this command). Leaves: `/add-endpoint`, `/add-module`, `/add-page`,
  `/add-component`, `/add-crud-page`, `/add-screen` (mobile pack: routed to when installed, otherwise the screen is
  built here on the mobile lane) — single-file grain; they stay as they are.
- `/analyze-task` *(business pack)* — writes a spec this command consumes as its source.
- `/fix-bug`, `/execute-plan`, `/verify-plan`, `/ship` (repo-baseline).
- Snippets: [`run-ledger.md`](../../../snippets/run-ledger.md) · [`acceptance-contract.md`](../../../snippets/acceptance-contract.md) ·
  [`delegation-brief.md`](../../../snippets/delegation-brief.md) · [`posting-bar.md`](../../../snippets/posting-bar.md) ·
  [`refute-before-report.md`](../../../snippets/refute-before-report.md) · [`standards-gate.md`](../../../snippets/standards-gate.md).
