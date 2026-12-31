# delivery pack — changelog

Release history for `templates/packs/delivery/`, newest first.

Hard rule **A27** requires every pack source to ship `_version.json` + `CHANGELOG.md`.
`_version.json` holds the machine-readable stamp (`version`, `released`, `min_setup_command`,
`deprecated`) plus a one-line `summary` of the current release; this file holds the prose record.

## 1.15.6 — 2026-12-31

- `plan-critic` takes each other writer of what a change keeps right before it, right after it and in the same delivery. Two finished plans read again: of 8 faults found after the code of the first it saw 5 instead of 3, and in the second it alone saw the product form that saved the old price back; three minutes each, half a minute more at most.
- `app-tester` goes to each `DRAWN` line of its kit.

## 1.15.5 — 2026-12-30

- `app-tester` walks the main lines again at each door the project names in `alsoWalk` (a customer's own domain, an installed app) that the change can break.

## 1.15.4 — 2026-12-30

- Changed: `/add-feature` opens `compose-a-screen.md` for a new screen.

## 1.15.3 — 2026-12-30

`/add-feature`: nobody stands waiting for a reader or a tester, the wide checks run in the background, and a test that waits passes three times running before it is trusted.

## 1.15.2 — 2026-12-30

- `app-tester` looks for a control that looks other than it is and a figure broken over two lines.

## 1.15.1 — 2026-12-30

- A plan that replaces a check or a read says what the old one left out (`/add-feature`, `plan-critic`). A password rule moved from what a colleague may do now to what their roles name, and refused people the old one let through: the reader found it after the code.

## 1.15.0 — 2026-12-30

- `app-tester` plays for two or three minutes after its walk, and says how far it got (`walked n of n, played n`). The hook `agent-clock` stops it at ten minutes.
- `/add-feature` sends it on every feature, and its card says what became of the business's rules (`Rules:`).

## 1.14.0 — 2026-12-29

Every page holds what a strong model does not know: the goal, the limits and the facts, shorter than before. 15,304 words before, 14,631 now.

- Rewritten: `_essentials`, `_topics`, `agents/app-tester`, `agents/architect`, `agents/architecture-reviewer`, `agents/implementer`, `agents/operability-reviewer`, `agents/performance-reviewer`, `agents/plan-critic`, `agents/product-analyst`, `agents/requirements-reviewer`, `agents/test-engineer`, `commands/add-feature`, `skills/feature-requirements`, `skills/lane-backend`, `skills/lane-frontend`, `skills/lane-mobile`.

## 1.13.2 — 2026-12-28

- Changed: `commands/add-feature` § 5: the readers are those `card-file.py team` names; one `code-reviewer` on the fixes only on a medium or large feature.

## 1.13.1 — 2026-12-28

- Changed: `skills/lane-frontend` checks prefetch and the loading screen with `routing-scan` N1 and N4.

## 1.13.0 — 2026-12-28

- Changed: `commands/add-feature` and `agents/plan-critic` open with `Goal` and `Better`: what the ask is for, and what a specialist would change.
  A question goes to a second reader before a person sees it.

## 1.12.0 — 2026-12-27

- Added: `agents/app-tester`, who opens the running product and walks the ask as its users.
- Changed: `commands/add-feature` sends the team a script names (`change-team.md`) instead of one or two readers; `agents/performance-reviewer`
  has its own list of questions and no longer stops when its brief names no lens.

## 1.11.1 — 2026-12-24

Every page read whole against the scripts, the other pages and a real project; wrong commands, dead links and examples that could not work are fixed.

- Changed: the topic list, `agents/architect`, `agents/architecture-reviewer`, `agents/plan-critic`, `skills/lane-backend`.

## 1.11.0 — 2026-12-23

Long pages were not read whole, and a plain request often found as much. The method is now short and reads first.

- The requirements method lives once, in the `feature-requirements` skill; the commands and agents point at it.
- Agents and lane skills keep their judgement and their output, and drop what another page already says.

## 1.10.1 — 2026-12-23

- **`plan-critic`'s class is `wont-no-trigger`.** `findings.schema.json` admits no apostrophe, so a plan review that used it was refused whole.

## 1.10.0 — 2026-12-23

- **P5 reads the tests before the lock.** `@test-reviewer` runs beside `@plan-critic` on the contract and its red tests, so a missing case or a wrong fixture costs an edit.
- **An amendment never waits for a person.** `SPEC_CONFLICT` is left for a test that must be dropped or loosened; adding, tightening or repairing one is `acceptance-contract.md` § 4. `test-engineer` edits under it.
- **Reviews follow the two-rounds rule** of `card-run-record.md` § 5.

## 1.9.1 — 2026-12-22

Carries 1.8.1, released on main beside 1.9.0:

- **`/add-feature` P12 names G1 `decisions`.** A direct run's end list (`ai/runs/<run-id>/decisions.md`, askPolicy `report: end`) was written by instruction only and checked by nothing. `gate-check.py` G1 `decisions` now runs `task-file.py decisions` on every closed run of a change with no task file (shadow, as every new gate ships); the close step lists it beside G1 acceptance.

## 1.9.0 — 2026-12-22

- `/add-feature` under `/task`: a `red` stage (with its `cmd`) once P5's acceptance tests are seen red
  through `test-lane.sh record`, at T1–T3; the P12 verdict (`verdict.json`, PASS, fresh) is part of the
  card's record, and a FAIL, a missing verdict or a STALE one stops the card (requirements-check record 10).
- T3 under `askPolicy` `tierGates: brief` (`ask-policy.md` § 8): the approved brief takes H1 and plan-critic's
  PASS takes H2, recorded in `approvals[]` and as one `gate` decision; H3 and H4 stay human. Absent, nothing changes.
- The route to the opt-in `/enhance-ui` names its fallback (`/polish`), and `/add-screen` (mobile pack) is
  conditional on being installed (lint-command-routing.sh check 5).

## 1.8.0 — 2026-12-21

- **askPolicy.** `/add-feature` asks as the project's `askPolicy` says: the brief's OK under `plan: approve`, a decision card's pick by the person or by its recommendation under `technical: decide`, a mid-run `NEEDS_INPUT` asked or parked under `midRun`, and an end list of the run's own decisions; T3's H1/H2 still ask. `plan-critic` stands in for H2 at T2 under `plan: no`.

## 1.7.0 — 2026-12-20

- **Review round 5:** under `/task` a fix re-runs `@code-reviewer` and every area reviewer whose area the fix touches, with the lens that found it.
- **Review round 4:** under `/task` the P12 rule updates are committed before P8–P11; stamps stay where the hook writes them (no copies); findings are `F<round>.<n>`.
- **Review round 3:** under `/task` every reviewer, `@plan-critic` included, is briefed with the run's `run_id`; its stamped `reviews/<agent>-<lens>.json` is copied unchanged into `record=`; a P12 fix loop appends a later `review` stage; under `/task` the feature record is not committed (the task file is). `money` joins the touched areas.
- **`/add-feature`, under `/task`:** the run keeps the card's run record in `record=` stage by stage (`templates/snippets/card-run-record.md`): `run.json` with the tier and its reason, the areas the diff touches, each stage's time and each reviewer's verdict file; `design.md` copied before P6; `review.md` with every finding's outcome. The closure check (`requirements-check.py`) refuses a card without it, so a card built outside the command cannot close.
- **The one review rule:** under `/task`, `@test-reviewer` runs beside `@code-reviewer` at every tier, T0 included, with the reviewer of every area the diff touches (api, ui, i18n, a11y, tenant, schema, security). Under `/task` T0 still writes the card's record (no `ai/runs/` folder); it skips only the design read. MEASURED on a project using `/task` daily: a second reader ran on 2 cards in 21, `test-reviewer` never.
- **The design read:** under `/task`, `@plan-critic` reads the design before code at every tier, T3 included (beside H1/H2, never instead of them).

## 1.6.5 — 2026-12-20

- **`lane-frontend`: `@ux-reviewer` at every tier.** T1 ran `@ui-reviewer` only, so a sibling-mirrored screen never had its states or WCAG judged. `@ux-reviewer` (fallback `@accessibility-auditor`) now runs at T1 beside `@ui-reviewer`, and stays on at T2 and T3; `tiers.json` T1 `lite.P10` says the same.
- **Routing descriptions:** every agent description in this pack now says when to use the agent AND when not to, naming the agent or command that owns the neighbouring ask (`Not for … (@other)`). The harness picks an agent by its description alone; a description that only said what the agent does let two agents claim one ask. `lint-description-budget.sh` § AGENT ROUTING now fails an agent description with no when-not clause, or an unquoted one YAML would cut.

## 1.6.4 — 2026-12-10

- **`/add-feature`:** without `.claude/testing.json`, the tests the change reaches, not the full suite; the full suite only when the person named it.
- **lane skills (backend, frontend, mobile):** a near-duplicate is extended; replacing it or a parallel needs a one-line rationale in the PR. A shape question outside the three escalation triggers is decided and recorded, never asked. Domain checks (`/prompt-eval`, `/simulate-webhook`, `/tenant-leak-audit`) run only when their domain is installed; otherwise `SKIPPED` with the check run inline.
- **Installed paths:** pack-source paths in this pack's files (`<pack>/rules/x.md`, `ai-patterns/x.md`) now read as the project sees them (`.claude/rules/x.md`, `ai/patterns/x.md`), so a citation resolves after install. `lint-pack-source-paths.py` keeps it so.

## 1.6.3 — 2026-12-10

- **`@test-engineer`:** the spec says what to test; the code under test says how. A requirement line the code does not do is returned `MISSING`, never pinned by a test; the output carries a `Spec lines` block.

## 1.6.2 — 2026-11-30

A performance review of a real project found the same defects in many places, and its owner wrote rules so every task would get them right from the start. Nothing checked those rules after a task: `@code-reviewer` did not read the cheatsheet they were written in, and `@performance-optimizer` never ran on a small task.

- **`/add-feature`** dispatches `@performance-optimizer` as a lens on the diff at every tier when the diff adds or changes a query, a route that reaches the database, an index or a migration, or a request a screen sends. It checks the fired baseline rows (DATA-5, DATA-12, DATA-14..18, WEB-10, WEB-13, WEB-14, QG-16) and the project's own performance rules.
- **`lane-backend`**'s all-tier floor also fires on a query or read path (a tenant leak is a read), and names the standards gate's Step 1b reviews as its security and performance halves.
- **One security review per change, at every tier.** (`lane-mobile` too.) `/add-feature`'s security row, `lane-backend`'s pre-flight and dispatch table, and `lane-frontend`'s lens set all name the same run: `/security-audit --working-tree`, which dispatches `@security-auditor` and the specialists itself. A T1 frontend change with HTML built from data is reviewed too; it had no security lens below T3.

## 1.6.1 — 2026-11-28

**`/add-feature` declares what it builds.** It records a shared unit it adds because another command halted for it in the same commit
(`templates/snippets/decide-before-change.md` § 10): its entry in `.claude/_extracted-idioms.md`, ending
`[declared: ai/declared-idioms.md]`, and its row in `ai/declared-idioms.md`. Without the row, the next `/setup-project` run dropped the new unit below the three-user threshold,
and the row that had halted for it halted again.

## 1.6.0 — 2026-11-27

**Decide before you change** (`templates/snippets/decide-before-change.md`).
- **`@architect`:** when the design needs something the project does not run today, it returns
  `NEEDS_INPUT` with a decision card. That covers a dependency, a store, a service, a queue or a
  cache that the approved brief did not already pick.
  - **The card shows** the problem with its number, the options with the existing primitive or
    the sibling's shape first, cost against gain, what it delays, the risks, and a recommendation.
  - **On a tie, the simpler shape wins.**
  - **The ADR:** the card's options become its alternatives (leaving it included when it was
    an option), and the card's revisit trigger becomes its review trigger.
  - **It reads `decision.md`** first, so a card already picked is not raised again.
- **`/add-feature`** writes each card and the person's pick to `ai/runs/<run-id>/decision.md`
  (and `brief.md` under `/task`). **H2** shows a `Decisions:` line, and P12 carries the cards into
  the record's `design.md`.

## 1.5.0 — 2026-11-26

**Understand first, then build.** `/add-feature` now has a step 6 in P0: run
`study-before-build.md` and write a plain brief to `brief.md`.
- **The brief** covers the problem, what will be done, the steps, what will not change, where it
  applies and how to test it, plus every question at once.
- **Run directly by a person,** it waits for their OK. That is the only human gate at T1, and the
  plain half of H2 at T2 and T3. Run by `/task` with an approved brief, it does not wait again.
- **An open question** is never answered by an assumption.
- **P12** adds two items:
  - a changed business rule updates `ai/business-rules.md` and its history;
  - the feature record is committed in the project as `ai/features/<date>-<slug>/`, holding
    `brief.md`, `design.md` and `acceptance.md`, with a line in `ai/features/_index.md`. The run
    folder goes with the worktree; the record stays.
- **The study is reused, not repeated.** `study.md` is copied from the card's refine notes when they
  are current, every phase gets it in its brief, and P1–P5 start from it. P2's prior-art search
  begins where the study's precedent and places end.
- **The business lens** reads the rules file first.

## 1.4.0 — 2026-11-26

**The review fan-out reads the business axis.** On a real board, cards built through `/add-feature`
were reviewed for code, security, performance, schema, observability and UX, and never for the
business rules: a status edge nobody guards, a state nobody leaves, money or stock that does not
balance, a forward action without its inverse. The business pack's three judges existed but only
ran under a manual `/audit-business`. The P8–P11 lens table now dispatches, at T2 and T3, each when
its signal fired: `@workflow-integrity` (the diff writes a status), `@domain-model-auditor` (it
moves money, stock or a balance) and `@business-auditor` (a forward action that has an inverse —
cancel, refund, resend). The verdict order is security → business → performance → code →
observability.

## 1.3.0 — 2026-10-19

**Phase 6 steps 0–2: the roster grows two judges and one infra writer route.**

- **New roster judges** `performance-reviewer` and `operability-reviewer` (step 0 shells: Contract, role judge, `writes: none`, description ≤300 chars). They dispatch nothing until their cluster merges are earned (`scripts/_agent-merge-map.json`). Their generated `## Lenses` blocks already list the domain lenses mapped to them: caching and search for performance; background-jobs, event-sourced, integrations, notifications, real-time, scheduling and streaming-delivery for operability.
- **`test-engineer` has one owner.** The testing pack's copy was retired into `testing/lenses/test-craft.md`, which this agent's generated Lenses block names. Two files with one `name:` no longer depend on install order.
- **`/add-feature` P6 routes infra tasks to `@platform-engineer`** *(devops pack)*. That agent is the only writer of CI / container / IaC paths while the run is open, and `ownership-guard.py` denies those paths to every other agent. A task mixing source and infra is split. Without the devops pack the ledger records `HANDOFF UNROUTED (devops not installed)` and the implementer writes the paths.
- **Generated `## Boundary` blocks** (`scripts/gen-boundaries.py`) on product-analyst, requirements-reviewer, architect, architecture-reviewer, implementer, test-engineer and plan-critic.

## 1.2.1 — 2026-10-18

- References follow the skill renames that un-hid `/secret-scan`, `/threat-model`, `/log-tail` and `/endpoint-test` (a same-named skill shadows a command).

## 1.2.0 — 2026-10-10

**P3 has a writer, and the state matrix has a gate.**

- `/add-feature` P3: with the ui-ux pack installed, `@ux-designer` writes `ux.md` (flows, the
  `## State matrix` over `THR-UI-STATES`, interface contracts, a11y and i18n notes) and lints it with
  `state-matrix-lint.py --phase=design`; without ui-ux the architect's UI slice carries the matrix and
  P3 is recorded as covered by it. P4 lints it again before `@ux-reviewer` reviews it; P12 reads gate
  `G12 state-matrix` (shadow).
- `lane-frontend`: the Phase 2 slice carries a `## State matrix` example; WCAG and UI states are
  judged by `@ux-reviewer` at T2/T3 with `@accessibility-auditor` as the fallback when ui-ux is
  absent; the a11y check is the `a11y-scan` baseline diff (`THR-A11Y.axe_gate`, G9), not a Lighthouse
  score; audits route to `/frontend-audit` (`/a11y-audit`, `/i18n-audit` presets) and `/frontend-fix`.
- `lane-mobile`: native a11y is `@ux-reviewer` over `mobile-a11y-scan` §1–§8 — the web
  `@accessibility-auditor` row is gone, and without ui-ux the axis is `UNREVIEWED(a11y)`; Phase 6 adds
  G12 and `device-harness` § 7 process-death checks; Related names `/mobile-audit` and `/mobile-fix`.

## 1.1.0 — 2026-10-05

**P5 records the behaviour before anyone changes it** (architecture proposal §7 rule 1, Phase 5).

- `/add-feature` P5 step 3: after the acceptance tests are red and before `plan.md`, the testing
  pack's `characterize` pins every pre-existing entry point `design.md` names plus its importers, and
  `baseline-capture.sh capture --run=<id>` writes `.claude/baselines/<base-sha>/` — together with every
  registered engine entry (api-snapshot, schema-diff, visual-check, …) whose scope the design meets.
- A criterion that deliberately changes recorded behaviour declares it in `acceptance.json`
  (`changes_baseline`) before the lock; G14 fails an undeclared difference and `test-integrity.py` an
  undeclared re-recording. H2 shows the capture; P12 and the Output block read G14; G4 runs in CI.
- Building before the baseline is captured is not allowed (Hard rules).

## 1.0.0 — 2026-10-05

**A feature no longer starts with code.** Architecture proposal Phase 4 ("The Run").

- **NEW `/add-feature` — the one cross-stack orchestrator.** Before this pack the bare
  `/add-feature` went to whichever of backend, frontend or mobile was installed first, defaulted to
  the trivial tier (no requirements, no design, the builder grading its own work) and promoted the
  tier only after code existed. The orchestrator runs P0–P12 of the proposal per risk tier: the tier
  is classified by `.claude/scripts/risk-tier.py` from the ask before code and re-classified from the
  design and the diff (promote-only); every phase writes a typed artifact under `ai/runs/<run-id>/`
  (`templates/snippets/run-ledger.md`); acceptance is written, red and locked before code; one
  writer builds; read-only lenses review in one parallel fan-out; the verifier's `verdict.json` is
  the only path to COMPLETE. The tier matrix is one file: `templates/governance/tiers.json`.
- **NEW agents** `product-analyst` (merges product-strategist + user-research-synthesizer +
  business-analyst), `requirements-reviewer` (product's reviewer + business-auditor's completeness
  lens), `architect` (system-architect's method + the stack architects as optional slices),
  `architecture-reviewer` (domain-model-auditor's invariant register + design conformance),
  `test-engineer` (testing's test-engineer + tdd-orchestrator's red-first order), `plan-critic`
  (scope-arbiter, standing in for H2 at T1), `implementer` (one plan task at a time, SPEC_CONFLICT
  instead of bending a locked test). The originals stay in their packs until Phase 6 measures parity;
  delivery is applied first, so its same-name agents are the installed ones.
- **NEW lane skills** `lane-backend`, `lane-frontend`, `lane-mobile` — the stack procedure CUT from
  the three former `add-feature` bodies (premise, prior-art, sibling-shape and new-dependency gates,
  signal → binding-constraint tables, design slices, generate rules, lens tables, spec conformance),
  without their tier tables, acceptance sections and output blocks, which now live once in the
  orchestrator. The stack packs' `add-feature.md` files become thin lane presets.
