---
description: Diagnose architecture first, then sweep code quality and measured performance. Trigger on 'optimize the whole project', 'speed up the dashboard', 'clean up the auth flow', 'architectural cleanup of finished code' — whole-project or multi-area scope. Do NOT trigger for one extract, rename, or move on a single file or symbol (/refactor), for convention drift with no perf or architecture angle (/align), or when the ask needs the security or scale lens (/audit). Phase-0 diagnosis is mandatory.
compatibility: Requires _extracted-idioms.md or codebase-profile.md populated, mechanical CI green, and a clean tree (or --allow-dirty). Any stack. Every perf claim ships a baseline and a post-fix number, so a finding with no runnable measurement path is reported as unmeasured rather than claimed. validate-optimize-artifacts.sh is agent-invoked, not automatic.
kind: command
pack: orchestration
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task, Skill]
---

# /optimize [<scope>]

> **Coverage ledger (mandatory)** — before printing any verdict, emit the ledger over the population this run resolved: see [`templates/snippets/coverage-ledger.md`](../templates/snippets/coverage-ledger.md). `no findings` and `did not look` print identically in a report that lists only findings, and the reader cannot tell them apart. Every unit lands in **Reviewed / N/A (with a reason) / Live, unreviewed / Blocked**, and the four counts are printed summing to the population.


> **Quality bar, not only a defect list** — a fingerprint that does not match means *no defect of that shape was found*; it has never meant the work is good. This command therefore **scores each unit it resolved** against the axes it already owns, and a unit **below bar enters the work queue even with zero findings against it**. The bar is the sentence the command is otherwise unable to say: *nothing here is broken and it is still not good enough.* A score derivable from the metrics alone — coverage %, complexity, file length, token coverage — is rejected and the unit re-scored; those are **inputs to a judgement, never the judgement**. Scored counts join the coverage ledger's arithmetic, and `scored N / M` with N < M blocks the run exactly as a bare `N/A` does.
> **`--plan`**: honours the universal handoff flag — see [`templates/snippets/plan-flag.md`](../templates/snippets/plan-flag.md). `/optimize <scope> --plan` runs the architectural diagnosis + tactical scan, writes the ranked fix-plan, and exits before any edit.

## What this does

**Single command. Make the codebase high-quality at the architectural AND tactical level.** Deep multi-agent diagnosis + foundation-first fixes + parallel tactical sweep. Whole project or scoped. **Stack-agnostic** — works on frontend (Vue / React / Svelte / Angular), backend (Node / Python / Go / Java / Ruby / .NET), data (SQL / migrations / pipelines), and mobile (iOS / Android / RN).

The agent:

1. **Diagnoses the bigger picture FIRST** — reads the codebase as a whole, builds dependency + responsibility maps, surfaces architectural smells. Decides which fixes are foundation-level (cascade impact across many findings) vs cosmetic.

   **Architectural detectors**:
   - **Layer violation** — UI doing DB queries; services importing UI primitives; core/ importing presentation; controllers doing business logic that belongs in services.
   - **Cyclic dependency** — module A → B → A loops.
   - **Bottleneck module** — every request flows through one module (single-point-of-N+1).
   - **God module** — ≥30 outward imports OR ≥500 LOC with mixed responsibilities.
   - **Anemic module** — only data, no behaviour (suggests merging into consumer or adding behaviour).
   - **Wrong-level responsibility** — fetching / validation / error handling / transformation at the wrong tier (e.g., component doing the work of a service).
   - **Cross-cutting duplication** — auth / logging / error handling / metrics / retries duplicated across modules instead of centralised.
   - **Missing abstraction** — ≥3 sites duplicating the same shape (begs for a shared primitive).

2. **Applies architectural foundations FIRST** — moves responsibility to the right layer, introduces shared abstractions, fixes layering, centralises cross-cutting concerns, splits god modules, decouples cycles — each only after the person picked it on its decision card (step 1.7). These are larger commits with bigger leverage.

3. **Re-detects tactical findings** — many findings dissolve automatically after architectural fixes (e.g., 47 N+1 queries become 22 after fetching moves to service layer; 5 dedup sites disappear once a shared primitive is introduced; 14 ad-hoc try/catch patches disappear once error middleware is centralised).

4. **Applies remaining tactical findings in parallel** for these classes:
   - **Clean code** — long functions, deep nesting, magic numbers, bad naming, redundant comments, comment-as-rename.
   - **Refactoring** — method extraction (≥30 lines OR cyclomatic ≥10 OR mixed responsibilities), conditional flattening (nesting ≥3 → guard clauses or polymorphism), parameter object (≥5 args, or 3+ args always travelling together), magic→constant, move-to-right-module, decompose long file (≥500 lines, mixed responsibilities), replace temp with query, replace loop with pipeline (manual `for` → `map`/`filter`/`reduce`), rename for clarity (single-letter / `data` / `tmp` / `info`), encapsulate exposed state.
   - **Clean architecture** — leftover layer violations, leaking abstractions, module/layer boundaries.
   - **SOLID** — dispatch via [`templates/governance/core-discipline.md`](../templates/governance/core-discipline.md) (linked packs hold SRP/OCP/LSP/ISP/DIP closure vocabulary — do not restate glossaries here).
   - **Performance** — N+1 queries, sequential awaits where parallelism is safe, sync HTTP in hot paths, missing cache at known-cacheable sites, missing index where query shape demands one, `SELECT *` consumed by < 5 fields, in-app filtering pushable to database.
   - **Render / rebuild waste** (`frontend-*` / `mobile-*` only) — oversized state scope (state at screen/page root re-rendering the whole subtree), side-effects in the build/render body, missing const / memo / stable subtree, per-item allocations in list hot paths (inline closures / style literals), unvirtualized lists, animation invalidating the whole tree, store over-invalidation (whole-store subscription where a selector exists). Fingerprints per `PROJECT_KIND`: `mobile-*` → `mobile/rules/render-discipline.md` (Flutter / RN / Compose / SwiftUI tables + the 8 detectors); `frontend-*` → frontend pack equivalents. Closure verbs: `scope-state-down`, `move-to-lifecycle`, `extract-const-subtree`, `memoize`, `virtualize-list`, `scope-animation`, `select-store-slice`; logic-in-view findings route to `/align` (layer violation, not memoization). Every fix ships with a before/after rebuild-count or frame-time measurement — no speculative memoization (blanket memo on cold paths is itself an over-abstraction finding).
   - **Dead code** — unused exports, unreachable branches, dead variables.
   - **Duplicated logic** — same code in N files (dedupes to introduced or existing shared helpers).
   - **Over-abstraction** — wrapper with one consumer (inline), useless `options: {foo?:bool}` where every caller passes the same value.

5. **Behaviour-preserving** for architectural moves and tactical structural fixes (clean code, refactoring, dead code, dedup, over-abstraction). Tests must stay green; observable behaviour unchanged.

6. **Behaviour-changing where safe** for perf fixes (parallelize, batch, cache; a cache the path does not have yet only after its card, step 6.5) — adds assertions in same commit.

Output: architectural fixes FIRST, then tactical findings, commits, diff stats, test status, perf wins (measured).

## When to use

- "Optimize the whole project." → `/optimize`
- "Optimize the orders module." → `/optimize the orders module`
- "Speed up the dashboard." → `/optimize the dashboard, focus on performance`
- "Clean up the auth flow." → `/optimize the auth flow`

## When NOT to use

- For UI/UX visual / design work → `/enhance-ui` or `/ui-sweep` when the ui-ux pack is installed, else `/polish`.
- For V1→V2 port → `/migrate` when the migration pack is installed; otherwise print `/setup-project --include=migration` and stop.
- For convention drift specifically (without perf) → `/align`.
- For new features / bug fixes → `/add-feature` / `/fix-bug`.

## Args

- `<scope>` (optional) — natural-language description OR explicit path. If omitted: whole project.

Examples:
```
/optimize                                          # whole project
/optimize the orders module                        # one module
/optimize the dashboard, focus on performance      # scoped + intent hint
/optimize <modules-root>/orders/                   # explicit path
/optimize "everything except tests and migrations" # exclusion-by-description
```

## What happens internally (silent)

Silent except the decision cards (steps 1.7 and 6.5): an architectural move or a new moving part is picked as the project's `askPolicy` says — by the person under `technical: ask`, by the card's `Recommend:` line under `technical: decide`, then listed in the end report for approval ([`decide-before-change.md`](../templates/snippets/decide-before-change.md) § 8, [`ask-policy.md`](../templates/snippets/ask-policy.md) § 3). A one-way or monthly-cost option is asked under any policy.

**Discipline:** MUST read [`templates/governance/core-discipline.md`](../templates/governance/core-discipline.md) before generating code fixes (SOLID + clean-code single source of truth).

1. **Phase 0 — Architectural diagnosis** (the bigger picture, dispatched via `architectural-diagnosis` skill in code-quality pack). Builds project-wide maps:
   - Dependency graph (modules → modules; flags cycles, bottlenecks).
   - Responsibility map (what each module owns; flags god modules, anemic modules).
   - Layer audit (which module imports across layers; flags layer violations).
   - Cross-cutting scan (auth / logging / error / metrics — centralised or duplicated?).
   - Repetition analysis (≥3 sites of same shape → missing-abstraction candidate).
   - Hotspots (`architectural-diagnosis` § 9) — churn × complexity per function, ranked against the repo's own distribution (`git log -L` fix share on the function's own lines); a hot, untested branch is pinned by `test-shield` before Phase 2 touches it. Thresholds are relative cut-offs, never fixed line counts.
   Emits internal `ai/optimize/_architecture-decisions.md` listing foundation-level fixes (cascade impact) vs cosmetic (would be tactical anyway). NOT shown to user.

1.5. **Phase 0.5 — test-shield (coverage gate)** (dispatched via `test-shield` skill in code-quality pack). Before any behaviour-preserving fix touches a branch, measure coverage of the in-scope set; for each touched-but-uncovered branch, pin current behaviour with a characterization test (`/add-test` when the testing pack is installed, else written in the project's own test style) BEFORE the fix, or mark the finding `blocked`. "Tests stay green" is only proof of preservation when a test exercises the touched branch. **Write the measured baseline percentage to `ai/optimize/_coverage-baseline`** — this is the artifact step 7's "coverage must not drop" compares against, and the validator reads it mechanically (`check_coverage_not_dropped`: after-coverage from the report's `Coverage:` line must be ≥ baseline). If the baseline file or the `Coverage:` line is absent the gate degrades to best-effort (agent-side) and only warns.

1.6. **Phase 0.6 — Characterize (behaviour baseline)**, before Phase 1's first edit (proposal §7 rule 1). test-shield pins the branches tests miss. This step records what the in-scope code *does*. Run the testing pack's `characterize` skill over the resolved scope, or reuse registry entries (`.claude/baselines/main/manifest.json`) whose `scope_paths` cover it. Then `bash .claude/scripts/baseline-capture.sh capture --paths=<scope paths>` writes `.claude/baselines/<pre-edit sha>/`. For a hot path a perf finding will claim, register a `performance` entry first (`profile-endpoint` / `lighthouse-ci` § Baseline registration). With the testing pack absent, the run summary says `Behaviour: not characterized (testing pack absent)`. Where they come from: `characterize` ships with the testing pack, `baseline-capture.sh` and `behavior-diff.py` with the repo baseline (`templates/repo-baseline/.claude/scripts/`), and `/setup-project` installs all three. An install made before them has none: the report says `Behaviour: not characterized (not installed — /setup-project --refresh)`.

1.7. **Decide — round 1, before Phase 1's first edit.** Each foundation move in `ai/optimize/_architecture-decisions.md` first survives [`refute-before-report.md`](../templates/snippets/refute-before-report.md) § 10 in a verifier that did not raise it. Each survivor becomes a decision card ([`decide-before-change.md`](../templates/snippets/decide-before-change.md)). Its evidence is the diagnosis's own measurement: the hotspot's churn × complexity and fix share, the cycle, the count of duplicated sites, the layer edges. Its options are leaving it, the smallest move that closes the measured problem, and the full move. `ai/optimize/decisions.md`, the other stores (`decide-before-change.md` § 9), and under `/task` the brief in the record folder, are read first: a move already decided, built or left as is, is matched by its key (`<change>:<target>`, never its `F-A` number) and not carded again unless its revisit trigger fired. The new cards are written there and shown together, and the run waits once for the person's picks (under `technical: decide`: takes each `Recommend:`, writes it as decided by the run, and lists it). Phase 1 applies only the picked options. A move left as is is recorded and dropped, and the tactical findings it would have dissolved stay in the scan. In a dispatched run (`drain=1`, or any `brief=approved` dispatch), no new card is decided here: Phase 1 applies only the moves already picked (in the store or the brief), each newly carded move is held out with the tactical work in the modules it would change, the rest of the run works on the current tree, and the run ends with `NEEDS_INPUT` and the new cards. A module with held work is marked `awaiting decision` in the progress file, not done, and any later run, plain or `--resume`, takes it first once its pick is in the store ([`decide-before-change.md`](../templates/snippets/decide-before-change.md) § 8).

2. **Phase 1 — Apply foundations FIRST** (architectural closure verbs):
   `move-responsibility`, `introduce-abstraction`, `fix-layering`, `centralize-cross-cutting`, `split-god-module`, `decouple-cycle`, `merge-anemic-module`. Each foundation fix gets one commit. Re-runs typecheck + scoped tests after each.

3. **Phase 2 — Tactical scan** (after foundations land). The tactical classes have code-quality owners, dispatched against the now-restructured tree: **dead code** → `dead-code-scan` (§ 1–§ 5; its Safe bucket is actionable, Investigate goes to `@dead-code-finder`); **duplication** → `duplication-scan` (identical clones whose canonical copy the project names → `dedupe`; a copy that diverged or a business rule implemented twice is behaviour-changing → `/quality-fix`, never `dedupe`); **long / complex functions** → `architectural-diagnosis` § 9 hotspots, so only hot functions become `refactoring-sweep` rows. When a `/quality-audit` report (`ai/audits/<date>-quality.md`) is newer than the scope's last commit, read its Dead code, Duplication and Architecture ledger rows instead of re-running those detectors, and leave its correctness rows (error handling, type safety, correctness smells, suppressions) to `/quality-fix` — `/optimize` preserves behaviour and does not close them. Then dispatch the remaining classes to their owners directly, never through align's dispatcher (align owns declared-convention drift, not SOLID or perf): **SOLID, over-abstraction and long or complex functions** → code-quality `architectural-diagnosis` (§ 4–§ 8 smells, § 9 hotspots) and `refactoring-sweep`; **performance** → the performance pack's detectors (`request-path-scan`, `caching-scan`, `memory-growth-scan`) and, for data access, the database pack's (`n-plus-one-scan`, `query-shape-scan`), each when its pack is installed — without it, the class prints `N/A (owner pack <x> not installed)` and only a baseline measured in Phase 0 can stand for it. Many earlier findings dissolve automatically.

4. **Resolve scope** — semantic resolution of description to source paths.

5. **Refute, then plan internally.** Every finding the fix wave will act on survives [`refute-before-report.md`](../templates/snippets/refute-before-report.md) first (data and performance classes: § 2 and the precedents; maintainability: § 10) in a verifier that did not raise it — a perf finding with no measured or estimated number, or a "god module" with no second cited site, is Refuted, not fixed. Reported findings follow [`posting-bar.md`](../templates/snippets/posting-bar.md). Then group remaining tactical findings by class + dependency. Foundation patterns within tactical (e.g., introduce shared helper before deduping consumers). NO phase output to user.

6. **Multi-agent parallel fix** — dispatch one agent per finding cluster. Each agent: re-detect → apply fix → verify → commit. Closure verbs:
   - **Refactoring** (via `refactoring-sweep` skill): `extract-method`, `extract-class`, `extract-param-object`, `flatten-conditional`, `move-to-module`, `replace-magic-with-constant`, `replace-temp-with-query`, `replace-loop-with-pipeline`, `rename`, `encapsulate`.
   - **Tactical**: `remove`, `inline`, `dedupe`, `replace-with-shared`.
   - **Performance** — for data-layer and runtime hotspots, dispatch the specialist that owns the detector and APPLY its proposal in-band rather than reimplementing inline: `performance-optimizer` (hot-path CPU / allocation / async), `query-optimizer` + `database-optimizer` (index / query-plan / N+1). These DB agents are **propose-only**; `/optimize` is the applier — it takes their index/migration proposal, runs the before/after query-plan, applies, and commits. Closure verbs: `parallelize`, `batch`, `cache-with-explicit-ttl`, `add-index`, `project-columns`, `push-down-filter`. **Algorithmic-complexity findings** — a slowness that is a *complexity-class* defect (accidental-quadratic, wrong-container, exponential recursion) rather than a measured constant-factor — are **out of `/optimize`'s lane**: route them to the algorithms pack when installed (`/analyze-complexity` is its whole-repo audit — `complexity-scan` detects and grades; `/design-algorithm --from-audit=<that report>` is the fixer; the `algorithm-designer` agent owns the complexity proof + correctness argument). Without the pack, performance `request-path-scan` §11 grades the class and `/perf-fix` fixes it. `/optimize` sees the structural symptom, not the asymptotic fix.
   - **Render waste** (`frontend-*` / `mobile-*`): `scope-state-down`, `move-to-lifecycle`, `extract-const-subtree`, `memoize`, `virtualize-list`, `scope-animation`, `select-store-slice` (per `mobile/rules/render-discipline.md` § The 8 detectors; measured rebuild-count / frame-time delta required).

6.5. **Decide — round 2, for what the scan found.** A wave finding whose closure is a decision is held out of the wave, not applied ([`decide-before-change.md`](../templates/snippets/decide-before-change.md) § 1). That covers a new cache (`cache-with-explicit-ttl` where no cache serves the path), an `add-index` on a populated table without a measured `WORTH IT` verdict, a migration that rewrites a populated table, a new dependency, and a production capacity value. After the wave, these are shown as cards in one round, with the measured baseline the finding already carries, after the same read of `ai/optimize/decisions.md` as round 1. The picked options are then built as a second, short wave under the same gates (step 7). With nothing held out, there is no round 2. In any run, direct or dispatched, a module with a held finding that has no pick yet is marked `awaiting decision` in the progress file, never `done`. In a dispatched run, round 2 builds the findings already picked and returns the new cards as `NEEDS_INPUT`, like round 1.

7. **Verify continuously** — lint + typecheck + scoped tests after each fix. **Coverage must not drop** — enforced mechanically by the validator (`check_coverage_not_dropped`) against the `ai/optimize/_coverage-baseline` written in Phase 0.5; degrades to best-effort warn if the baseline / `Coverage:` line is missing. Behaviour-preserving for all structural fixes (architectural moves, refactoring, dead code, dedup, over-abstraction); perf fixes ship with assertions + before/after measurement (a measured `baseline:` + `after:` pair recorded in `findings/<id>.md` — the validator rejects perf rows without one). **After Phase 1 and again after the fix wave**, `python3 .claude/scripts/behavior-diff.py --gate=G14 --base=<pre-edit sha>` must PASS. A DIFF on a structural fix means it changed behaviour: that finding halts and is reverted or re-classified, and the baseline is never re-recorded. **A perf claim goes through G4**: `behavior-diff.py --gate=G4` runs `perf-compare.py` with base and head interleaved, ≥10 runs a side (`THR-PERF-REGRESSION`). The `baseline:` / `after:` pair is that run's medians, and the claim carries the verdict. One before run and one after run is not a perf claim. `TOO-NOISY` and the other refusals are reported under `Not validated:`, never as wins.

8. **Self-resolve common questions** — closure verbs are mechanical. Agent doesn't ask permission per fix. A decision is not a question to self-resolve: it goes through its card (steps 1.7 and 6.5), picked as `askPolicy` `technical` says.

9. **Halt only on genuine blockers**:
   - Architectural move would change observable behaviour where it must be preserved (re-classify as refactor; user decides).
   - Not a halt: a fix that needs a primitive the project lacks (e.g., caching with no cache primitive). Such a fix is a decision (round 2, step 6.5); once picked, the option builds the primitive in the project's own shape, with its ADR, and declares it in the same commit: its `_extracted-idioms.md` entry and an `ai/declared-idioms.md` row of kind `service` (`decide-before-change.md` § 10).
   - **New dependency required for a perf fix** — a fix that pulls in a package the project doesn't already use (caching client, faster parser, a utility lib for one micro-opt) is held for round 2 (step 6.5). Its card carries the dependency review (maintenance / license / size / supply-chain) in its risks, and an already-present primitive or the stdlib as an option; a 2% perf win is rarely worth a new transitive tree. Decision recorded in `ai/optimize/decisions.md` and the run summary; a picked dependency is a moving part, so it also gets an ADR ([`decide-before-change.md`](../templates/snippets/decide-before-change.md) § 9).
   - Security-sensitive change beyond mechanical fix.
   - Cyclic dependency that requires multi-PR decoupling (surfaces a small plan).
   - Otherwise: just optimize.

10. **Skip findings that aren't load-bearing** — clean-code findings in test fixtures / one-time scripts skip; only ship-path code gets optimized.

11. **Boot-check (final)** — dispatch the `smoke-verify` skill (code-quality pack) after the last commit. A green suite doesn't prove the app starts; smoke-verify boots it per `PROJECT_KIND` (dev server / server + health probe / CLI / library import) and HALTS if it doesn't come up — catching DI / route-registration / import-cycle breaks no unit test covers. Skippable with `--no-boot-check` for pure libraries. **The result MUST be recorded in the run summary as a `boot-check: pass` or `boot-check: skipped(<reason>)` line** — a skip is never silent. When skipped, the reason ALSO goes under `Not validated:` (the validator enforces both: presence of the line, and that a skip is surfaced as negative space). See `validate-optimize-artifacts.sh § check_boot_check_record`.

## Phase 3.5 — Handoff (`--plan` only)

`--plan` is **not** a louder `--dry-run`. It runs Phase 0 (architectural diagnosis) and the Phase 2 tactical scan above, makes **no edit**, and writes a plan file that `/execute-plan` — or any other tool, or a human — can implement later.

1. **Read-only phases only.** No foundation fix and no tactical fix is applied, Phase 0.6's capture is not taken (the executor takes it before its first edit), nothing is committed but the decision store (one `chore(decision)` commit, by name, when a pick was written), and `ai/optimize/ledger.md` is not advanced. The Phase-0 diagnosis still runs in full — it is what makes the plan worth handing off — and its findings are written into the plan, not into `ai/optimize/_architecture-decisions.md` as a run artifact. The decision cards of both rounds (steps 1.7 and 6.5) are shown in one round before the plan is written. A picked option becomes Steps, and its pick is written to `ai/optimize/decisions.md`, the one write a plan run makes; an unanswered card is a `## Known unknowns` row reading `Decide first:`, never a Step, and the tactical clusters in the modules it would move go there with it ([`plan-flag.md`](../templates/snippets/plan-flag.md)).
2. **Expand the internal plan into the canonical handoff format.** All **eight** headers are mandatory — `## Goal` / `## Context` / `## Inputs` / `## Outputs` / `## Constraints` / `## Steps` / `## Verification` / `## Status` — plus the `Plan ID`. `/execute-plan` halts on a file missing any one of them ([`templates/repo-baseline/.claude/commands/execute-plan.md`](../templates/repo-baseline/.claude/commands/execute-plan.md) § Mechanical halt), so an eight-header file is the contract, not a nicety. `## Approach` and `## Known unknowns` are accepted optional extras.
3. **Map this command's own vocabulary onto those headers.** Foundation fixes lead `## Steps` in dependency order, tactical clusters follow; touched modules become `## Outputs` (a module only an unpicked card touches is not one); "behaviour-preserving for structural fixes", "every perf claim ships a baseline + post-fix number", "coverage must not drop" and "behaviour preserved = G14 PASS against the Phase 0.6 capture" become `## Constraints`. The measured `## Verification` commands are the project's lint, typecheck and test, `behavior-diff.py --gate=G14`, and for each perf step the registered G4 entry it must clear.
4. **Write** to `.claude/plans/optimize-<short-slug>-<YYYYMMDD-HHmm>.md`, **print** path + Plan ID + a one-line summary, and **exit before Phase 4 (Generate)** — nothing edited, nothing committed but that decision-store commit, no changelog entry.

Full flag contract: [`templates/snippets/plan-flag.md`](../templates/snippets/plan-flag.md). Field-by-field format: [`templates/canonical-command-template.md`](../templates/canonical-command-template.md) § "Phase 3.5 — Handoff".

## Progress tracking (multi-day workflow)

Single source of truth: **`ai/optimize/progress.md`**.

### How it works

- **First run** → builds module inventory + writes progress file (all `pending`). Runs first module.
- **Subsequent runs** → reads progress file, takes first a module `awaiting decision` whose pick is now in `ai/optimize/decisions.md`, then the next `pending` module (or use `<scope>` to override). Already-`done` modules skipped.
- **`/optimize --status`** → read-only progress; no work.

### Progress file shape

```markdown
# Optimize progress

Started: 2026-05-02
Codebase: <project-root>/src/

## Summary
- Total areas:   22 modules + shared/ + core/
- Done:           4
- In progress:    1
- Awaiting decision: 1
- Pending:       18
- Blocked:        0

## Areas

### profile [done] (2026-05-02, 12m)
- Files walked: 28
- Findings closed: 24 / 27
- Decisions: 3 cards in round 2 (ai/optimize/decisions.md) — 2 built, 1 left as is
- Commits: 24
- Diff: -344 lines
- Perf wins: listProfile() 200ms → 35ms p95

### notifications [done] (2026-05-02, 8m)
- Files walked: 14
- Findings closed: 18 / 18
- Commits: 18
- Diff: -127 lines

### orders [in-progress]
- Started: 2026-05-03 09:00
- Paused at: 18 of 32 files
- Reason: time-boxed

### billing [awaiting decision]
- Card: `split-module:src/billing` (ai/optimize/decisions.md) — no pick yet; its tactical work is held with it

### inventory [pending]
### page-builder [pending]
... (16 more)
```

### Daily workflow

```
Day 1:  /optimize               # first run — picks first module
Day 2:  /optimize               # next pending module
Day 3:  /optimize --status      # check overall progress
        /optimize               # continue
...
```

Overrides:
```
/optimize the orders module     # specific area, skips ahead
/optimize --status              # progress report only
/optimize --resume              # pick up in-progress module, then any `awaiting decision` module whose pick is in
/optimize --reset profile       # re-run profile from scratch
/optimize --refresh             # RE-SCAN codebase, MERGE into existing progress.md
                                #   - If progress.md missing: builds it from scratch (same as first run)
                                #   - If progress.md exists:
                                #     * new areas (modules added since last scan) → appended as `pending`
                                #     * missing areas (modules removed/renamed) → marked `archived` (kept for history)
                                #     * existing rows (done / in-progress / awaiting decision / blocked / pending) → preserved untouched
                                #   - Updates Summary counts to reflect new totals
                                #   - NO fix work performed; safe to run anytime
/optimize --ignore-ledger       # TRULY FRESH SCAN — act as if no optimize was ever done
                                #   - Backs up ai/optimize/* (ledger, _architecture-decisions, progress) to *-<iso>.bak.md
                                #   - Keeps ai/optimize/decisions.md in place: the person's picks are not findings
                                #   - Re-discovers modules + dependency graph + responsibility map from source
                                #   - Re-runs Phase 0 (architectural diagnosis) from scratch
                                #   - Re-runs Phase 2 (tactical sweep) on every discovered module
                                #   - WRITES new ledger + architecture-decisions + final-report at end
                                #   - KEEPS ADR pre-check (intentional architectural decisions preserved)
                                #   - IMPLIES --re-audit semantics on every row
                                #   - Combinable with <scope>: /optimize the orders module --ignore-ledger
                                #   - Use when: absolute belt-and-braces; suspect original sweep was incomplete; project structure changed substantially
/optimize --re-audit            # IGNORE cached verdicts; re-detect EVERY area
                                #   - Discards `verified` / `done` rows in the optimize ledger (if any)
                                #   - Re-runs Phase 0 (architectural diagnosis) + Phase 2 (tactical) on every area
                                #   - Rows that re-verify clean stay `verified`; rows with reappearing fingerprints flip to `halted` and re-fix in same run
                                #   - Use when: project changed since last sweep OR detector improvements OR you suspect drift
                                #   - Combinable with <scope>: /optimize the orders module --re-audit
/optimize --restart             # WIPE progress, start over from the beginning
                                #   - Backs up current progress to ai/optimize/progress-<iso>.bak.md
                                #   - Resets every area to pending
                                #   - Begins with the first pending area
                                #   - Does NOT revert any commits already made (use git for that)
                                #   - For "ignore everything AND re-audit", combine: /optimize --restart --re-audit
```

## What you see (output)

Backend example (a REST API module):

```
Optimization complete

Scope:               the orders module (backend-nest)
Architectural fixes: 3
  Moved DB queries from controllers → OrderRepository (eliminated 22 N+1 patterns + 8 raw query duplicates)
  Introduced PaginationStrategy abstraction (eliminated 5 dedup sites)
  Centralized error-handling middleware (eliminated 14 ad-hoc try/catch patches)
Decisions:           4 cards (ai/optimize/decisions.md) — 3 built, 1 left as is (split OrderService: fill-in)

Tactical findings closed: 18 (down from 67 — 49 dissolved by foundations)
  refactoring:           7 (extract-method ×4, flatten-conditional ×2, replace-magic ×1)
  performance:           4 (sequential awaits → parallel; SELECT * → projected)
  duplicated-logic:      3 (dedupe to introduced abstractions)
  dead-code:             4 (unused exports removed)

Commits:             21 (3 architectural + 18 tactical)
Diff:                +312 / -1894 = -1582 lines
Tests:               298/298 passing
Coverage:            84.1% → 84.5% (no regression)
Behaviour:           G14 PASS — 4 entries same (characterize 3, api-contract 1)
Wall-clock:          18m 47s

Perf wins (measured, G4 — 10 runs/side interleaved):
  POST /orders p95: 410ms → 95ms (-77%, IMPROVEMENT)
  GET /orders/:id p95: 220ms → 38ms (-83%, IMPROVEMENT)

Skipped (test fixtures): 12 findings

boot-check:          pass (dev server + /health probe)
Not validated:       load test at production RPS (no load-test env) — perf wins measured at dev concurrency
Risks:               PaginationStrategy touches every list endpoint — staging smoke pass recommended
Revert:              git revert <first-sha>..<last-sha>  (architectural commits land first — revert tactical-only range to keep foundations)

Next: /review-changes (independent pass before merge)  OR  /optimize the next module  OR  inspect commits via git log --oneline
```

Frontend example (any frontend stack — concrete primitive names depend on framework: composable / hook / store / service / etc.):

```
Optimization complete

Scope:               the orders module (frontend-*)
Architectural fixes: 2
  Moved data-fetching from page components → OrderService data-access primitive (eliminated 8 N+1 patterns)
  Introduced shared pagination primitive (eliminated 4 dedup sites + 2 inconsistent loaders)

Tactical findings closed: 14 (down from 36 — 22 dissolved by foundations)
  refactoring:           5 (extract-shared-primitive ×2, flatten-conditional ×2, rename ×1)
  duplicated-logic:      4 (dedupe to introduced shared primitive)
  dead-code:             3 (unused exports + dead branches)
  over-abstraction:      2 (single-consumer wrappers inlined)

Commits:             16 (2 architectural + 14 tactical)
Diff:                +189 / -847 = -658 lines
Tests:               124/124 passing
Bundle delta:        -2.1% (smaller)
Wall-clock:          11m 23s

boot-check:          pass (dev server booted, route smoke ok)
Skipped (test fixtures): 7 findings
```

Data-layer example (migrations + queries):

```
Optimization complete

Scope:               the analytics schema (data)
Architectural fixes: 1
  Split AnalyticsRepository (god class, 38 methods) → 4 responsibility-aligned repos (Events / Sessions / Funnels / Cohorts)

Tactical findings closed: 11
  performance:           5 (added 3 covering indexes; replaced 2 N+1 join patterns; pushed 1 in-app filter to DB)
  refactoring:           3 (extract-method ×2, replace-magic-with-constant ×1)
  dead-code:             3 (unused materialized view + 2 unused columns)

Commits:             12
Perf wins (measured):
  funnel_query_p95: 4.2s → 280ms (-93%)
  cohort_export_p95: 18s → 4s (-78%)

boot-check:          skipped(data-only schema change — no app boot surface)
Not validated:       boot-check skipped (data-only schema change); full suite + EXPLAIN ANALYZE on prod-sized snapshot ran
Risks:               dropped columns are in last night's backup until <date> — restore window closes then
Revert:              git revert <first-sha>..<last-sha>  (index migrations are reversible; see down() in each)
```

## What you DON'T see

- "Phase 3 of 7"
- "Tier promotion needed"
- "Halt: gap-count parity 7/8 — re-run"
- "Ledger updated to status: verified"
- "Per-tier artifact set incomplete"

All internal. Just results.

## Optional flags

- `--plan` — **handoff mode**: run the read-only phases, write the eight-header plan file to `.claude/plans/`, print the Plan ID, exit before any edit (see § Phase 3.5 — Handoff). Distinct from `--dry-run`, which previews to the terminal and writes no file at all.
- `--dry-run` — show what would be optimized, no edits.
- `--strict` — forwarded to **`validate-optimize-artifacts.sh`**: Phase 0 must reference `_extracted-idioms.md`; **`ai/optimize/ledger.md`** required unconditionally (even for a no-fix audit). **Note: the ledger is already MANDATORY without `--strict` for any run that fixed findings** — it is the only re-detect proof surface, so the validator fails when `findings/*.md` exist but no ledger does. `--strict` only extends that requirement to runs that fixed nothing.
- `--quiet` — forwarded to **`validate-optimize-artifacts.sh`** (`-q`) when invoking the validator from hooks / CI.
- `--allow-dirty` — proceed with uncommitted changes.
- `--max-parallel=<N>` — cap concurrent dispatch (default: 5). Every parallel wave follows [`templates/snippets/agent-fanout.md`](../templates/snippets/agent-fanout.md): findings appended per agent as found, shared state (git, shared DB, generated files) left to the orchestrator, the cap dropped to 3 near the usage limit, a dead agent's files and worktree read before re-dispatch.
- `--focus=<list>` — narrow the **tactical** classes (e.g., `--focus=performance,dead-code`). Default: all classes. **`--focus` narrows the tactical sweep only — Phase 0 architectural diagnosis ALWAYS runs in full and stays gated by the validator regardless of `--focus`.** You cannot use `--focus` to skip the bigger-picture scan; it only trims which tactical fix classes the parallel wave touches.
- `--exclude=<scope>` — exclude areas (e.g., `--exclude=tests,migrations,_examples`).
- `--surface-blockers` — show all halted findings, not just the summary.

## Pre-requisites

- `_extracted-idioms.md` OR `codebase-profile.md` populated.
- Mechanical CI green.
- Working tree clean (or `--allow-dirty`).

## Final report contract

Every run that produces `ai/optimize/final-report.md` MUST end with an **`## Actionable next steps`** section per `~/.claude/templates/snippets/actionable-next-steps.md`. Every deferred / out-of-scope / "consider doing this" finding gets one paste-ready follow-up command (a command whose pack is not installed is written as `/setup-project --include=<pack>` first, else the command itself) — comment line (WHAT + WHY + scope) + exact command + sorted by leverage. The validator's `check_actionable_next_steps` reports a failure when the section is missing OR when a deferral is described in prose without a corresponding paste-ready command line — surfaced only when the agent runs `validate-optimize-artifacts.sh` (agent-side discipline; the run does not invoke it automatically). Routes deferrals to receivers (`/refactor` for god files with `--focus=<refactoring-sweep verb>`, `/polish` for visual deferrals, `/add-test` / `/add-adr` / `/add-ci` for follow-ups).

Then the leftovers go to the board, on the person's word, never on the run's own (`actionable-next-steps.md` § *Nothing it did not fix stays in the report alone*): the run prepares `/task add ai/optimize/final-report.md` and asks once.

## Hard rules (internal)

Applied silently per the discipline:
- **Validator run is agent-side discipline (not an automated gate).** *(Checks live in `validate-optimize-artifacts.sh`: Phase 0 blocks + citations + hand-waves + oracle; ledger + `--strict`; perf-measurement + coverage + boot-check. None fire unless the agent runs the script.)* After Phase 0 produces `ai/optimize/_architecture-decisions.md`, the agent SHOULD run `~/.claude/scripts/validate-optimize-artifacts.sh` and act on its result — the multi-agent run does NOT invoke the validator for you, so nothing halts the run automatically. The validator reports a failure if the four evidence blocks (Dependency map / Responsibility map / Layer attribution / Detector run) are missing or empty, if detectors report zero modules scanned, if any `### F-A-*` lacks `<path:line>`, or if hand-waves are present (see `validate-optimize-artifacts.sh`: `check_phase_0_blocks_nonempty`, `check_per_finding_citations_phase0`, `check_no_handwaves_file`). It also reports a failure on:
  - **Measurement gate** (`check_perf_measurement_row` + `check_perf_claims_final_report`): any ledger row with `class: performance` (or `render-waste`) MUST carry a measured `baseline:` AND `after:` pair (or an `N ms → M ms`-style measured pair) in its `findings/<id>.md`; and any perf claim in `final-report.md` (`perf-win:` / `p95` / `latency` / `throughput`) MUST be backed by a measured pair. Perf claims lacking a measured pair are rejected.
  - **Coverage gate** (`check_coverage_not_dropped`): after-coverage (report `Coverage:` line) must be ≥ the `ai/optimize/_coverage-baseline` from Phase 0.5; warn-only if either surface is absent.
  - **Boot-check record** (`check_boot_check_record`): a `boot-check: pass | skipped(<reason>)` line must be present; a skip must also appear under `Not validated:`.
  - **Re-detect parity** (`check_gap_count_parity`): runs whenever the ledger exists (not behind `--strict`); the ledger is MANDATORY when findings were fixed.

  **`--strict`** also requires the idioms oracle to be referenced and requires `ai/optimize/ledger.md` even for no-fix runs. On a reported failure the agent should re-emit the diagnosis before advancing. Without this discipline, Phase 0 can produce a summary diagnosis instead of an actual scan — the F039 anti-Trusted-Summary recurrence applied to /optimize — so the protection only holds when the agent actually runs the script.
- **Final report MUST end with paste-ready next steps.** *(Checked by `validate-optimize-artifacts.sh § check_actionable_next_steps` — agent-side; surfaced only when the agent runs the validator.)* Per `actionable-next-steps.md` snippet contract; reports a failure when missing or when deferrals are described without commands.
- **Honesty clause in the summary block is mandatory.** The lines `boot-check:` / `Not validated:` / `Risks:` / `Revert:` close every run summary. The agent MUST record `boot-check: pass | skipped(<reason>)` (mechanical — `check_boot_check_record`; a skip must also be named under `Not validated:`), MUST name validation that did NOT run (load tests, prod-sized data, environments unavailable) or state `none — <what fully ran>`. `Tests: N/N passing` alone hides the negative space — the same failure mode as the Trusted Summary. `Revert:` gives the exact git command for this run's commit range.
- **Refute before fixing.** *(Agent-side — `refute-before-report.md`.)* The agent that detected a finding never clears it; an unverified candidate is never fixed.
- **Architectural diagnosis ALWAYS runs first**. *(Agent-side orchestration.)* Tactical fixes are skipped on findings that would dissolve under a foundation fix; the person picks the foundation on its decision card (step 1.7).
- **Foundation-first ordering**: architectural commits land before tactical commits. The architecture-decisions document records the order + rationale. *(Agent-side.)*
- Closure verbs from a closed vocabulary (no new abstractions invented; `introduce-abstraction` only applies when ≥3 sites duplicate the same shape). *(Agent-side.)*
- Net-lines ≤ 0 for tactical structural fixes; refactoring class allowed small +/- but cites why; architectural fixes net-lines budgeted (move-responsibility may +N then -2N when consumer code shrinks). *(Structural rows: mechanical when `--phase-base` + git commits match `<id>:` / `optimize/<id>:` — else warn-only.)*
- Behaviour preserved (lint, typecheck, scoped tests, coverage all green) for ALL structural + refactoring + dead-code + dedup + over-abstraction fixes. *(Agent-side verification.)*
- **Preservation and perf wins are gate verdicts.** G14 PASS against the Phase 0.6 capture, and G4 for every perf claim. *(Mechanical: `behavior-diff.py`; `test-integrity.py` fails a baseline rewrite that no acceptance criterion declares.)* Without a capture the summary says `Behaviour: not characterized (<reason>)`, never "preserved".
- Re-detect after each fix; gap-count parity (`gaps_in == gaps_closed`) before the row advances. *(Mechanical for terminal ledger statuses — runs whenever the ledger exists, NOT gated behind `--strict`.)* **The ledger is MANDATORY for any run that fixes findings** — it is the only surface that proves re-detect happened. A run that fixed findings (`findings/*.md` present) with no ledger fails the validator (`ledger MANDATORY`). A non-empty ledger that parses to zero rows (e.g. indented YAML) warns rather than silently passing.
- One commit per finding (architectural or tactical). *(Agent-side.)*
- Security findings always ship with assertions (test added in same commit). *(Agent-side.)*
- **Performance findings always ship with a measured baseline + post-fix `after` pair.** *(Mechanical — `validate-optimize-artifacts.sh § check_perf_measurement_row` for `class: performance` / `render-waste` rows; `§ check_perf_claims_final_report` for perf claims in the report.)* Record both as `baseline:` / `after:` tokens (or an `N ms → M ms` measured pair) in `findings/<id>.md`. No perf claim ships without a measured pair — the validator rejects it.
- **No silent new dependency.** A perf fix that adds a package the project doesn't already use is held for its decision card (step 6.5), with the dependency review in the card's risks; prefer an already-present primitive. *(Agent-side.)*
- **Dispatched by `/task`** (`card=`, `record=`): the card's run record goes into `record=` as the run goes ([`card-run-record.md`](../templates/snippets/card-run-record.md)). `run.json` carries the tier (`standard`, or `heavy` when a foundation move or a populated-table migration is picked — an `/optimize` card is never trivial), its reason and the `dispatch` from `brief.md`'s last `dispatched:` line; `design.md` holds the picked moves in foundation-first order, what each keeps (the G14 entry or test) and what is measured before and after, and `plan-critic` (delivery pack) reads it before Phase 1's first edit, its output stamped by `persist-review.sh`; `review.md` holds every finding of the one review rule's reviewers (§ 5 there: `code-reviewer`, `test-reviewer` and the reviewer of every area the diff touches), each one's the reviewer's own output as `persist-review.sh` stamps it under `ai/runs/<run_id>/reviews/<agent>-<lens>.json` (the reviewer is dispatched with the Agent tool, briefed with the run's `run_id`, and ends with its `refract/findings/v1` object), read there by the closure check, each finding with its outcome. On a resume (`--resume=<run-id>` or `resume=1`) the command appends to the record — new stages, new findings, a new `review` stage after a fix — and never reopens or rewrites what is there. *(Mechanical: `requirements-check.py` refuses the card without them.)*

User sees the result, not the policing.

## Failure modes

- **No findings detected** → outputs "Codebase already optimized for the requested classes; nothing to do."
- **Pre-flight red** → halts; surfaces what to fix.
- **All findings blocked** → halts; surfaces the blockers list.
- **Behaviour change risk** (e.g., a `parallelize` would race against shared state) → that finding skips with note; rest continue.

## Related (advanced)

For specialist or class-specific runs, the existing detailed surfaces still exist:
- `/perf-audit` — perf-only deep audit (performance pack).
- `/profile-perf` — runtime profile capture (performance pack).
- `/simplify` — code simplification command (code-quality pack).
- `/check-health` — read-only quality + boundary audit (code-quality pack).
- `/quality-audit` — read-only code-quality audit with a fixed class ledger (code-quality pack); `/quality-fix` closes its correctness findings.
- `architectural-diagnosis` skill — import-graph lanes, layer / cycle / god-module detection, § 9 churn × complexity hotspots.
- `refactoring-sweep` skill — tactical close-out (clean code / SOLID / dedup).
- `dead-code-scan` skill — dead-code detection: unused files and exports, unreachable statements, dead flag branches, each with a removal proof.
- `duplication-scan` skill — divergent copies and one business rule implemented twice, each with a divergence test.
- `/db-audit` — database-only.

`/optimize` dispatches these internally with sensible defaults.
