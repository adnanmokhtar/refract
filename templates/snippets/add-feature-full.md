---
purpose: The full path of /add-feature — the tiered run (T0 to T3) with its run folder, locked acceptance contract, human gates, review lenses and the verifier's verdict. Opened on a person's word (`--path=full`, `--tier=`), for a card `/task` sent on the full path, and to resume a run; never for a normal feature, which `/add-feature`'s own page builds.
---

# `/add-feature --path=full`: the tiered run

A run lives in `ai/runs/<run-id>/` under [`run-ledger.md`](run-ledger.md): who writes which file, its budget, its checker. You are the
orchestrator: you own `run.json`, `ledger.md` and `plan.md` and hold the human gates. At T2+ you never edit source
(`artifact-ownership.sh` denies it during P6) and never write a role's artifact.

- The tier decides the ceremony, never the baseline: [`standards-gate.md`](standards-gate.md) fires at every tier.
- Status comes from records: the artifact a subagent wrote, the review a hook persisted, the verdict the verifier's hook stamped.
  Never its prose.
- Every dispatch is a [delegation brief](delegation-brief.md): `run_id`, paths, the mode or lens, the return shape. Never your account,
  never `ledger.md`.

**`--plan`** ([`plan-flag.md`](plan-flag.md)) stops after P5, contract locked. `plan.md` carries a Plan ID and the approved brief, and lists
`brief.md`, `study.md`, the feature record and any changed rules file in its Outputs. `/execute-plan ai/runs/<run-id>/plan.md` builds P6; its
last Step runs `/add-feature --resume=<run-id>` for P7 to P12. From a spec it carries `Spec: <Spec-ID>`.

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
| P1–P2 | `@product-analyst`, checked by `@requirements-reviewer` (delivery) | T1: you write the P1-lite file; T2+: `UNREVIEWED(requirements)` |
| P3 | `@ux-designer` writes `ux.md`; `@ux-reviewer` reads it at P4 *(ui-ux)* | the architect's UI slice in `design.md`; `covered_by: design.md UI slice (P4)` |
| P4–P5 | `@architect`, `@architecture-reviewer` (delivery) | `UNREVIEWED(architecture)` |
| P5 | `@test-engineer`, `@plan-critic` (delivery) | `UNREVIEWED(contract)` |
| P6 | `@implementer` (delivery) · `@platform-engineer` *(devops)* for infra · `@doc-writer` *(documentation)* | T2+: never yourself — BLOCKED; infra: P6 |
| P7–P11 | the lenses below and each lane's § Review tables | `UNREVIEWED(<axis>) — <agent> not installed (<pack> pack)`, naming `/setup-project --include=<pack>` |
| P12 | `@verifier` (repo-baseline) | `UNREVIEWED(acceptance)` |

**The builder never grades its own work.** Any `UNREVIEWED(<axis>)` ends the run INCOMPLETE, never in a review you perform yourself.

---

## P0 — Intake and risk

1. **Is this a feature?** The command's own page, § 3. "Run it anyway" goes in the ledger.
2. **Lanes:** `--lane=`, else the ask's nouns and `.claude/codebase-profile.md`; a button that calls an API is both. Read
   `.claude/skills/lane-<lane>/SKILL.md`, or load `lane-<lane>` with the Skill tool: absent only when neither finds it
   ([`detector-dispatch.md`](detector-dispatch.md) rules 1 and 3), and then said, never improvised.
3. **Tier, before any code:** `python3 .claude/scripts/risk-tier.py --request="<the ask verbatim>" --json` (a spec: `--request-file=<spec>`).
   Record it with every reason. `--tier=` may raise it; lower only here, with `--reason` (`forced_lower`; CI re-tiers from the diff). A write
   path or a UI surface in the design or the diff makes it T2.
4. **T0 → no run:** documentation, a typo in a comment, configuration with no runtime effect. Make the edit, run
   `python3 .claude/scripts/gate-check.py --local`, add `<date> — <what> (T0, no run)` to `ai/status.md`, stop. It touches behaviour after all:
   open a run at T1. Under `/task` T0 still leaves the card's record, all but the design read.
5. **Open the run (T1+), or resume it.**
   - **New:** id by run-ledger § 1; `ai/runs/.gitignore` (`*/evidence/raw/`) when absent; `run.json` (`status: open`, `phase: P0`, tier, reasons,
     lanes, every skipped phase in `skips[]` with what covers it), checked with
     `python3 .claude/scripts/refract_records.py validate run ai/runs/<run-id>/run.json`; `ledger.md`.
   - **`--resume=<run-id>`:** go on in its worktree at the phase after the one `run.json` stopped at (`P6 done` from a plan → P7; a promotion →
     first the phases it re-opened). Under `/task` copy `brief.md` from `record=` again and move any pick in it into `decision.md`.
   - **The run folder is not here** (another machine): it cannot resume. Start at P0 in the worktree `/task` cut. The brief's approval stands;
     gates are asked again, since their files are written again; code on `wip/<branch>` is not reused, so the contract is red and locked before
     any production line.
   - **A locked contract with no `run.json`** stands right before P6: write `run.json` there with P5 done, keep the lock, build against it. Never
     a second contract beside it.
6. **Study and brief, before P1, T1 and up.** From `/task` (`brief=approved`, `record=<folder>`): copy `brief.md` and `study.md` into the run
   folder; do not study or ask again. Run directly: [`study-before-build.md`](study-before-build.md) § 0 to 7, written there, then wait as
   [`ask-policy.md`](ask-policy.md) § 4 says. Every later phase gets both and repeats no search the study recorded.

**The human gates**

| Tier | H1 | H2 | H3, H4 |
|---|---|---|---|
| T1 | – | the approved brief, and `@plan-critic` | a person |
| T2 | – | a person; `@plan-critic` under `/task`, `--yes` or `plan: no` | a person |
| T3 | a person | a person | a person |

- `@plan-critic` stands in with PASS and no IMPORTANT finding, recorded `{gate: H2, by: plan-critic}`; the person's approved brief is the consent.
- At T3 only `tierGates: brief` changes H1 and H2 (`ask-policy.md` § 8). **Nothing ever stands in for H3 or H4.**
- Under `/task` with `midRun: park`, or in a drain, the run stops at a T3 gate and `/task` parks the card
  ([`task-full.md`](task-full.md) § *Parking*). Else the person is asked in the session.
- `--yes` skips the brief's wait only when it has no open question.

**No open question is answered by an assumption.** One that appears in any phase returns `NEEDS_INPUT` for the piece it changes, asked or
parked as `midRun` says; the rest is built. A decision card from `@architect` goes to `ai/runs/<run-id>/decision.md` with its pick beside it
([`decide-before-change.md`](decide-before-change.md) § 8), and under `/task` into `brief.md` too.

**Phases by tier** (`tiers.json`; L = lite, – skipped with `covered_by: tier T<n>`):

| | P1 | P2 | P3 | P4 | P5 | P6 | P7 | P8 | P9 | P10 | P11 | P12 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| T1 | L | – | – | – | L | ✓ | ✓ | when the full gate asks | when the full gate asks | code-reviewer | – | ✓ |
| T2 | ✓ | ✓ | UI | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ |
| T3 | ✓ | ✓ | UI | ✓ + threat model | ✓ + holdouts | ✓ | ✓ + PBT, mutation | ✓ | ✓ | ✓ | ✓ + release.md | ✓ |

### Under `/task` — the card's run record, the review rule, the design read

With `card=` and `record=` the run also keeps [`card-run-record.md`](card-run-record.md) in `record=`, stage by stage. A resume appends and never
rewrites. Where its stages fall in this run:

- `touches` from P4's predicted files, then P6's diff. `design`: `design.md` written (T1: `plan.md`), copied into `record=` at the end of P5.
  `design-review`: P5's plan-critic. `red`: P5's tests seen red. `build`: P6 starts. `tests`: the end of P7. `review`: every P8 to P11 finding has
  its outcome. P12's verdict is part of the record at T1 to T3.
- **Its § 5 replaces the reviewers of the lens table**, at every tier, T0 included. Its § 6 has `@plan-critic` read the design at P5 at T1 to T3,
  before H2 and before any production line.

### Under `/task` — P1 to P5 are one pass, not five in a row

With `brief=approved` this replaces who runs P1 to P5. What each phase must leave, and its scripts, do not change. Time given: `THR-CARD-TIME`.

| Step | Who | Leaves |
|---|---|---|
| 1. Requirements | you, from the record's `requirements.md` and `brief.md` | `requirements.md`, ears-lint green, every record line with its AC |
| 2. Design and contract | **one message:** `@architect` (`§ Interfaces` first and at once) · `@test-engineer` (plan, contract, baseline, then the red tests as soon as `§ Interfaces` is there) | the files of P3 to P5; you write `plan.md` when both are back |
| 3. One reading | **one message:** `@plan-critic` · `@architecture-reviewer` · `@test-reviewer` on the contract · UI: `@ux-reviewer` · T3: `@security-auditor` on the threat model | every finding, fixed together |
| 4. The gate | H1 and H2 as above; two that wait for a person are ONE stop | the lock |

- Not dispatched: the product analyst, the requirements reviewer, and the plan critic at P2 (`{phase: P2, covered_by: "study.md and the approved
  brief"}`).
- After the fixes only the reader whose finding was IMPORTANT reads again, and only what changed.
- `@ux-designer` joins step 2 only when the look is undecided: no design handed over and no sibling screen.

## P1 — Requirement

- **T2/T3:** `@product-analyst` writes `requirements.md` (format: run-ledger § 2) from the request or spec, `study.md` and `brief.md`. **T1:** you do,
  at most 5 criteria.
- `python3 .claude/scripts/ears-lint.py ai/runs/<run-id>/requirements.md` is green.
- `@requirements-reviewer` (lens `requirements`). IMPORTANT findings go back to the writer; round 2 admits IMPORTANT only; a third goes to the
  human ([`posting-bar.md`](posting-bar.md)).
- **Exit:** no IMPORTANT finding and **no open question at all**; one is never carried into design. A new T3 signal →
  `risk-tier.py --run=<id> --request-file=ai/runs/<id>/requirements.md --write`.

## P2 — Analysis (T2, T3)

`@product-analyst` adds `## Impact` (starting from `study.md`; affected modules from `build-graph.py --who-breaks` when the graph exists) and the draft
`quality-attributes.md`. A near-duplicate capability is a technical choice under `askPolicy`: extend, replace, or a deliberate parallel. Then
`python3 .claude/scripts/trace-matrix.py <run-id> --phase=analysis` and `@plan-critic` (`phase: P2`).
**H1 (T3):** show `requirements.md` and `quality-attributes.md`; on approval append `{gate: H1, by: human, artifacts: [{path, sha256}]}` to
`approvals[]`.

## P3 — UX (UI lanes, T2/T3)

`@ux-designer` writes `ux.md`: flows, the `## State matrix` (a row per surface × state in `THR-UI-STATES`, each `n-a` with its reason or naming the
test that will force it, and a row per `IF … THEN`), interfaces, accessibility and language notes. Lint:
`python3 .claude/skills/state-matrix/scripts/state-matrix-lint.py --run=ai/runs/<run-id> --phase=design`.
Without the ui-ux pack the architect writes the same matrix in `design.md`; the lint is not installed, so G12's half reads `UNVERIFIED`.

## P4 — Architecture (T2, T3)

`@architect` writes `design.md` (binding constraints first, components, frozen `§ Interfaces`, data model, failure modes, `§ Work split`), completes
`quality-attributes.md`, adds `threat-model.md` at T3 and an ADR per new primitive or dependency. Then:
- `python3 .claude/scripts/risk-tier.py --run=<id> --files-from=ai/runs/<id>/design.md --write`; a promotion re-opens phases.
- `@architecture-reviewer` mode `design`; T3: `@security-auditor` on `threat-model.md` (lens `security-threat-model`); UI: `@ux-reviewer` on `ux.md` or
  the UI slice, after the state-matrix lint passes.
- **Exit:** every binding constraint satisfied or waived with a reason; no IMPORTANT finding.

## P5 — Technical design, contract and plan

1. `@architect` confirms `§ Interfaces` and `§ Work split` can be built.
2. `@test-engineer` (you at T1) writes `test-plan.md`, `acceptance.json` and the acceptance tests, by
   [`acceptance-contract.md`](acceptance-contract.md) § 2 and § 3: a criterion per AC, a negative one for every authorization rule and failure clause,
   each test seen **red**; at T3 holdouts in `.claude/holdouts/<run-id>/`.
3. **The behaviour of today, captured before any production line**, on the base sha: the testing pack's `characterize` skill on every existing entry
   point `design.md` names (T1: the files the tasks name) and what imports them, then
   `bash .claude/scripts/baseline-capture.sh capture --run=<run-id>` (T1: `--paths=<file>,…`). A criterion that changes recorded behaviour says so
   before the lock, `"changes_baseline": ["<entry>/<case>"]`: G14 fails any difference none declares, and `test-integrity.py` a golden file re-recorded
   without one. A new module only → ledger line `baseline: n-a — no pre-existing behaviour in scope`; no testing pack → `UNREVIEWED(baseline)`.
4. You write `plan.md`: the 8 headers of `.claude/plans/README.md`, `## Constraints` with the design's and the fired standards rows, tasks in dependency
   order under `## Steps`: `- T-001 (AC-001, AC-002) [lane: backend] <step>`.
5. `python3 .claude/scripts/trace-matrix.py <run-id> --phase=plan`: no orphan. Then `@plan-critic` (`phase: P5`) and `@test-reviewer` on the contract,
   side by side. Every finding is fixed **before** the lock.
6. **H2, one combined gate.** Pause once and show:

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

   On approval: `{gate: H2, by: human, artifacts: [requirements.md, design.md, acceptance.json, plan.md with sha256]}`, then
   `.claude/scripts/lock-acceptance.sh <run-id>`.
7. Never build against an unlocked contract or before the baseline is captured.

## P6 — Implementation (one writer at a time)

- **T2/T3:** a new `@implementer` per task, in `plan.md` order (`run_id`, `task: T-###`, `lane`), marked done in `plan.md § Status`. At T3, tasks with
  disjoint paths may run side by side with `isolation: worktree`, and you integrate. **T1:** you may build, by the lane skill's Phase 3 and 4.
- Never a message to an implementer that already reported: a second report may not arrive. "Waiting on its own background work" is no reason to wait:
  read its last message, look at what still runs, stop a command that uses no processor, go on.
- **Infra** (CI, Dockerfile, compose, IaC, manifests; `python3 .claude/scripts/ownership-guard.py who <path> --agent=platform-engineer`) is
  `@platform-engineer`'s alone while the run is open; a task that mixes it with source is split. It returns `DONE <paths> + plan/diff/dry-run output`: no
  apply, deploy or tag push in P6 (`guard-irreversible.sh`). No devops pack: write `HANDOFF UNROUTED (devops not installed) — T-### infra paths written by
  @implementer` in `ledger.md` and dispatch the implementer.
- **Returns:** `SPEC_CONFLICT` → stop, end **BLOCKED**, show the criterion, the requirement and the evidence. A test to add, tighten or repair is no
  conflict: amend the contract ([`acceptance-contract.md`](acceptance-contract.md) § 4). Red after `THR-LOOP.fix_loops_max` loops → INCOMPLETE.
- After the last task: `python3 .claude/scripts/risk-tier.py --run=<id> --diff --write`; a promotion back-fills its phases before P7.
- **P6b docs:** the lane skill's Phase 5, by `@doc-writer`; `Spec: <Spec-ID>` at every tier.

## P7 — Testing

`python3 .claude/scripts/test-level.py run` at the run's level ([`test-level.md`](test-level.md)); no `testing.json`:
`bash .claude/hooks/test-lane.sh run '<the tests the change reaches>'`. The full suite only when the person named it. Then
`python3 .claude/scripts/gate-check.py --local --only=G0,G1,G2` and `python3 .claude/scripts/trace-matrix.py <run-id> --phase=build`. T2/T3: `@test-engineer` adds
the end-to-end and property tests `test-plan.md` names, outside the lock; `@test-reviewer` (lens `test`); mutation per `THR-MUTATION` with `mutation-probe`,
else `mutation: not measured`.

## P8–P11 — Reviews: ONE parallel fan-out of read-only lenses

Every lens in one message, each with `run_id`, `lens`, the diff and the touched paths; it returns `refract/findings/v1`, which `persist-review.sh` writes to
`reviews/<agent>-<lens>.json`. The verdict keeps the order security → business → performance → code → observability.

| Lens | T1 | T2 | T3 |
|---|---|---|---|
| `@code-reviewer` | ✓ | ✓ | ✓ |
| `@architecture-reviewer` mode `conformance` | – | ✓ | ✓ |
| security: one `/security-audit --working-tree` run, never a second `@security-auditor` beside it | by [`standards-gate-full.md`](standards-gate-full.md) | same | ✓ always, + `threat-model.md` |
| business: `@workflow-integrity` when the diff writes a status; `@domain-model-auditor` when it moves money, stock or a balance; `@business-auditor` when an action has an inverse (cancel, refund, resend). A rule in `ai/business-rules.md` is the business's decision, not a finding; a changed rule that leaves either rules file untouched is one | – | ✓ | ✓ |
| `@performance-optimizer` | by `standards-gate-full.md` | same | ✓ |
| `@schema-reviewer` | – | ✓ on a schema change | ✓ |
| `@observability-reviewer` | – | ✓ | ✓ |
| `@ux-reviewer` | – | ✓ UI lanes | ✓ UI lanes |
| each lane skill's § Review / lens table | its rows | its rows | its rows |

The lane floors (minimal observability sign-off and a diff-scoped security check on a risky diff) hold at every tier. At T3 the operability lens also checks
`release.md`: flag or kill switch, migration order, rollback, staging checks, success metric. A round's findings are fixed together, then read once, up to
`THR-LOOP.review_rounds_max`.

## P12 — Final quality gate (the verdict)

1. **Refute.** `@verifier` mode `refute` over `reviews/*.json` → `verdict-refute.json`. A confirmed IMPORTANT finding goes back to P6; an unconfirmed one names
   its probe. Under `/task` one `@code-reviewer` reads the fix, with a risky area's reviewer when the fix is in it, and a later `review` stage is appended.
2. **Accept.** `@verifier` mode `acceptance`, holdouts at T3 → `verdict.json`, read by the table of `acceptance-contract.md` § 5.
3. `python3 .claude/scripts/gate-check.py --local`: G0 lock, G1 acceptance and decisions, G2, G3, G7, G12 states, G14 behaviour, G15 signer. G4 runs in CI.
   PASS, fresh, signed `verifier` and gate-check clean → `run.json` `status: closed`, `outcome: COMPLETE`.
4. **Business rules** changed: both files, in the diff (`study-before-build.md` § 8), or INCOMPLETE. Under `/task` they are committed before P8.
5. **The feature record.** `design.md` (from the run's `design.md` and `ux.md`, T1: `plan.md`; with each decision card and its pick) and `acceptance.md`. A direct
   run commits them in `ai/features/<YYYY-MM-DD>-<slug>/` (`study-before-build.md` § 9) and links the folder in the PR; under `/task` they stay in `record=`.

**H4:** a human merges. The deploy is `/deploy-stage`, typed by a person (H3).

## Loop control and context

Caps from `THR-LOOP`: fix ≤3, review rounds ≤2, replans ≤2; two stalls → replan, a third → stop and hand the human `ledger.md`. Update `run.json.loops` and the
ledger at every phase. After a compaction resume at the handoff's `next`.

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

- No production code before the contract is written, red and locked and the behaviour it touches is captured (T1+).
- The tier only goes up after P0.
- COMPLETE only from a fresh PASS `verdict.json` signed by the verifier.
- Only a human reopens a locked contract to drop or loosen a test.
- A shared unit another command halted for is declared in the same commit (`decide-before-change.md` § 10): with fewer than three users and no row, the next
  `/setup-project` drops it.
- Under `report: end` the run ends with its own decisions, each to approve or send back (`ask-policy.md` § 5).
