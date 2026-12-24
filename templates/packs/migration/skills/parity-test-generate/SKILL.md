---
name: parity-test-generate
description: "Use when a ported feature has a contract and needs its V1 against V2 tests: builds the inputs, V1's recorded answers, the tolerance file and the runnable suite, and proves the comparator can see a difference."
kind: skill
pack: migration
allowed-tools: [Read, Write, Edit, Grep, Glob, Bash]
---

# parity-test-generate

V2 is done when this suite is green against V1 at the pinned commit. V1's recorded behaviour is the answer key, not what anyone thinks it did.

Needs: a reviewed contract (`extract-v1-contract`) and `v1_commit_pinned` on the ledger row. Trivial tier: no suite, the normal CI is enough; a missing `tier:` means trivial.

## Steps

1. **Pick at least two kinds of test** for a feature that is not tiny. Deterministic code: recorded answers plus properties. Read-heavy: replay plus shadow. Writes: replay plus a dual-write comparison. A screen: open `references/frontend.md` first.
2. **Inputs** in `<parity-test-root>/<feature>/inputs/`, each traced to a contract section: every happy path, every error path, two per business rule (one each side), every edge case, some anonymised real ones. Name them `001-happy-…`, `010-error-…`, `020-edge-…`, `030-rule-…` (or a `category` field): all four groups must be filled. Heavy: 30 or more, or a replay set. Standard: 10 or more.
3. **Reach, not count** (heavy; standard on a money or write path). Run V1 at the pin under its coverage tool with these inputs, save `v1-coverage.json` with the V1 commit, and compare with the row's `v1_branch_floor:` (80% unless the audit argued another). List every V1 branch not reached as `file:line` and add an input or say why it is dead. No V1 coverage run: the floor is `UNVERIFIED`.
4. **Record V1** once per input into `__golden__/`, same file names: seeded database, fixed clock and randomness, outside calls stubbed, volatile fields normalised, V1's commit saved beside it. Commit it.
5. **Tolerance** in `tolerance.yaml`, one entry for every field in the contract's Outputs, with these five keys and no others:

   ```yaml
   exact: [$.id, $.status, $.error.code]
   structural: [$.created_at]        # shape only; present, absent and null must still match
   numeric_tolerance: { $.total: 0.01 }
   order_insensitive: [$.labels]
   ignore: [$.debug]                 # only what the contract leaves out
   ```
6. **Prove the comparator sees.** Record V1 twice and compare V1 with V1: only fields that differ there may be `structural` or `ignore`. Then break one recorded answer per key in use and see the comparison fail. Errors match only when class, status and code match. Save `calibration.json`.
7. **Write the suite** in the project's own test framework: one shared `runParity` helper, plus a property per contract invariant with V1 as the model and inputs shaped like real traffic.
8. **What the response cannot show.** Writes: capture mail, outside calls, queue messages and audit rows on both sides and compare them as counted sets (V371). Guarded routes: role × route × owner on both sides, another tenant and anonymous included (V359); V2 allowing what V1 refused is a blocker. No runnable V1: that claim is `NOT-RUN`, never PASS.
9. **CI.** Recorded and property tests on every push; replay nightly or on a label. A suite that skips without V1 needs one job that sets the variable and a log showing more than 0 run.
10. **Register the baseline** and write the run into the ledger: `references/baseline-and-replay.md`, which also covers replay capture and the shadow comparator.

Set the ledger row's `parity_tests` to the folder. Each run is recorded with `run_id`, `v1_commit`, `v2_commit`, time and result.

## Changing the tolerance

Tighter: any time. Looser, or a new `ignore`: an ADR, a ledger note and a reviewer who did not write it. The first answer to a difference is "find the bug in V2".

## Stops

- An input or tolerance field the contract does not have; an output field with no tolerance.
- A run against another V1 commit than the pinned one.
- `--update-snapshots`, or any re-recording to make red green. A changed golden needs a reviewer and a ledger entry.
- "0 differences" from a comparator that never failed on a planted one.
- Personal data in a replay sample: treat it as an incident.
- Both sides mocked with the same fake: it proves nothing. Use a real test database and a stub server.

Equal answers do not mean the data moved: `data-cutover-orchestrate` checks that.
