---
name: align-guardrails
description: "Pattern: Align guardrails (the eight guards that bound a sweep, how a result comes to count, and the named anti-patterns an audit cites)"
kind: ai-pattern
pack: align
---

# Pattern: Align guardrails

> **Hard rule:** a guard that fires prints its line, and an anti-pattern is called by its name from this page. A guard shrinks what was looked at; it never turns a failure into a pass. A capped or skipped class prints `N/A`, `blocked`, `NOT RUN` or `Live, unreviewed`, never `checked (0)`.

Opened when a guard fires, a row needs approval, a tier changes, or an audit names a failure. A two-row `/align-recheck` does not need it.

> **Project-specific block** (filled by setup from `.claude/_extracted-codebase.md` and `ai/conventions.md`)
>
> - **Threshold overrides**: `ai/conventions.md § Align`; cite an override by name when it applies. No file: use the default and say so.
> - **Skip list**: `<extracted>` (default: the project's lint, format and git ignore files).
> - **Test runner and flake retry**: `<extracted>` (default: the project's test command, one retry).

## The eight realism guards

| # | Guard | Fires when (default) | Line to print |
|---|---|---|---|
| 1 | **Scope cap** | one class has over 200 rows in a scan (`--first-run`: 20) | `GUARD scope-cap — <AL id>: <N> hits, capped at <cap>; remainder deferred to ai/align/_deferred.md and printed Live, unreviewed` |
| 2 | **Batch ceiling** | a phase has over 12 rows | `GUARD batch-ceiling — phase <N>: <N> rows, ceiling 12; excess routed to phase <N+1>` |
| 3 | **Skip-list honoring** | a hit is in ignored, vendored, generated or built files | `GUARD skip-list — <N> hits suppressed under <pattern>` |
| 4 | **Mechanical-red short-circuit** | lint, types, build or tests already fail at HEAD | `GUARD mechanical-red — <command> exits <code> at HEAD; sweep refuses to start`. **Halts** |
| 5 | **Oracle-absence fallback** | an oracle input is missing: the next source is used; none at all makes every class N/A. Never a halt | `GUARD oracle-absence — inventory <file used>; <AL ids> N/A (no declared <x>); <N> classes ran` |
| 6 | **Dirty-tree behaviour** | `git status --porcelain` is not empty | `GUARD dirty-tree — <N> modified paths; <scan: proceeding, evidence pinned at HEAD \| gate: REFUSE>`. A scan runs; phase, fast and gate **refuse** |
| 7 | **Flaky-test quarantine** | a test fails, then passes on its one retry | `GUARD flaky-quarantine — <test-id> flipped on retry; row <id> verified excluding it; NOT a green suite` |
| 8 | **Large-file sampling** | a file is over 2,000 lines | `GUARD large-file-sampling — <path>: <N> lines, read <ranges>; rows from this file are marked partial-read` |

`/align-scan` uses 1, 3, 5, 6 and 8; plan and replan 2; phase and fast 4, 6 and 7; the gate refuses on 4 and 6.

## Supporting mechanisms

### Coverage tolerance
A drop within ±0.5 points is noise (`ai/conventions.md § Coverage` may change it). Beyond it is a halt: a branch that mattered went. No script checks this.

### Parallel race serialization (per-file lock)
A row starts only when none of its `scope` files is held by a running row; it frees them when it ends. **A heavy row runs alone.** Afterwards, two commits of one wave touching one file is a halt. No script checks this.

### Baseline capture fallback
Only for a speed or data row closed here because the owner pack is absent and the oracle names the idiom. Its baseline is a committed test that fails before the fix and passes after (`proof-oracles.md` § Query-count scaling). A number in `notes` is not one; gate check 17 refuses it.

### Reviewer-approval mechanism (heavy rows)
1. The fix runs and is verified; the row becomes `pending-review`, not `fixed`. `ai/align/halts/<id>-pending-review.md` says who reviews, what to check and how to approve. The phase goes on.
2. The reviewer reads that and `ai/align/impact/<id>.md`, then writes `reviewer_approval: <name>@<iso>` in the row and commits it.
3. The next `/align-gate` moves it to `verified`.

Reviewer: `--reviewer=<name>`, else `CODEOWNERS`, else `default_reviewer:` in `_anchors.md`, else halt with "manual review required". After `--review-timeout=` (7 days) it stays pending and `/align-status --blockers` shows it. Time never approves.

`approval:` is another thing: it signs a VC row's **visible change**, at any tier, after a person saw the images. An agent writes neither field, and one written in the fix commit is refused.

### Mid-sweep tier promotion
A row turns out larger than its tier: stop it at DECIDE and ask for `/align-promote-tier <id> <tier>`. A gate row (AL-15) or a VC row on a shared component never drops below heavy.

### Idiom-drift propagation
An oracle file changed since the scan: the scan report lists the rows that cite it. Check them again with `/align-recheck` or `/align-replan --include-drifted`; never flip them automatically. A `verified` row returns to `detected` only when its quote or idiom really changed.

## Named anti-patterns

| Name | What it is | Caught by |
|---|---|---|
| **Refactor in Disguise** | a fix adds an abstraction, renames a public or wire name, or changes behaviour | `check_no_new_symbols`; gate 4, 13 |
| **Trusted Summary** | "looks off-convention" with no line | `check_evidence_resolves`; halt 1 |
| **Invented Convention** | the quote is paraphrased or not there | `check_oracle_cited`; L0; halt 3 |
| **Majority Vote** | a common shape, or a generated line, enforced as a rule | AL-02; `pending-ratification` |
| **Hand-waved Finding** | "several deep imports" | `check_no_handwaves`; halt 2 |
| **Net-Positive Cleanup** | a structural row that adds lines: imported the helper, kept the copy | `check_net_lines_structural`; halt 5 |
| **Bundled Phase**, **Cross-Class Phase** | many classes, or EQ with FN and VC, in one phase | `/align-plan`; review |
| **Stale Ledger** | code fixed, row not moved | gate 1; ledger auditor |
| **Oracle Drift** | the fix edits the oracle to suit itself | `check_oracle_unmodified`; gate 17 |
| **Two-Way Swap** | one value, two replacements | `consistency`; gate 7 (AL-33) |
| **Snapshot Re-record** | a snapshot, test or lint config changed with the fix | `lock-paths`, `lock-count`; gate 8 |
| **Self-Signed Visual** | an agent wrote `approval:` | `check_vc_approval`; gate 13 |
| **Vacuous Clean** | a rule that matched 0 files called clean | `vacuous`; gate 11 |
| **Eternal Phase** | rows keep joining a phase | guard 2 |
| **Re-Detection Skip** | `fixed` without searching again | `redetect`; gate 6 |
| **Silent Coverage Drop** | a used branch removed, tests still green | gate 15 |
| **Reinvented Idiom in Functional Verb** | a new gate or helper where one is declared | `check_added_lines_cite_idioms`; halts 6, 9, 10 |
| **Absorbed Owner Row**, **Bare Security Fix** | a security, speed, data or quality row closed here | `check_owner_routed`; gate 17 |
| **Hopeful Perf Fix** | no measured baseline test | `check_perf_baseline_present`; gate 17 |
| **Lockfile-Only Bump** | `bump-dep` without the full tests | L9, L12 |
| **Tier Demotion** | a gate row made lighter | `/align-promote-tier`; gate 16 |
| **Behaviour Change Conflation** | a gate added inside a commit of equal swaps | one row per commit; L4 |
| **Frontend Regression Skip** | a visual difference waved through | L10; gate 13 |
| **Idiom Inventory Gap** | rows keep halting on one undeclared idiom: declare or build it once (`decide-before-change.md` § 10) | ledger auditor, 3 rows with one reason |
| **Silent Park** | parked with no date, and the high-row clock stops | parked SLA; `/align-final` |

## Anti-bloat merge gates

- **Code edits are the deliverable.** A trivial row has no rationale: verb, evidence and quote are enough (`notes` ≤ 200 characters).
- **Only the 21 verbs** (`align-discipline-full.md` halt 4). Another verb means it is not an align row. No verb adds an abstraction the oracle does not name.
- **Net lines.** Structural rows: ≤ 0 each and together, the first shared import excepted. Functional rows: about 2 to 10 lines, each block citing its idiom. A phase may grow only through functional rows.
- **Every place is listed.** Eight raw imports are eight `file:line` values, never "about eight".
- **One agent by default;** parallel ones share one context blob.
- **No evidence or no resolving oracle: no row.**

## Enforcement — gate behaviour, SLA clocks, anti-pattern → check

- `/align-gate` runs 17 checks (the table is in `align-gate-auditor`) and refuses on any failure, a needed check that is `NOT RUN` included.
- **Clocks:** `in-progress` over 7 days is stalled; a HIGH row halted over 24 hours is escalated. The full table is in `align-ledger-auditor`.
- `validate-align-artifacts.sh` runs the `check_*` names above, per row and per run (plus `check_closure_verb_in_vocab`, `check_scope_boundary`, `check_al_class`, `check_proof_class`, `check_side_state`, `check_scan_report_evidence`, `check_progress_ledger_reconciliation`, `check_actionable_next_steps`). `align-sweep-gate.py` runs `scope`, `redetect`, `consistency`, `lock-paths`, `lock-count`, `names`, `roundtrip`, `ratchet`, `vacuous`, `oracle`, `approval`, `diffkind`.
- **No script** checks: whether every row reached its end state, the lint-test-boot run, the zero-difference evidence, the tier artifacts, the parallel lock. Label them `(agent-side)`.
