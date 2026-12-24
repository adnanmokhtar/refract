---
description: "Port one V1 feature with the full chain: contract, plan, code, parity tests, audit, staged cutover. For risky rows (money, permission, stored data, another repo). A plain row goes to /find-and-fix, which this runs by default."
kind: command
pack: migration
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash, Task, Skill]
disable-model-invocation: true
---

# /port-feature <feature> [--heavy] [--advance] [--resume]

Without `--heavy` or `--advance` this runs `/find-and-fix <feature>` and stops. `--heavy` runs the steps below. Use it when the audit found a P0, another repo must change, a contract breaks, V2 must break V1 for security, privacy or law, the row writes data, or many customers see it.

One feature, one ledger row, one PR. V1 is read, never edited. Ask or park as [`ask-policy.md`](../../../snippets/ask-policy.md) says. Read first: `.claude/rules/migration-discipline.md`, `ai/patterns/feature-port.md` (before writing, fix rules), `ai/patterns/migration-guardrails.md` (tiers, halts, stages), `ai/patterns/migration-ledger.md` (the row).

Not for: a feature V1 never had (`/add-feature`), a clean-up (`/refactor`), a schema change alone (`/add-migration`).

## Flags

| Flag | Effect |
|---|---|
| `--resume` | start at the step the row's status names |
| `--advance` | move a merged port one cutover stage (step 7) |
| `--plan` | steps 1 to 3 read-only, then a plan file ([`plan-flag.md`](../../../snippets/plan-flag.md)); `--from-plan <file>` runs it |
| `--no-prompt` | accept the contract summary without waiting; no other halt is skipped |
| `--depend-on-v1` | go on while a dependency is still V1-only; the reason goes in the row's `notes` |
| `--merge-existing` · `--overwrite-v2` | V2 already has part, or all, of it; the second is logged in `ai/migration/_history.md` |
| `--override-paths` | write a path the check refused; the reason is logged |
| `--unattended` | run under accepted ADRs only (last section) |

## 0. Stop unless

- `_v2-anchors.md` names both roots and the ledger has a row for the feature. No row: run `/migration-scan`.
- Every feature it depends on is in V2, or `--depend-on-v1` is given.
- V1 is a clean tree. Keep the row's `v1_commit_pinned`; a row without one takes `v1_reference_commit` from the anchors, else `git -C <v1-root> rev-parse HEAD`.
- `ai/architecture.md` is settled for the migration window.
- V2 does not already have it: `~/.claude/scripts/migration-detect-existing.sh "$V2_ROOT" "$FEATURE_SLUG"`, where `V2_ROOT` is the repository folder that holds `.claude/` and `ai/` (`.` inside it), not `v2_root` from the anchors. The files decide, not the ledger. `partial` halts until the user picks: go on with what is there, or `--merge-existing`. `full` halts: correct the ledger row, and re-port only with `--overwrite-v2`.

## 1. Contract

[`extract-v1-contract`](../skills/extract-v1-contract/SKILL.md) writes `ai/migration/contracts/<feature>.md`. Show the user inputs, outputs, side effects, rules, invariants and known V1 bugs. What V1 means is a business question: ask it, or park that piece.

## 2. Plan

[`migration-architect`](../agents/migration-architect.md) writes `ai/migration/plans/<feature>.md`: V2 files, parity strategy, performance candidates, cutover, rollback, what is left out. A split into several rows needs the user's yes. A plan that closes a parity gap with an ADR halts until the user accepts that ADR.

## 3. Read V2, then list

Do `ai/patterns/feature-port.md` § Before writing: the gold standard and one or two ported features, the mapping doc, the API samples, the data-invariants list, the fired rows of [`standards-gate.md`](../../../snippets/standards-gate.md). Add to the plan 3 to 5 lines, "V2 patterns I will follow", with the files read. A V1 guarantee with no planned V2 site is a P0 before a line is written.

## 4. Write

1. **Check the paths** of every planned file before writing any; exit 1 means write none:

   ```bash
   ~/.claude/scripts/migration-validate-paths.sh "$V2_ROOT" "$FEATURE_SLUG" - <<'PATHS'
   <one planned file per line>
   PATHS
   ```
2. **Port in place** (V1 and V2 in one checkout): before the first edit run the testing pack's `characterize` on the feature's paths, and take V1 answers from the pinned commit, never from the edited tree.
3. **Code first, alone.** Close each gap by making V2 answer as V1, in V2's own layers. Type check and lint pass before anything else is written. A red test here halts.
4. **Then what the tier asks** (`migration-guardrails.md` § Required artifacts per feature): parity tests with [`parity-test-generate`](../skills/parity-test-generate/SKILL.md), its golden master registered once green; candidates in `ai/migration/perf-decisions/<feature>.md`; `ai/runbooks/migration-rollback-<feature>.md`. Helpers for these get one block of at most 8,000 tokens (contract inputs, outputs, known bugs; plan; gaps; pin), not the files.
5. **Rows that move stores:** § Rows that move stores in `feature-port.md`.
6. Register routes and providers, then V2's own unit tests.

## 5. Prove and record

1. Run the parity tests against the pinned commit and keep the report. Red means V2 is wrong, or the contract missed something: fix V2, or correct the contract. Never widen a tolerance to pass.
2. Apply the planned performance changes one at a time: measure before and after, parity still green, number written down. Deferred and rejected ones keep their reason.
3. Fill the row: `gaps_in`, `gaps_closed`, `parity_runs[]` (`result: pass`, `v1_commit` equal to the pin), paths of contract, plan, audit and perf decisions.

V1 behaviour that V2 cannot give without a break: halt for an ADR.

## 6. Audit, then PR

1. Dispatch [`parity-auditor`](../agents/parity-auditor.md), Stage A. Its run id goes in the audit's `auditor_agent_id`.
2. `~/.claude/scripts/validate-migration-artifacts.sh --feature=<id> --strict`. Not zero: fix and re-run; open no PR.
3. Open the PR. A person reviews and merges.

## 7. Cutover, one stage per call

`/port-feature <feature> --advance` runs the auditor for the next stage and moves only on PASS: shadow, canary 1, 10, 50, 100 %, `V2-only`, then a separate PR that deletes V1. Thresholds: `migration-guardrails.md` § Stage gates. A failed stage sets the row to `halted` and writes `ai/migration/halts/<feature>-<iso>.md`; `--resume` after the fix.

After V1 is gone: schedule the deferred performance work and the ADRs that waited, and take the feature off the inventory.

## Output

One line per step: what was written, with counts and paths (`gaps_in=8 gaps_closed=8`, `parity 47/47 at <sha>`), the audit verdict, the next command. Then always, before the next command (`migration-guardrails.md` § What every run ends with):

```
Not validated: <suites or checks that did not run | none, full suite ran>
Risks:         <what a person should look at | none identified>
Revert:        git revert <sha>
```

A request to port several features, or to port and add something new, is split: one row per run, the new thing after the port.

## `--unattended` (used by `/migration-phase <N> --chain --heavy`)

- Before step 1 every ADR linked to the feature in `ai/decisions/_phase-<N>-decisions.md` reads `Status: accepted`; otherwise halt and name the ADR.
- The contract and plan are accepted without waiting when every decision in them maps to an accepted ADR, cited by id. A split, a new ambiguity, a contract gap no ADR covers, a refused path, V2 already `full`, or an auditor fail all halt.
- No cutover stage moves. No new break is written.
- Each halt is a file in `ai/migration/halts/` with the reason, the state, and `Resume: /port-feature <feature> --resume`.
